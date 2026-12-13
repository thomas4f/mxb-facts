#!/usr/bin/env bash
# E10 Factory Bikes Pack Wheel Fix (download of 16 Nov 2026) by blipieck1. No licence is found (none in the zip or on its
# mxb-mods.com page), so nothing forbids analysis. The release is six text files: two batch files that start PowerShell,
# two PowerShell scripts and a README; they are read in full here (they are the whole program), with their SHA-256.
# Run it with the folder that holds 1794841769-e10-bikes-wheel-fix.zip from
# https://mxb-mods.com/wp-content/uploads/2026/11/1794841769-e10-bikes-wheel-fix.zip (the file attached to its mxb-mods.com
# page) and, for the comparison with the first upload, 1794674998-e10-bikes-wheel-fix.zip from
# https://mxb-mods.com/wp-content/uploads/2026/11/1794674998-e10-bikes-wheel-fix.zip (attached to the same page, no longer
# linked). The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=1794841769-e10-bikes-wheel-fix.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs file"
# The whole program, line by line (cat -n gives the line numbers the card names).
for f in Run_Install.bat Install_E10_Wheels.ps1 Run_Uninstall.bat Uninstall_E10_Wheels.ps1 README.txt; do
  ev "${f%.*}" "unzip -p $Z 'E10_Bikes_Wheel_Fix/$f' | cat -n"
done
# What the scripts call: every .NET type, cmdlet that writes, reads or deletes, and any web or registry access.
ev calls "unzip -p $Z '*.ps1' '*.bat' | grep -nE '\\[System\\.|Add-Type|New-Item|Remove-Item|Copy-Item|Move-Item|Set-|Invoke-|Start-Process|http|Net\\.|WebClient|Registry|HK(LM|CU)|ExecutionPolicy|RunAs|Verb'"
# The earlier upload (14 Nov 2026) differs only in its uninstall script.
ev first-upload "sha256sum 1794674998-e10-bikes-wheel-fix.zip; mkdir \$W/a \$W/b && unzip -q 1794674998-e10-bikes-wheel-fix.zip -d \$W/a && unzip -q $Z -d \$W/b && cd \$W && diff -r a b"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/e10-factory-bikes-pack-wheel-fix-2/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
