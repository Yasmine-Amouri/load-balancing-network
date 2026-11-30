#!/usr/bin/env python3
"""Génère un digest Markdown d'une campagne rxload ou des archives hey."""
import argparse
import csv
import datetime as dt
import io
import json
import os
from pathlib import Path
import re
from statistics import median
from urllib.parse import quote
from contextlib import redirect_stdout

from probe import analyze, describe, timestamp


def read_load(path):
    text = path.read_text(errors="replace")
    result = {}
    if text.lstrip().startswith("{"):
        try:
            record = json.loads(text)
            if record["generator"] != "rxload":
                return {"status": "format inconnu"}
            codes = {int(code): count for code, count in record["responses"].items()}
            transport = record["transport_errors"]
            duration = record["duration_seconds"]
            transferred = record["bytes_received"]
            result["started_at"] = dt.datetime.fromisoformat(record["started_at"]).timestamp()
            if "mean_latency_seconds" in record:
                result["mean"] = record["mean_latency_seconds"]
            for percentile, value in record["latency_seconds"].items():
                result["slow" if percentile == "100" else f"p{percentile}"] = value
        except (ValueError, KeyError, TypeError):
            return {"status": "sortie incomplète"}
        reported_rate = None
    else:
        duration_match = re.search(r"Total:\s+([\d.]+) secs", text)
        rate_match = re.search(r"Requests/sec:\s+([\d.]+)", text)
        if not duration_match or not rate_match:
            return {"status": "sortie incomplète"}
        duration = float(duration_match[1])
        reported_rate = float(rate_match[1])
        codes = {int(code): int(n) for code, n in re.findall(r"\[(\d{3})\]\s+(\d+)\s+responses", text)}
        error_section = text.partition("Error distribution:")[2]
        transport = sum(int(n) for n in re.findall(r"^\s*\[(\d+)\]", error_section, re.M))
        byte_match = re.search(r"Total data:\s+(\d+) bytes", text)
        transferred = int(byte_match[1]) if byte_match else None
        for percentile in (50, 95, 99):
            match = re.search(rf"{percentile}% in ([\d.]+) secs", text)
            if match:
                result[f"p{percentile}"] = float(match[1])
        match = re.search(r"Slowest:\s+([\d.]+) secs", text)
        if match:
            result["slow"] = float(match[1])
        match = re.search(r"Average:\s+([\d.]+) secs", text)
        if match:
            result["mean"] = float(match[1])

    completed = sum(codes.values())
    total = completed + transport
    successful = sum(n for code, n in codes.items() if 200 <= code < 300)
    result.update({
        "http200": codes.get(200, 0), "http503": codes.get(503, 0), "http2xx": successful,
        "http_other": completed - successful, "transport": transport, "total": total,
        "errors": total - successful, "duration": duration,
    })
    if reported_rate is not None and (
        completed >= 1_000_000 or reported_rate * duration > total + max(2, reported_rate * 0.00006)
    ):
        result["status"] = "hey plafonné ou compte incomplet (comptes conservés)"
    elif not total or duration <= 0:
        result["status"] = "aucun résultat exploitable"
    else:
        result["rps"] = successful / duration
        result["error_rate"] = 100 * result["errors"] / total
        if transferred is not None:
            result["mbps"] = transferred * 8 / duration / 1e6
    return result


def metadata(path):
    if not path.exists():
        return {}
    return dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)


def server_counts(path):
    with path.open(newline="") as file:
        rows = csv.DictReader(file)
        key = "# pxname" if "# pxname" in (rows.fieldnames or []) else "pxname"
        return {
            row["svname"]: int(row["stot"])
            for row in rows if row[key] == "be_web" and row["svname"] in {"web1", "web2", "web3"}
        }


def counter_deltas(before, after):
    initial, final = server_counts(before), server_counts(after)
    if len(initial) != 3 or initial.keys() != final.keys():
        return {}
    deltas = {name: final[name] - initial[name] for name in initial}
    return deltas if min(deltas.values()) >= 0 and sum(deltas.values()) > 0 else {}


