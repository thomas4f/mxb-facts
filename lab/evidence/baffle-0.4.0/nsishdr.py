"""Print the texts in an NSIS 3 (Unicode, solid LZMA) installer's script that match a pattern: nsishdr.py <setup.exe> <regex>.

7-Zip unpacks such an installer's files but not its script, whose texts (addresses, registry keys, messages) sit in the
compressed header at the start of its data. Texts are printed in the order the header holds them; nothing is run."""
import lzma
import re
import struct
import sys

b = open(sys.argv[1], 'rb').read()
i = b.index(b'\xef\xbe\xad\xdeNullsoftInst')
size = struct.unpack_from('<I', b, i + 16)[0]
p = i + 24
lzma1 = {'id': lzma.FILTER_LZMA1, 'dict_size': struct.unpack_from('<I', b, p + 1)[0], 'lc': b[p] % 9, 'lp': b[p] // 9 % 5, 'pb': b[p] // 45}
header = lzma.LZMADecompressor(lzma.FORMAT_RAW, filters=[lzma1]).decompress(b[p + 5:], max_length=size + 4)
for text in re.findall(r'[ -~]{4,}', header.decode('utf-16le', 'replace')):
    if re.search(sys.argv[2], text):
        print(text)
