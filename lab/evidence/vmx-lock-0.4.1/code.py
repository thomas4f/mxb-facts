#!/usr/bin/env python3
"""What the code of vmx-lock does, in words: code.py <folder with the decompiled programs>. None of the
code itself is shown. Each finding names the functions it was read in and the SHA-256 of their text as Ghidra 11.3.2 writes it
(../DecompileAll.java), so anyone can decompile the release files with run.sh and read the same functions."""
import hashlib, re, sys
FINDINGS = [
 ('find-game', 'vmxl-setup.exe', 'FUN_140002e60', "The installer reads Steam's folder from the registry, then Steam's library list and its file on MX Bikes, to find mxbikes.exe."),
 ('install', 'vmxl-setup.exe', 'FUN_140003d00 FUN_140005c20', "Install writes dinput8.dll and plugins\\vmxl.dlo. A dinput8.dll that isn't its own goes to vmxl_other first; one already there is kept beside it under a numbered name. Uninstall deletes its own files and moves the newest one back."),
 ('runas', 'vmxl-setup.exe', 'FUN_140002ad0', 'The installer starts itself again with the Windows verb "runas", only after Windows refused it access to the game folder.'),
 ('sharing-box', 'vmxl-setup.exe', 'FUN_1400053f0 FUN_140004f60', 'The box for swap sharing shows enabled under [sharing] in swaps.ini, and is ticked when the file says nothing; the choice is written back there.'),
 ('loader', 'dinput8.dll', 'FUN_180001120 FUN_1800011a0 DirectInput8Create', "It loads vmxl_other\\dinput8.dll when there is one, else the one in Windows' system folder, and passes the game's call on to it."),
 ('startup', 'vmxl.dlo', 'Startup', 'It reads swaps.ini: enabled under [updates], [settings] and [sharing], each 1 when not set. A 0 skips the update check, everything to do with swaps, or the sharing of them.'),
 ('update', 'vmxl.dlo', 'FUN_1800488a0 FUN_18000ec30 FUN_180001760', "One request for the newest version's number, compared with its own; then a message with a button that opens the download page in the browser. Nothing is downloaded or started."),
 ('sharing', 'vmxl.dlo', 'EventInit EventDeinit FUN_18002baa0 FUN_18002b660 FUN_18002e150 FUN_1800298b0 FUN_18001fc40 FUN_180029f90', "Only in an event on a server that has a name. Two codes, both SHA-256 hashes: one of the server's name and the track, one of that, the race number and the rider's name. Sent: your own code, your bike and the name of your swap. Received: the same for others, at most 200 riders; names that could lead out of the swaps folder are refused."),
 ('sharing-riders', 'vmxl.dlo', 'FUN_18000c4b0 FUN_180012240', "What is handed over for sending is taken for your own race number only. The others' codes are worked out on your PC from the game's list of riders, and compared with the ones received."),
 ('game-checks', 'vmxl.dlo', 'FUN_180024620 FUN_1800243d0 FUN_180024330', "Before it changes anything for swaps: the game's build must be one in its list, and each place must hold the bytes, size and position it expects, once. Any difference leaves swaps off and writes why to the log."),
 ('game-changes', 'vmxl.dlo', 'FUN_180008680 FUN_180006670 FUN_180012b80 FUN_1800085a0 FUN_180035a60', "The changes: the game's functions that load a bike and open a file, the one that puts a folder's name together, the one that shows a frame (to draw its messages), and the messages of the game's window."),
 ('swap', 'vmxl.dlo', 'FUN_180016870 FUN_1800159f0', "While the game loads a bike, the folder's name it puts together becomes the swap's. A file the swap doesn't have comes from the normal bike. Nothing is written."),
 ('input', 'vmxl.dlo', 'FUN_180044080', 'The mouse reaches it only while one of its own messages is shown; otherwise everything goes on to the game.'),
 ('link', 'vmxl.dlo', 'FUN_18005b100 FUN_18005aa90 FUN_180035170', "When you choose to link your PC: it listens on 127.0.0.1 only, for at most 10 minutes, and opens its site's link page in the default browser. Your PC's name is in that page's address. Your Steam ID comes back from its server after you sign in there; the plugin keeps it and shows it as your GUID."),
]
d, text = sys.argv[1], {}
for name, prog, funcs, words in FINDINGS:
    if prog not in text: text[prog] = {m[1]: m[0] for m in re.finditer(r'^// ==== (\S+) .*?(?=^// ==== |\Z)', open(f'{d}/{prog}.c').read(), re.S | re.M)}
    print(f'== {name} ({prog})\n{words}')
    for f in funcs.split(): print(f'   {f}: {len(text[prog][f].splitlines())} lines, SHA-256 {hashlib.sha256(text[prog][f].encode()).hexdigest()}')
