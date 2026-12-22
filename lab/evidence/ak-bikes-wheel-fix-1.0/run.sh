#!/usr/bin/env bash
# AK Bikes Wheel Fix v1.0 by johnnybang. No licence is found (none in the zip or on its mxb-mods.com page), so nothing forbids
# analysis. The release is four text files: two batch files, one PowerShell script and a README; they are read in full here
# (they are the whole program), with their SHA-256.
# Run it with the folder that holds 1787291259-ak-bikes-wheel-fix-v1.0.zip from
# https://mxb-mods.com/wp-content/uploads/2026/08/1787291259-ak-bikes-wheel-fix-v1.0.zip (attached to its mxb-mods.com page).
# The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=1787291259-ak-bikes-wheel-fix-v1.0.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs file"
# The whole program, line by line (cat -n gives the line numbers the card names).
for f in INSTALL.bat UNINSTALL.bat patch.ps1 README.txt; do
  ev "${f%.*}" "unzip -p $Z 'AK_Bikes_Wheel_Fix/$f' | cat -n"
done
# What the scripts call: every .NET type, cmdlet that writes, reads or deletes, and any web or registry access.
ev calls "unzip -p $Z '*.ps1' '*.bat' | grep -nE '\\[System\\.|\\[Environment|Add-Type|New-Item|Remove-Item|Copy-Item|Move-Item|Get-Content|Read-Host|Set-|Invoke-|Start-Process|http|Net\\.|WebClient|Registry|HK(LM|CU)|ExecutionPolicy|RunAs|Verb'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/a-kit-bikes-wheel-fix-v1-0-brings-back-the-wheels-on-all-25-scrallex-ak-bikes/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
