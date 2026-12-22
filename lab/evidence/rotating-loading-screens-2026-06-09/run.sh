#!/usr/bin/env bash
# Rotating Loading Screens (upload of 8 Jun 2026) by glovfx. No licence is found (none in the files or on its mxb-mods.com
# page), so nothing forbids analysis. The release is one batch file, which is the whole program, and two zips of pictures.
# Run it with the folder that holds Launch-MX-Bikes.bat, splash-bgs.zip and bkgrnd-bgs.zip, the three Mega downloads linked on
# https://mxb-mods.com/rotating-loading-screens/ (tools/fetch_release.py get <link> <folder> fetches each).
# The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
ev files "sha256sum Launch-MX-Bikes.bat splash-bgs.zip bkgrnd-bgs.zip"
ev Launch-MX-Bikes "cat -n Launch-MX-Bikes.bat"
# Everything in the two zips, and what each file is: anything that isn't a 1920x1080 picture would show here.
ev pictures "for z in splash-bgs bkgrnd-bgs; do unzip -q -o \$z.zip -d \$W; echo \"\$z: \$(find \$W/\$z -type f | wc -l) files, \$(find \$W/\$z -type f -name '*.tga' | wc -l) .tga\"; find \$W/\$z -type f -print0 | xargs -0 file -b | sed 's/^ *//' | sort | uniq -c; find \$W/\$z -type f -printf '%s bytes\\n' | sort | uniq -c; done"
ev picture-names "for z in splash-bgs bkgrnd-bgs; do unzip -Z1 \$z.zip | LC_ALL=C sort; done"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/rotating-loading-screens/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p' | sed 's/#.*mega.*//'"
