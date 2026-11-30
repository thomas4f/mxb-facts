#!/usr/bin/env bash
# MXB Studio 1.0.0, the release its mxb-mods.com page links (through MediaFire). Its Software License Terms
# (https://mxbstudio.com/software-license.html, "Restrictions and third-party rights") forbid reverse engineering and
# decompiling the software, so this covers public facts only (rule 6): the release files' hashes and types, the installer's
# code signature, whether the update package carries a package signature, the release's download addresses, the GitHub
# repository, the mxb-mods.com page's download link and the tool's public pages. Nothing is run, unpacked or disassembled.
# The folder holds the two files of https://github.com/smithtan91-netizen/mxb-studio-downloads/releases/tag/v1.0.0, by
# their names. The public-page commands fetch the pages as they are when run; the committed output is from the card's date.
# Needs osslsigncode (apt install osslsigncode).
. "$(dirname "$0")/../ev.sh"
REL=https://github.com/smithtan91-netizen/mxb-studio-downloads/releases/download/v1.0.0
ev files "sha256sum MXBStudio-win-Setup.exe MXBStudio-1.0.0-full.nupkg"
ev file "file MXBStudio-win-Setup.exe MXBStudio-1.0.0-full.nupkg"
# Code signing: the Security (certificate) directory entry of the installer's header, then an Authenticode check of it
# against Microsoft's "Identity Verification Root Certificate Authority 2020" (Windows trusts it; Linux's CA bundle doesn't
# hold it), fetched from Microsoft's PKI page. Only the common name of each certificate subject is kept (rule 10).
ev signature "objdump -p MXBStudio-win-Setup.exe | grep -E 'file format|Security Directory'; curl -sSL -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && openssl x509 -in \$W/root.pem -noout -subject -fingerprint -sha256; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in MXBStudio-win-Setup.exe 2>&1 | sed -E 's/^(\\s*Subject: ).*(CN=[^,]*).*/\\1\\2/' | grep -vE '^\\s*$|^Using environmental HTTPS proxy'"
# Whether the update package (a zip file) carries a NuGet package signature: the count of .signature.p7s entries in its
# file list. Nothing is extracted.
ev nupkg-signature "printf 'MXBStudio-1.0.0-full.nupkg: '; unzip -Z1 MXBStudio-1.0.0-full.nupkg | grep -cE '(^|/)\\.signature\\.p7s\$'"
# The release's download addresses: each file's size and upload date (the Last-Modified of GitHub's file store), and a
# delta package, which this release doesn't have (GitHub answers "Not Found").
ev release "for f in MXBStudio-win-Setup.exe MXBStudio-1.0.0-full.nupkg MXBStudio-1.0.0-delta.nupkg; do echo \"== \$f\"; curl -sSIL $REL/\$f | grep -iE '^(HTTP/[0-9.]+ [0-9]+|content-length|last-modified)' | tail -3; done"
# The public repository: its tags with the commit each points to, its history and every file at that commit.
ev repo "git clone -q --bare https://github.com/smithtan91-netizen/mxb-studio-downloads \$W/r.git && git -C \$W/r.git rev-parse v1.0.0^{} v1.0.1^{} && git -C \$W/r.git log --all --format='%H %cI %s' && git -C \$W/r.git ls-tree -r --name-only v1.0.0"
ev readme "curl -sS https://raw.githubusercontent.com/smithtan91-netizen/mxb-studio-downloads/9518e331eff3d27984be476363881ee65019d451/README.md"
# The mxb-mods.com page's download link, and the update feed on the tool's site (which release it names now).
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-studio-create-your-entire-mx-bikes-track-in-one-app/ | grep -oE 'href=\"https://www\\.mediafire\\.com/[^\"]+\"' | sort -u"
ev feed "curl -sS https://mxbstudio.com/updates/releases.win.json | python3 -I -c 'import json,sys;[print(a[\"PackageId\"],a[\"Version\"],a[\"Type\"],a[\"FileName\"]) for a in json.load(sys.stdin)[\"Assets\"]]'"
# Text of the public pages, tags removed, then the lines the card quotes.
PAGE='python3 -I -c "import html,re,sys;t=sys.stdin.read();t=re.sub(r\"(?s)<(script|style).*?</\\1>\",\"\",t);t=re.sub(r\"<br\\s*/?>|</p>|</li>|</h[0-9]>|</div>\",\"\\n\",t);t=re.sub(r\"<[^>]+>\",\"\",t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]"'
ev licence "curl -sSL https://mxbstudio.com/software-license.html | $PAGE | grep -nE 'Effective date|^We grant|reverse engineer/decompile|Vendor checks|Pro allows two'"
ev privacy "curl -sSL https://mxbstudio.com/privacy.html | $PAGE | grep -nE 'Effective date|^Free needs no account|Windows Credential Manager|LimeLM|Update requests'"
ev terms "curl -sSL https://mxbstudio.com/terms.html | $PAGE | grep -nE 'Effective date|^Free requires no account|^Pro is|7-day trial'"
ev plans "curl -sSL https://mxbstudio.com/plans.html | $PAGE | grep -nE '^\\\$0|month|Free and Pro both|Exports without the Studio watermark|Track-menu image without|^Erosion|^Multi-ruts, bumps|^Cameras and marshals|^Multiple editable layouts'"
ev help "curl -sSL https://mxbstudio.com/help.html | $PAGE | grep -nE 'Check for updates'; curl -sSL https://mxbstudio.com/export-help.html | $PAGE | grep -nE 'includes its own compiler|^Install in MX Bikes installs'"
ev home "curl -sSL https://mxbstudio.com/ | $PAGE | grep -nE 'Free download|Windows x64'"
# Shop, payment and donation words on the README and the tool's pages (M2, M3).
ev money "for p in '' download.html plans.html help.html changelog.html software-license.html terms.html; do echo \"== mxbstudio.com/\$p\"; curl -sSL https://mxbstudio.com/\$p | $PAGE | grep -niE 'donat|ko-?fi|patreon|paypal|buymeacoffee|stripe'; done; echo '== README'; curl -sS https://raw.githubusercontent.com/smithtan91-netizen/mxb-studio-downloads/9518e331eff3d27984be476363881ee65019d451/README.md | grep -ciE 'donat|ko-?fi|patreon|paypal|buymeacoffee'"
