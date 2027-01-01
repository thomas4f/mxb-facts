#!/usr/bin/env bash
# MXB FPV 1.1 by Moonie the Great (no licence for the tool itself found; the source is public). The folder holds the four files of
# https://github.com/mooniethegreat/mxb-fpv-releases/releases/tag/v1.1 and, unpacked beside them, MXB-FPV-1.1.zip in zip/ and
# MXB-FPV-1.1-source.zip in source/. Second argument: a checkout of that repository at
# 399632df4165602cb550101fab177a06dc5164e6.
. "$(dirname "$0")/../ev.sh"
ev files "sha256sum *.* zip/*; echo '== SHA256SUMS.txt'; cat SHA256SUMS.txt; echo '== the setup on its own and the one in the zip'; cmp MXB-FPV-1.1-Setup.exe zip/MXB-FPV-Setup.exe && echo same"
# The plugin inside the setup program is the one in the zip: its bytes stand in the setup program.
ev setup-holds "python3 -I -c \"s=open('MXB-FPV-1.1-Setup.exe','rb').read();[print(n,open('zip/'+n,'rb').read() in s) for n in ('mxb_fpv.dlo','mxb_fpv.ini','README.txt')]\""
ev source-same "cd source && find . -type f | sort | while read -r f; do cmp -s <(tr -d '\\r' < \"\$f\") <(tr -d '\\r' < \"\$SRC/\$f\") || echo \"differs: \$f\"; done; find . -type f | wc -l; echo 'files compared'"
ev imports "for f in MXB-FPV-1.1-Setup.exe zip/mxb_fpv.dlo; do echo \"== \$f\"; iat.py \$f | sort -u | head -150; done"
ev signature "for f in MXB-FPV-1.1-Setup.exe zip/mxb_fpv.dlo; do echo \"== \$f\"; osslsigncode verify -in \$f 2>&1 | grep -iE 'signature|Succeeded|Failed'; done"
ev privileges "privileges.py MXB-FPV-1.1-Setup.exe"
ev urls "{ strings -n 6 zip/mxb_fpv.dlo; strings -el -n 6 zip/mxb_fpv.dlo; strings -el -n 6 MXB-FPV-1.1-Setup.exe; } | grep -iE 'https?://|github|patreon|paypal|ko-?fi|donat' | grep -v microsoft | sort -u | cut -c1-200; echo '== in the source'; cd \$SRC && grep -rnoE 'https?://[A-Za-z0-9./_-]+|L\"(raw\\.githubusercontent|github)\\.com\"' mod/src"
ev source-compare "cat \$SRC/mod/src/*.cpp \$SRC/mod/src/*.inl | grep -oE 'L?\"[A-Za-z][A-Za-z0-9 =,.%_-]{11,70}\"' | sed -E 's/^L?\"//;s/\"\$//' | sort -u > \$W/src.txt; { strings -n 6 zip/mxb_fpv.dlo; strings -el -n 6 zip/mxb_fpv.dlo; strings -n 6 MXB-FPV-1.1-Setup.exe; strings -el -n 6 MXB-FPV-1.1-Setup.exe; } > \$W/bin.txt; echo \"texts in the source: \$(wc -l < \$W/src.txt); not found in the release:\"; while IFS= read -r l; do grep -qF -- \"\$l\" \$W/bin.txt || echo \"  \$l\"; done < \$W/src.txt"
ev history "cd \$SRC && git log --format='%ad %s' --date=short; git ls-files | grep -iE 'licen[cs]e|workflows'; cat mod/build.ps1 | head -60"
ev keys "cd \$SRC/mod/src && grep -nE 'GetAsyncKeyState|GetForegroundWindow|SetUnhandledExceptionFilter|AddVectored|CreateProcess|ShellExecute|RegSet|RegOpen|RegGet' *.cpp *.inl | cut -c1-200"
