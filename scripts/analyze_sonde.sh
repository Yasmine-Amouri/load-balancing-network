#!/usr/bin/env bash
# Usage : analyze_sonde.sh <CSV> [timestamp de panne ou fichier] [timestamp de reprise ou fichier]
set -euo pipefail
exec python3 "$(dirname "$0")/probe.py" "$@"