def cpu_summary(path, started_at=None, duration=None):
    counters = {}
    for line in path.read_text(errors="replace").splitlines():
        time = line.partition(" ")[0]
        if started_at is not None and time.replace(".", "", 1).isdigit():
            if not started_at <= float(time) <= started_at + duration:
                continue
        for name, value in re.findall(r"([\w-]+)=([\d.]+)%", line):
            if name.startswith(("web", "lb", "client")):
                counters.setdefault(name, []).append(float(value))
    return ", ".join(f"{name} méd. {median(values):.1f} %, max. {max(values):.1f} %"
                     for name, values in sorted(counters.items()))


def add_counters(output, tag, start, end):
    for lb in ("lb1", "lb2"):
        before, after = (Path(f"{tag}_{phase}_{lb}.csv") for phase in (start, end))
        if before.exists() and after.exists():
            deltas = counter_deltas(before, after)
            if deltas:
                total = sum(deltas.values())
                cells = ", ".join(f"{server} {value:,} ({100 * value / total:.2f} %)"
                                  for server, value in sorted(deltas.items()))
                print(f"- {tag.name}, {lb} : {cells}. {output.link(before, 'Avant')} · {output.link(after, 'Après')}")


FIELDS = (
    ("Durée réelle (s)", "duration", 1, 2),
    ("Débit 2xx (req/s)", "rps", 1, 2),
    ("Taux d’erreur (%)", "error_rate", 1, 3),
    ("Moyenne HTTP (ms)", "mean", 1000, 3),
    ("p50 HTTP (ms)", "p50", 1000, 3),
    ("p95 HTTP (ms)", "p95", 1000, 3),
    ("p99 HTTP (ms)", "p99", 1000, 3),
    ("Maximum HTTP (ms)", "slow", 1000, 3),
    ("Réponses 200", "http200", 1, 0),
    ("Réponses 2xx", "http2xx", 1, 0),
    ("Réponses 503", "http503", 1, 0),
    ("HTTP non-2xx", "http_other", 1, 0),
    ("Erreurs de transport", "transport", 1, 0),
    ("Échecs totaux", "errors", 1, 0),
)


