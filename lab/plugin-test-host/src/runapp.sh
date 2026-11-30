#!/bin/bash
# usage: runapp.sh <run folder> <app folder under drive_c> <exe> [seconds]
# Runs an app (.exe) offline under Wine and Xvfb, traced by strace, in the sandbox (../../sandbox.sh: no network but
# loopback, an empty environment, only the run folder and the Wine prefix in view). Inside it, /etc/resolv.conf points at
# 127.0.0.1, where dnslog.py writes each host name the app looks up to <run folder>/dns.log and refuses it, so nothing
# resolves and no traffic leaves. WINEPREFIX must be set; the app sees that prefix, so give each run its own copy.
set -euo pipefail
D=$(cd "$1" && pwd) APP=$2 EXE=$3 T=${4:-150}
H="$(cd "$(dirname "$0")" && pwd)"
echo "nameserver 127.0.0.1" > "$D/resolv.conf"
timeout "$T" "$H/../../sandbox.sh" --rw "$D" --rw "$WINEPREFIX" --ro "$H" --file "$D/resolv.conf" /etc/resolv.conf \
  --env WINEPREFIX="$WINEPREFIX" -- bash -c '
    python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1
    cd "$WINEPREFIX/drive_c/$2"
    xvfb-run -a -s "-screen 0 1280x720x24" strace -f -qq -o "$1/strace.log" -e trace=socket,connect,sendto,execve wine "$3"' \
  "$H" "$D" "$APP" "$EXE" > "$D/app.log" 2>&1 && rc=0 || rc=$?
echo "exit=$rc" >> "$D/app.log"
