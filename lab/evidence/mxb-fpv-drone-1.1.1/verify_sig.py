"""Checks a plugin's own signed update the way MXB-UI's updsig.h does for plugins that name their own key: ECDSA P-256 over
SHA-256 of the description's exact bytes, the signature being base64 of r|s (64 bytes), with the public key the plugin names
in its MXBUI_UPDATE_INFO ("key": 128 hex digits, X then Y). Then checks the zip it names against its sha256.
usage: verify_sig.py <source file with MXBUI_UPDATE_INFO> <update.json> <update.json.sig> [<zip>]"""
import base64
import hashlib
import re
import sys

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import encode_dss_signature

src, js, sig = sys.argv[1:4]
k = bytes.fromhex(re.search(r'\\"key\\":\\"([0-9a-f]{128})\\"', open(src).read()).group(1))
key = ec.EllipticCurvePublicNumbers(int.from_bytes(k[:32], 'big'), int.from_bytes(k[32:], 'big'), ec.SECP256R1()).public_key()
print('key from', src, k.hex()[:16] + '...')
data = open(js, 'rb').read()
rs = base64.b64decode(open(sig, 'rb').read().strip())
try:
    key.verify(encode_dss_signature(int.from_bytes(rs[:32], 'big'), int.from_bytes(rs[32:], 'big')), data, ec.ECDSA(hashes.SHA256()))
    print('signature: valid for', js)
except InvalidSignature:
    print('signature: INVALID for', js)
if len(sys.argv) > 4:
    want = re.search(r'"sha256":"([0-9a-f]{64})"', data.decode()).group(1)
    got = hashlib.sha256(open(sys.argv[4], 'rb').read()).hexdigest()
    print('zip sha256', got, 'matches' if got == want else 'DOES NOT MATCH', 'the signed sha256')
