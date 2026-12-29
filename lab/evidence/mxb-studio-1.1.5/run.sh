#!/usr/bin/env bash
# MXB Studio 1.1.5. Its Software License Terms (https://mxbstudio.com/software-license.html, "Restrictions and third-party
# rights") forbid reverse engineering and decompiling the software, so this covers public facts only (rule 6): the release
# files' hashes and types, the installer's code signature, whether the update packages carry a package signature, the update
# feed, the release page, the GitHub repository and the tool's public pages. Nothing is run, unpacked or disassembled.
# The folder holds the three files of https://github.com/smithtan91-netizen/mxb-studio-downloads/releases/tag/v1.1.5, by
# their names. The public-page commands fetch the pages as they are when run; the committed output is from the card's date.
# Needs osslsigncode (apt install osslsigncode).
. "$(dirname "$0")/../ev.sh"
ev files "sha256sum MXBStudio-win-Setup.exe MXBStudio-1.1.5-full.nupkg MXBStudio-1.1.5-delta.nupkg"
ev file "file MXBStudio-win-Setup.exe MXBStudio-1.1.5-full.nupkg MXBStudio-1.1.5-delta.nupkg"
# Code signing: the Security (certificate) directory entry of the installer's header, then an Authenticode check of it
# against Microsoft's "Identity Verification Root Certificate Authority 2020" (Windows trusts it; Linux's CA bundle doesn't
# hold it), fetched from Microsoft's PKI page. Only the common name of each certificate subject is kept (rule 10).
ev signature "objdump -p MXBStudio-win-Setup.exe | grep -E 'file format|Security Directory'; curl -A mxb-facts-fetch/1.0 -sSL -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && openssl x509 -in \$W/root.pem -noout -subject -fingerprint -sha256; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in MXBStudio-win-Setup.exe 2>&1 | sed -E 's/^(\\s*Subject: ).*(CN=[^,]*).*/\\1\\2/' | grep -vE '^\\s*$'"
# Whether the two update packages (zip files) carry a NuGet package signature: the count of .signature.p7s entries in each
# one's file list. Nothing is extracted.
ev nupkg-signature "for f in MXBStudio-1.1.5-full.nupkg MXBStudio-1.1.5-delta.nupkg; do printf '%s: ' \$f; unzip -Z1 \$f | grep -cE '(^|/)\\.signature\\.p7s\$'; done"
# The public repository. GitHub's API and release pages answer 403 from the session this card was made in, so the
# release's asset list and the digests GitHub publishes for it aren't read; the files are the three 1.1.2 released, by name,
# each downloaded from the v1.1.5 tag, and the update feed below names the full package's SHA-256. The repository's refs
# come from git itself, and its files from a clone at the tag's commit.
ev repo "git -c http.userAgent=mxb-facts-fetch/1.0 ls-remote https://github.com/smithtan91-netizen/mxb-studio-downloads | grep -E 'HEAD|refs/heads/|refs/tags/v1\\.1\\.5\$'; git -c http.userAgent=mxb-facts-fetch/1.0 clone -q https://github.com/smithtan91-netizen/mxb-studio-downloads \$W/repo && git -C \$W/repo ls-tree -r --name-only 9518e331eff3d27984be476363881ee65019d451 && git -C \$W/repo log --format='%H %cI %s' 9518e331eff3d27984be476363881ee65019d451"
ev readme "curl -A mxb-facts-fetch/1.0 -sS https://raw.githubusercontent.com/smithtan91-netizen/mxb-studio-downloads/9518e331eff3d27984be476363881ee65019d451/README.md"
# Where the homepage's download button leads (the form's action, then the redirect it answers with).
ev download "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/download.html | grep -oE '<form[^>]*>'; curl -A mxb-facts-fetch/1.0 -sS -I https://mxbstudio.com/updates/MXBStudio-win-Setup.exe | grep -iE '^(HTTP|location)' | grep -v 'Connection Established'"
# The update feed on the tool's site (public): its SHA-256 (the release text names it as "feed"), and each package it lists.
ev feed "curl -A mxb-facts-fetch/1.0 -sS -o \$W/feed.json https://mxbstudio.com/updates/releases.win.json && sha256sum \$W/feed.json | cut -c1-64 && python3 -I -c 'import json,sys;[print(a[\"PackageId\"],a[\"Version\"],a[\"Type\"],a[\"FileName\"],\"SHA256:\",a[\"SHA256\"],a[\"Size\"]) for a in json.load(open(sys.argv[1]))[\"Assets\"]]' \$W/feed.json"
# Text of the public pages, tags removed, then the lines the card quotes.
PAGE='python3 -I -c "import html,re,sys;t=sys.stdin.read();t=re.sub(r\"(?s)<(script|style).*?</\\1>\",\"\",t);t=re.sub(r\"<br\\s*/?>|</p>|</li>|</h[0-9]>|</div>\",\"\\n\",t);t=re.sub(r\"<[^>]+>\",\"\",t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]"'
ev licence "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/software-license.html | $PAGE | grep -nE 'Effective date|^We grant|reverse engineer/decompile|Vendor checks|Pro allows two'"
ev privacy "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/privacy.html | $PAGE | grep -nE 'Effective date|^Free needs no account|Windows Credential Manager|LimeLM|Update requests'"
ev terms "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/terms.html | $PAGE | grep -nE 'Effective date|^Free requires no account|^Pro is|7-day trial'"
ev plans "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/plans.html | $PAGE | grep -nE '^\\\$0|month|Free and Pro both|Exports without the Studio watermark|Track-menu image without|^Erosion|^Multi-ruts, bumps|^Cameras and marshals|^Multiple editable layouts|^Track Crew'"
ev help "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/help.html | $PAGE | grep -nE 'Check for updates|^Two builders with Studio Pro'; curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/export-help.html | $PAGE | grep -nE 'includes its own compiler|^Install in MX Bikes installs'"
ev home "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/ | $PAGE | grep -nE 'Free download|Windows x64'"
# The release's changelog entry on its site (the release text isn't fetched; see the release line above).
ev changelog "curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/changelog.html | $PAGE | grep -nE '^December 28, 2026|^1\\.1\\.[345] |background account'"
# Shop, payment and donation words on the release page, README and the tool's pages (M2, M3).
ev money "for p in '' download.html plans.html help.html changelog.html software-license.html terms.html; do echo \"== mxbstudio.com/\$p\"; curl -A mxb-facts-fetch/1.0 -sSL https://mxbstudio.com/\$p | $PAGE | grep -niE 'donat|ko-?fi|patreon|paypal|buymeacoffee|stripe'; done; echo '== README'; curl -A mxb-facts-fetch/1.0 -sS https://raw.githubusercontent.com/smithtan91-netizen/mxb-studio-downloads/9518e331eff3d27984be476363881ee65019d451/README.md | grep -ciE 'donat|ko-?fi|patreon|paypal|buymeacoffee'"
