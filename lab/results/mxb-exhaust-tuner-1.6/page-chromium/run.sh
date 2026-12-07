#!/bin/bash
# The tuner itself is the web page "MXB Exhaust Tuner.exe" unpacks (the same file as "If the app will not start\
# MXB_Exhaust_Tuner.html"). This runs that page in Playwright's Chromium (Linux, headless: not Edge or Chrome on Windows)
# with the launcher's --allow-file-access-from-files and a profile of its own, inside the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), against a made-up Documents folder:
#   Documents/PiBoSo/MX Bikes/mods/bikes/TestBike/engine.scl and sfx.cfg (two samples and a limiter sample),
#   Documents/PiBoSo/MX Bikes/mods/bikes/SoundMods/Samples/*.wav (one-second tones made here),
#   Documents/canary.txt, outside the bikes folder, to see whether it is read.
# mxb_env.js is written the way the launcher writes it (lab/results/mxb-exhaust-tuner-1.6/app-wine11), pointing at that
# Documents folder. run.js picks the bike, starts the engine, moves Bass, and exports. Kept: every request the page made,
# every file the browser opened (strace), the files left in the made-up folders, the export's file list, a screenshot.
# usage: run.sh <MXB_Exhaust_Tuner.html> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
HTML="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" && mkdir -p "$S/run/app" && R="$S/run"
cp "$HTML" "$R/app/MXB_Exhaust_Tuner.html"
D="$R/Documents"; B="$D/PiBoSo/MX Bikes/mods/bikes"; mkdir -p "$B/TestBike" "$B/SoundMods/Samples"
printf 'canary: not part of any sound mod\n' > "$D/canary.txt"
cat > "$B/TestBike/engine.scl" <<'SCL'
MaxValue = 14000
Layer0
{
	Sample0
	{
		Wav = ..\SoundMods\Samples\test_low.wav
		Point0
		{
			Value = 0.1
			Volume = 1
		}
		Point1
		{
			Value = 0.6
			Volume = 0
		}
		RefPitch = 0.2
	}
	Sample1
	{
		Wav = ..\SoundMods\Samples\test_high.wav
		Point0
		{
			Value = 0.4
			Volume = 0
		}
		Point1
		{
			Value = 1
			Volume = 1
		}
		RefPitch = 0.7
	}
}
SCL
printf 'engine\n{\n\tscl = engine.scl\n}\nlimiter\n{\n\twav = ..\\SoundMods\\Samples\\test_lim.wav\n}\n' > "$B/TestBike/sfx.cfg"
python3 -I - "$B/SoundMods/Samples" <<'PY'
import math, struct, sys, wave
for name, f in (('test_low', 110), ('test_high', 330), ('test_lim', 220)):
    with wave.open(f'{sys.argv[1]}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(44100)
        w.writeframes(b''.join(struct.pack('<h', int(12000 * math.sin(2 * math.pi * f * i / 44100))) for i in range(44100)))
PY
printf 'window.MXB_ENV={native:true,docs:"%s"};\n' "$D" > "$R/app/mxb_env.js"
cp "$OUT/run.js" "$R/run.js"
find "$R" -type f | sort > "$R/files-0.txt"
NODE=$(dirname "$(dirname "$(command -v node)")"); PW=$(dirname "$(dirname "$(node -e "console.log(require.resolve('playwright'))")")")
"$LAB/sandbox.sh" --rw "$R" --ro "$NODE" --ro "$PW" --ro /opt/pw-browsers --env PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers \
  --env NODE_PATH="$PW" -- bash -c "cd '$R' && strace -f -e trace=openat,connect,sendto -o strace.log '$NODE/bin/node' run.js '$R'" || true
sub() { sed "s|$R|<run>|g"; }
{ echo "# what the page showed and logged"; sub < "$R/page-log.txt"; } > "$OUT/log.txt"
{ echo "# every request the page made (Playwright), in order"; sub < "$R/requests.txt"; } > "$OUT/requests.txt"
{ echo "# files under the made-up Documents folder the browser opened (strace openat), and whether canary.txt was"; grep -oE "openat\([^\"]*\"$D[^\"]*\"" "$R/strace.log" | grep -oE '"[^"]+"' | sort -u | sub; echo "## canary.txt opened: $(grep -c canary.txt "$R/strace.log" || true) times"; } > "$OUT/files-read.txt"
{ echo "# network connections the browser tried (strace connect/sendto to an internet address)"; grep -E 'connect\(|sendto\(' "$R/strace.log" | grep -E 'AF_INET6?' | sed -E 's/^[0-9]+ +//' | sort | uniq -c || true; echo "(end of list)"; } > "$OUT/network.txt"
{ echo "# files added or changed in the made-up Documents folder (the browser profile and the export left out)"; find "$D" -type f | sort | comm -13 <(grep "^$D" "$R/files-0.txt") - | sub; echo "(end of list)"; } > "$OUT/documents-changes.txt"
{ echo "# export.zip: its files"; python3 -I -c "import sys,zipfile; [print(f'{i.file_size:>9}  {i.filename}') for i in zipfile.ZipFile(sys.argv[1]).infolist()]" "$R/export.zip"; } > "$OUT/export.txt" 2>&1 || true
cp "$R/shot.png" "$OUT/shot.png" 2>/dev/null || true
true
