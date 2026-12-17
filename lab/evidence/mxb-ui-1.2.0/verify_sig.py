"""Checks an MXB-UI update description the way its updsig.h does: ECDSA P-256 over SHA-256 of the file's exact bytes,
the signature being base64 of r|s (64 bytes), with the public key from src/update_pubkey.h (a BCRYPT_ECCPUBLIC_BLOB:
'ECS1', key length 32, then X and Y). Then checks the zip it names against its sha256.
usage: verify_sig.py <update_pubkey.h> <update.json> <update.json.sig> [<zip>]"""
import base64
import hashlib
import re
import sys

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import ec
from cryptography.hazmat.primitives.asymmetric.utils import encode_dss_signature

hdr, js, sig = sys.argv[1:4]
blob = bytes(int(x, 16) for x in re.findall(r'0x([0-9a-fA-F]{2})', open(hdr).read().split('kUpdatePubKey')[1]))
assert blob[:4] == b'ECS1' and int.from_bytes(blob[4:8], 'little') == 32, 'not an ECDSA P-256 public blob'
key = ec.EllipticCurvePublicNumbers(int.from_bytes(blob[8:40], 'big'), int.from_bytes(blob[40:72], 'big'), ec.SECP256R1()).public_key()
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