class Digest:
    def __init__(self, directory, destination):
        self.directory = directory
        self.output_dir = destination.parent if destination else Path.cwd()

    def link(self, path, label):
        return f"[{label}]({quote(os.path.relpath(path, self.output_dir))})"

    def table(self, results, fields=FIELDS, links=True):
        columns = sorted(set(results) | {"e1", "e2", "e3"})
        print("\n| Indicateur | " + " | ".join(columns) + " | Médiane | Min–max |")
        print("|" + "---|" * (len(columns) + 3))
        data = [results.get(trial, {}) for trial in columns]
        for label, key, scale, decimals in fields:
            keep = {"duration", "http200", "http2xx", "http503", "http_other", "transport", "errors"}
            values = [
                item[key] * scale if key in item and (not item.get("status") or key in keep) else None
                for item in data
            ]
            valid = [value for value, item in zip(values, data) if value is not None and not item.get("status")]
            fmt = f",.{decimals}f"
            cells = [format(value, fmt) if value is not None else "—" for value in values]
            if valid:
                cells += [format(median(valid), fmt), f"{min(valid):{fmt}}–{max(valid):{fmt}}"]
            else:
                cells += ["—", "—"]
            print(f"| {label} | " + " | ".join(cells) + " |")
        states = [item.get("status", "complet" if item else "manquant") for item in data]
        print("| État | " + " | ".join(states) + " | — | — |\n")
        if links:
            for item in data:
                if "raw" not in item:
                    continue
                parts = [self.link(item["raw"], item["raw"].name)]
                for key, label in (("meta", "Configuration"), ("stats", "CPU brut")):
                    path = item.get(key)
                    if path and path.exists():
                        parts.append(self.link(path, label))
                print("- " + " · ".join(parts))
                stats = item.get("stats")
                if stats and stats.exists():
                    if summary := cpu_summary(stats, item.get("started_at"), item.get("duration")):
                        print(f"  - {summary}")

    def load_record(self, raw, tag, stats):
        record = read_load(raw)
        config = Path(f"{tag}_meta.txt")
        details = metadata(config)
        if details and details.get("exit_status") != "0":
            record["status"] = "essai interrompu"
        return dict(record, raw=raw, meta=config, stats=stats)

    def loads(self, architecture):
        print("\n## Charges")
        groups = {}
        pattern = re.compile(rf"{architecture}_(C[0-6])_([a-z0-9]+)_(e\d+)(?:_(court|lent))?\.txt$")
        for path in sorted(self.directory.glob(f"{architecture}_C*.txt")):
            match = pattern.fullmatch(path.name)
            if match:
                scenario, algorithm, trial, suffix = match.groups()
                tag = path.parent / f"{architecture}_{scenario}_{algorithm}_{trial}"
                stats = Path(f"{tag}_stats.txt")
                groups.setdefault((scenario, algorithm, suffix or ""), {})[trial] = self.load_record(path, tag, stats)
        pattern = re.compile(rf"{architecture}_C4_([a-z0-9]+)_(e\d+)$")
        for path in sorted(self.directory.glob(f"{architecture}_C4_*")):
            match = pattern.fullmatch(path.name)
            if match and path.is_dir():
                algorithm, trial = match.groups()
                for level in (10, 50, 100, 200, 400):
                    raw = path / f"c{level}.txt"
                    if raw.exists():
                        stats = path / f"c{level}_stats.txt"
                        if not stats.exists():
                            stats = Path(f"{path}_stats.txt")
                        groups.setdefault(("C4", algorithm, level), {})[trial] = self.load_record(raw, path, stats)

        for (scenario, algorithm, suffix), trials in sorted(groups.items()):
            heading = f" ({suffix} clients)" if scenario == "C4" else f" ({suffix})" if suffix else ""
            print(f"\n### {scenario} {algorithm}{heading}")
            fields = FIELDS + (("Transfert (Mb/s)", "mbps", 1, 1),) if scenario == "C5" else FIELDS
            self.table(trials, fields)
            if scenario in {"C2", "C3"}:
                for item in trials.values():
                    add_counters(self, item["raw"].with_suffix(""), "before", "after")

        for algorithm in sorted({key[1] for key in groups if key[0] == "C4"}):
            print(f"\n### C4 {algorithm} — seuil p95 > 1 s ou erreurs > 1 %\n")
            for trial in sorted({t for key, trials in groups.items() if key[:2] == ("C4", algorithm) for t in trials}):
                threshold = "non observé"
                for level in (10, 50, 100, 200, 400):
                    item = groups.get(("C4", algorithm, level), {}).get(trial, {})
                    if item.get("p95") is None or item.get("error_rate") is None or item.get("status"):
                        threshold = f"indéterminé à partir du palier {level}"
                        break
                    if item["p95"] > 1 or item["error_rate"] > 1:
                        threshold = f"{level} clients"
                        break
                print(f"- {trial} : {threshold}.")

        for path in sorted(self.directory.glob(f"{architecture}_R0_*.json")):
            try:
                record = json.loads(path.read_text())
            except ValueError:
                record = {}
            sent = record.get("end", {}).get("sum_sent", {}).get("bits_per_second")
            value = f"{sent / 1e6:,.1f} Mb/s" if sent is not None else "incomplet"
            print(f"\n- R0, {path.stem} : {value}. {self.link(path, 'Mesure iperf3')}")

    def failures(self, architecture):
        print("\n## Pannes")
        groups = {}
        details = []
        pattern = re.compile(rf"({architecture}_(P\d+)_([a-z0-9]+)_(e\d+))_sonde\.csv$")
        for raw in sorted(self.directory.glob(f"{architecture}_P*_sonde.csv")):
            if not (match := pattern.fullmatch(raw.name)):
                continue
            tag = self.directory / match[1]
            stop, start = (Path(f"{tag}_t_{event}.txt") for event in ("stop", "start"))
            fault = timestamp(str(stop)) if stop.exists() else None
            recovery = timestamp(str(start)) if start.exists() and match[2] != "P7" else None
            load = Path(f"{tag}_hey.txt")
            row = self.load_record(load, tag, None) if load.exists() else {"status": "charge absente"}
            try:
                counts, outages = analyze(raw, fault, recovery)
            except (OSError, ValueError, KeyError) as error:
                row["status"] = f"sonde incomplète ({error})"
                description = str(error)
            else:
                total, successes = counts["total"]
                durations = [outage.duration for outage in outages]
                row.update(probe_ok=100 * successes / total, probe_errors=total - successes)
                if all(value is not None for value in durations):
                    row["outage"] = max(durations, default=0)
                description = describe(counts, outages)
            group = groups.setdefault((match[2], match[3]), {})
            group[match[4]] = row
            details.append((tag, raw, load, description, fault, recovery))

        probe_fields = (("Disponibilité par requêtes (%)", "probe_ok", 1, 3),
                        ("Échecs de sonde", "probe_errors", 1, 0), ("Interruption max (s)", "outage", 1, 3))
        for (scenario, algorithm), trials in sorted(groups.items()):
            print(f"\n### {scenario} {algorithm}")
            # Un plafond de hey ne dégrade pas les mesures de la sonde indépendante.
            probe_trials = {trial: {key: row[key] for _, key, _, _ in probe_fields if key in row}
                            for trial, row in trials.items()}
            for trial, row in trials.items():
                status = row.get("status", "")
                if status.startswith(("essai interrompu", "sonde incomplète")):
                    probe_trials[trial]["status"] = status
            self.table(probe_trials, probe_fields, links=False)
            self.table(trials, FIELDS, links=False)

        for tag, raw, load, description, fault, recovery in details:
            paths = [raw, load] + sorted(tag.parent.glob(f"{tag.name}_*.log"))
            print(f"\n**{tag.name}**\n\n" + " · ".join(self.link(path, path.name) for path in paths if path.exists()))
            print(f"\n```text\n{description}\n```")
            for event, time, outcome in (("DOWN", fault, "détection"), ("UP", recovery, "réintégration")):
                if time is not None and "_P1_" in tag.name:
                    for logs in sorted(tag.parent.glob(f"{tag.name}_lb?.log")):
                        delay = health_delay(logs, event, time)
                        if delay is not None:
                            print(f"- {logs.stem[-3:]} : {outcome} web2 en {delay:.3f} s. {self.link(logs, 'Journal')}")
            add_counters(self, tag, "fault_begin", "fault_end")

    def render(self, architecture):
        print(f"# Digest {architecture} — {self.directory.name}")
        print("\nLes statistiques de groupe utilisent les essais complets. Les comptes marqués "
              "« plafonné » décrivent les résultats conservés. — indique une mesure indisponible.")
        self.loads(architecture)
        self.failures(architecture)


def health_delay(path, state, event):
    for line in path.read_text(errors="replace").splitlines():
        if f"Server be_web/web2 is {state}" in line:
            when = dt.datetime.fromisoformat(line.split()[0]).timestamp()
            if when >= event:
                return when - event
    return None


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("architecture", choices=["A1", "A2", "A3"], default="A2", nargs="?")
    parser.add_argument("--output", type=Path)
    options = parser.parse_args()
    directory = Path(os.environ.get("RUN_DIR", "results/local"))
    if not directory.is_dir():
        parser.error(f"RUN_DIR introuvable : {directory}")
    digest = Digest(directory, options.output)
    if options.output:
        options.output.parent.mkdir(parents=True, exist_ok=True)
        buffer = io.StringIO()
        with redirect_stdout(buffer):
            digest.render(options.architecture)
        with options.output.open("x") as output:
            output.write(buffer.getvalue())
    else:
        digest.render(options.architecture)


if __name__ == "__main__":
    main()
