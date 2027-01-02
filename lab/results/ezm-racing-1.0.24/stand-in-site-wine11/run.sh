#!/bin/bash
# EZM Racing 1.0.24's own shell against a stand-in website, offline, under Wine 11.23 in lab/sandbox.sh. The real site isn't
# reached: Chromium's --host-resolver-rules sends every host name to server.py on 127.0.0.1 (its certificate is made here and
# accepted with --ignore-certificate-errors), so what is seen is what the installed app does, never what the site does.
# The app is unpacked from the installer with 7-Zip into the folder the installer uses. Three starts of 40 s:
#   no-click    the feed offers 1.0.25 and nobody clicks; after 14 s the page opens Supabase's Discord sign-in address, as a
#               Discord sign-in through Supabase does, and the stand-in for discord.com reports what it sees
#   wrong-hash  the page clicks the app's "Download update" button; the file doesn't match the feed's SHA-512
#   right-hash  the same with a matching file: a small unsigned program built here (it writes C:\update-ran.txt and exits)
# usage: run.sh <EZM-Racing-Setup-1.0.24.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && 7z x -y -o"$S/in/nsis" "$EXE" >/dev/null && 7z x -y -o"$S/in/app" "$S/in/nsis/\$PLUGINSDIR/app-64.7z" >/dev/null
cp "$OUT/server.py" "$S/in/"
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj /CN=stand-in -keyout "$S/in/k.pem" -out "$S/in/c.pem" 2>/dev/null; cat "$S/in/k.pem" "$S/in/c.pem" > "$S/in/cert.pem"
printf '#include <stdio.h>\nint main(int c,char**v){FILE*f=fopen("C:\\\\update-ran.txt","w");for(int i=1;i<c;i++)fprintf(f,"%%s ",v[i]);fclose(f);return 0;}\n' > "$S/in/u.c"
x86_64-w64-mingw32-gcc -O2 -o "$S/in/update.exe" "$S/in/u.c"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
P="wpfx/drive_c/users/$(whoami)/AppData/Local/Programs/ezm-racing-desktop"; mkdir -p "$P" && cp -a "$2/app/." "$P/"
for m in no-click wrong-hash right-hash; do
python3 -I "$2/server.py" "$1/req-$m.log" "$2/cert.pem" "$2/update.exe" $m 2> server-$m.err & srv=$!
xvfb-run -a -s "-screen 0 1280x900x24" bash -c '(timeout 40 wine "$0" --no-sandbox --ignore-certificate-errors "--host-resolver-rules=MAP * 127.0.0.1:8443" > "app-$1.out" 2>&1) & sleep 12; import -window root shot-$1-1.png; sleep 18; import -window root shot-$1-2.png; sleep 6; wineserver -k; wait' "$P/EZM Racing.exe" $m
kill $srv; sleep 1
{ echo "the update program ran: $([ -f wpfx/drive_c/update-ran.txt ] && echo "yes, with: $(cat wpfx/drive_c/update-ran.txt)" || echo no)"; find wpfx/drive_c/users -path '*ezm-racing-desktop-updater*' -type f | sed -E 's#^.*/AppData/#AppData/#'; } > after-$m.txt; done
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
for m in no-click wrong-hash right-hash; do
{ echo "# requests the stand-in site got, and what its pages reported (Chromium's own background requests included)"; cat "$S/run/req-$m.log"
  echo "# the app's updater messages"; grep -v '^ALSA' "$S/run/app-$m.out" | grep -aiE 'update|sha512|download|install' | grep -vE '^\[[0-9]+:|^    at ' | sed -E 's/(staging user ID: ).*/\1<random UUID>/' | head -40 || true
  echo "# after the start"; cat "$S/run/after-$m.txt"; } > "$OUT/$m.txt"; done
cp "$S/run/shot-no-click-1.png" "$OUT/shot-update-panel.png"; cp "$S/run/shot-no-click-2.png" "$OUT/shot-sign-in.png"
