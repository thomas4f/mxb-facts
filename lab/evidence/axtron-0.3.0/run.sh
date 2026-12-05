#!/usr/bin/env bash
# AXTRON 0.3.0 (an FBX to EDF converter for MX Bikes). Its store's Terms of use ("What is not allowed") forbid "modifying,
# decompiling or reverse engineering AXTRON, except where the law allows it", so this covers public facts only (rule 6):
# the download's SHA-256 and the file in it with its own, the program file's type and code-signing entry, its mxb-mods.com
# page, and the store's download page, Terms of use and Privacy policy. Nothing is run or disassembled, and AXTRON.exe isn't read.
# Run it with the folder that holds 1796489707-axtron-0.3.0-windows.zip, the download button of
# https://mxb-mods.com/axtron-fbx-to-edf-converter-for-mx-bikes-2/ (https://mxb-mods.com/wp-content/uploads/2026/12/1796489707-axtron-0.3.0-windows.zip).
# The commands that fetch pages fetch them as they are when run; the committed output is from the card's date. The store
# pages also give the seller's tax ID, postal address and email; the searches below leave those lines out (rule 10).
. "$(dirname "$0")/../ev.sh"
Z=1796489707-axtron-0.3.0-windows.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && sha256sum AXTRON.exe"
ev file "unzip -l $Z; unzip -q -o $Z -d \$W && cd \$W && file AXTRON.exe"
# Code signing: only the Security (certificate) directory entry of the program's header (0 = not signed).
ev signature "unzip -q -o $Z -d \$W && cd \$W && objdump -p AXTRON.exe | grep -E 'file format|Security Directory'"
# Text of a web page, tags removed, one line per paragraph.
PAGE='python3 -I -c "import html,re,sys;t=sys.stdin.read();t=re.sub(r\"(?s)<(script|style).*?</\\1>\",\"\",t);t=re.sub(r\"<br\\s*/?>|</p>|</li>|</h[0-9]>|</div>|</td>|</tr>\",\"\\n\",t);t=re.sub(r\"<[^>]+>\",\"\",t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]"'
# Its mxb-mods.com page: the download buttons, then the description (the generic User-Agent the inventory uses).
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/axtron-fbx-to-edf-converter-for-mx-bikes-2/ > \$W/p.html; python3 -I -c \"import html,re,sys;t=open(sys.argv[1]).read();[print('button:',html.unescape(u)) for b in re.findall(r'class=.download-container[^>]*>(.*?)</a>',t,re.S) for u in re.findall(r'href=.([^\\\"]+).',b)]\" \$W/p.html; $PAGE < \$W/p.html | sed -n '/^AXTRON is a Windows app/,/^Like it?/p'"
S=https://axtron-loja.axtron-loja-worker.workers.dev
ev store "curl -sSL '$S/baixar?lang=en' | $PAGE | grep -nE 'converts .fbx|full conversion|runs without installing|installer|code-signing|data stays|^License\$|US\\\$|Already have a key'"
ev terms "curl -sSL $S/en/terms | $PAGE | grep -nE 'In force since|These terms apply to anyone|^What is not allowed$|Conversion runs on your PC|internet is only used|full conversion, with no sign-up|The program remains ours|^Unlimited conversions|^Perpetual|^For up to 2 PCs|computes a code that identifies the PC|revalidates the license every 7 days|keeps working for up to 14 days|license costs|modifying, decompiling or reverse engineering|getting around the activation|does not send these files anywhere|If we ever shut the service down'"
ev privacy "curl -sSL $S/en/privacy | $PAGE | grep -nE 'In force since|These terms apply to anyone|The app does not send your models|a PC code:|Windows installation identifier|Those values are not sent|the name you type on the activation page|the date of activation|The free-trial counter|The models and files you convert never leave|license file on your PC is signed'"
# Shop, payment and donation words on its mxb-mods.com page and the store's download page (M1 to M3).
ev money "for u in https://mxb-mods.com/axtron-fbx-to-edf-converter-for-mx-bikes-2/ '$S/baixar?lang=en'; do echo \"== \$u\"; curl -sSL -A 'mxb-facts-fetch/1.0' \"\$u\" | $PAGE | grep -niE 'donat|ko-?fi|patreon|buymeacoffee|paypal|buy license|first conversion is free|US\\\$ 9' | grep -viE 'mxb-mods|premium membership'; done"
