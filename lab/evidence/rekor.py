#!/usr/bin/env python3
"""Find a file's build attestations in Sigstore's public log (Rekor) by its SHA-256, and print who signed each.

Usage: rekor.py <sha256> [<sha256> ...]

GitHub's build provenance attestations (actions/attest-build-provenance) for public repositories are signed with a
short-lived Sigstore certificate and logged in Rekor, where anyone can look them up by the attested file's SHA-256 without
a GitHub account. For each log entry this prints when it was logged and, from the signing certificate, the workflow, the
repository, the ref, the commit, the event that started the run and the run's address (the Fulcio extensions,
OID 1.3.6.1.4.1.57264.1.*). Why not `gh attestation verify`: it reads the attestations through GitHub's API, which a
session here can't always reach; this reads the same entries from Sigstore's log. It doesn't check the signature chain
itself; it shows what the log holds.
"""
import base64
import json
import re
import subprocess
import sys
import urllib.request

REKOR = 'https://rekor.sigstore.dev/api/v1'
FIELDS = {  # Fulcio certificate extensions: https://github.com/sigstore/fulcio/blob/main/docs/oid-info.md
    '1.3.6.1.4.1.57264.1.8': 'issuer',
    '1.3.6.1.4.1.57264.1.9': 'build signer (workflow)',
    '1.3.6.1.4.1.57264.1.12': 'source repository',
    '1.3.6.1.4.1.57264.1.13': 'source commit',
    '1.3.6.1.4.1.57264.1.14': 'source ref',
    '1.3.6.1.4.1.57264.1.20': 'build trigger (event)',
    '1.3.6.1.4.1.57264.1.21': 'run',
    '1.3.6.1.4.1.57264.1.22': 'source repository visibility',
}


def get(url, data=None):
    req = urllib.request.Request(url, data=json.dumps(data).encode() if data else None,
                                 headers={'Content-Type': 'application/json', 'User-Agent': 'mxb-facts-rekor/1.0'})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def cert_fields(pem):
    text = subprocess.run(['openssl', 'x509', '-noout', '-text'], input=pem, capture_output=True, check=True).stdout
    lines = text.decode('utf-8', 'replace').splitlines()
    out = {}
    for i, line in enumerate(lines):
        oid = line.strip().rstrip(':')
        if oid in FIELDS and i + 1 < len(lines):
            # The value is a DER string: drop the tag and length bytes openssl prints in front of it (a length byte can
            # print as a letter, so an address is cut at its scheme).
            v = lines[i + 1].strip()
            out[FIELDS[oid]] = v[v.index('https://'):] if 'https://' in v else re.sub(r'^[^A-Za-z0-9/]*', '', v)
    return out


def main():
    for h in sys.argv[1:]:
        uuids = sorted(get(f'{REKOR}/index/retrieve', {'hash': f'sha256:{h}'}))
        print(f'== sha256:{h}: {len(uuids)} log entr{"y" if len(uuids) == 1 else "ies"}')
        for u in uuids:
            entry = next(iter(get(f'{REKOR}/log/entries/{u}').values()))
            body = json.loads(base64.b64decode(entry['body']))
            pems = re.findall(r'"(LS0t[A-Za-z0-9+/=]+)"', json.dumps(body))
            print(f'  entry {u}, log index {entry["logIndex"]}, logged at {entry["integratedTime"]} (Unix time), '
                  f'kind {body["kind"]}')
            for pem in pems[:1]:
                for k, v in cert_fields(base64.b64decode(pem)).items():
                    print(f'    {k}: {v}')


if __name__ == '__main__':
    main()
