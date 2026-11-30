"""Disponibilité par requête et interruptions observées par la sonde."""
import argparse
import csv
from dataclasses import dataclass
from pathlib import Path


@dataclass
class Outage:
    previous_ok: float | None
    first_failure: float
    last_failure: float
    next_ok: float | None

    @property
    def duration(self):
        if self.previous_ok is not None and self.next_ok is not None:
            return self.next_ok - self.previous_ok


def timestamp(value):
    try:
        return float(value)
    except ValueError:
        return float(Path(value).read_text().strip())


def analyze(path, fault=None, recovery=None):
    if recovery is not None and (fault is None or recovery < fault):
        raise ValueError("Les événements doivent être dans l'ordre chronologique.")

    counts = {"total": [0, 0], "avant": [0, 0], "panne": [0, 0], "après": [0, 0]}
    outages = []
    previous_time = previous_ok = None
    active = None
    with path.open(newline="") as file:
        for row in csv.DictReader(file):
            time = float(row["heure"])
            code = row["code"]
            if code is None or len(code) != 3 or not code.isdecimal():
                raise ValueError("Code HTTP de sonde invalide.")
            ok = code == "200"
            if previous_time is not None and time < previous_time:
                raise ValueError("Les horodatages de sonde doivent être croissants.")
            previous_time = time
            counts["total"][0] += 1
            counts["total"][1] += ok
            if fault is not None:
                if time < fault:
                    phase = "avant"
                elif recovery is None or time < recovery:
                    phase = "panne"
                else:
                    phase = "après"
                counts[phase][0] += 1
                counts[phase][1] += ok

            if ok:
                if active is not None:
                    active.next_ok = time
                    active = None
                previous_ok = time
            elif active is None:
                active = Outage(previous_ok, time, time, None)
                outages.append(active)
            else:
                active.last_failure = time

    if not counts["total"][0]:
        raise ValueError("CSV de sonde vide.")
    event_outages = [
        outage for outage in outages
        if fault is None or (outage.next_ok is None or outage.next_ok >= fault)
    ]
    return counts, event_outages


def describe(counts, outages):
    total, ok = counts["total"]
    lines = [
        f"Requêtes sonde : {total} (200 : {ok}, échecs : {total - ok})",
        f"Disponibilité par requêtes : {100 * ok / total:.2f} %",
    ]
    for phase in ("avant", "panne", "après"):
        total, ok = counts[phase]
        if total:
            lines.append(f"Phase {phase} : {ok}/{total} réponses 200 ({100 * ok / total:.2f} %)")
    if not outages:
        lines.append("Aucune coupure observée autour de l'événement.")
    for outage in outages:
        if outage.duration is None:
            lines.append(f"Coupure à {outage.first_failure:.3f} s (mesure ouverte, durée indisponible).")
        else:
            lines.append(
                f"Coupure : {outage.duration:.3f} s "
                f"(dernier 200 {outage.previous_ok:.3f}, premier 200 {outage.next_ok:.3f})."
            )
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path)
    parser.add_argument("panne", nargs="?", type=timestamp)
    parser.add_argument("reprise", nargs="?", type=timestamp)
    options = parser.parse_args()
    try:
        print(describe(*analyze(options.csv, options.panne, options.reprise)))
    except (OSError, TypeError, ValueError, KeyError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
