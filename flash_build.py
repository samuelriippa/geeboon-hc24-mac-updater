"""Send a firmware file that dfrysinger's tool does not accept, from a Mac.

dfrysinger's tc22_flash.py accepts only Geeboon's original 1.31 and 1.28 files
for the HC24 and TC22 (an allowlist of SHA-256 sums). This helper uses the
same functions of that tool (device check, write plan, raw write in the
Windows order) for a file that is listed below by its SHA-256:

- the beta build of this repository (HC24/TC22). The same writes as with the
  original 1.31, data from sector 52.
- Geeboon's original 1.32 for the TA305 and HA310 (EXPERIMENTAL: not yet tried
  with this helper). The tool fits the write plan to the file's size. The only
  other change: the file name on the station's disk is set to the file's own
  name (HA310_TA305_1.32MAINLANG.bin), as a copy in Windows would name it,
  instead of the HC24 name in the tool's recorded Windows copy.

Before writing, the tool checks the station's disk (USB identity, size, boot
sector, empty FAT and directory). If anything differs from the recorded HC24
disk, it stops and writes nothing.

It is run by install_firmware.command, which first checks the tool's files by
their SHA-256 and the firmware file. Run as root:
    sudo python3 -I -B flash_build.py <tool folder> <firmware .bin>
Without root, to print the name of a known file (exit status 1 if unknown):
    python3 -I flash_build.py --name <file>
"""
import hashlib
import os
import stat
import struct
import subprocess
import sys

# Files that may be sent. A file is added only after it has been checked.
# name, size in bytes, and the (short, long) file name on the station's disk
# (None: keep the name of the tool's recorded copy).
KNOWN_BUILDS = {
    '8aee43cd18833d0b8934fb20a1df42b5cf9ad3897ec1e52af91b61f9770266ae': (
        'HC24_1.31_fanmenu_v2 BETA (C470 fan delay and minimum temperature '
        'in the Tools menu, beta/fanmenu_v2/README.md)',
        411392, None),
    'f7bf4fd95d40472afd14b41dd0617d14e66d4719ff2161d2cdf7393a02f7ad76': (
        "Geeboon's original firmware 1.32 for the TA305 and HA310 "
        '(EXPERIMENTAL: not yet tried with this script)',
        408222, (b'HA310_~1BIN', 'HA310_TA305_1.32MAINLANG.bin')),
}

# The tool's recorded Windows copy (the HC24/TC22 1.31 file).
ROOT_LBA = 28
RECORDED_SHORT = b'HC24_T~1BIN'
RECORDED_LONG = 'HC24_TC22_1.31RELEASE_MAINLANG.bin'


def die(msg):
    print('ERROR: ' + msg, flush=True)
    raise SystemExit(1)


def read_build(path):
    if not stat.S_ISREG(os.stat(path).st_mode):
        die('not a regular file: ' + path)
    with open(path, 'rb') as f:
        data = f.read()
    return data, hashlib.sha256(data).hexdigest()


# ---- FAT long file names (VFAT): 13 UTF-16 characters per entry ----

def lfn_checksum(short):
    s = 0
    for b in short:
        s = (((s >> 1) | ((s & 1) << 7)) + b) & 0xFF
    return s


def lfn_count(name):
    return (len(name) + 12) // 13


def lfn_part(entry):
    chars = struct.unpack('<13H', entry[1:11] + entry[14:26] + entry[28:32])
    return ''.join(chr(c) for c in chars if c not in (0, 0xFFFF))


def lfn_entry(name, index, last, checksum):
    part = [ord(c) for c in name[(index - 1) * 13:index * 13]]
    if len(part) < 13:
        part += [0] + [0xFFFF] * (12 - len(part))
    chars = struct.pack('<13H', *part)
    entry = bytearray(32)
    entry[0] = index | (0x40 if last else 0)
    entry[1:11] = chars[0:10]
    entry[11] = 0x0F                      # long file name entry
    entry[13] = checksum
    entry[14:26] = chars[10:22]
    entry[28:32] = chars[22:26]
    return entry


def rename_entry(sector, short, long):
    """Rename the recorded file's directory entry (and its long name entries)."""
    data = bytearray(sector)
    found = [i for i in range(0, len(data), 32) if data[i:i + 11] == RECORDED_SHORT]
    if len(found) != 1:
        raise ValueError('the recorded file entry was not found exactly once')
    offset = found[0]
    count = lfn_count(RECORDED_LONG)
    if lfn_count(long) != count or len(short) != 11 or offset < 32 * count:
        raise ValueError('the new file name does not fit the recorded entries')
    old_sum = lfn_checksum(RECORDED_SHORT)
    name = ''
    for index in range(1, count + 1):
        entry = data[offset - 32 * index:offset - 32 * (index - 1)]
        if (entry[0] != index | (0x40 if index == count else 0)
                or entry[11] != 0x0F or entry[13] != old_sum):
            raise ValueError('unexpected long file name entries in the recorded copy')
        name += lfn_part(entry)
    if name != RECORDED_LONG:
        raise ValueError('unexpected file name in the recorded copy')
    new_sum = lfn_checksum(short)
    for index in range(1, count + 1):
        at = offset - 32 * index
        data[at:at + 32] = lfn_entry(long, index, index == count, new_sum)
    data[offset:offset + 11] = short
    return bytes(data)


def rename_plan(plan, short, long):
    renamed = []
    count = 0
    for lba, data in plan:
        if lba == ROOT_LBA:
            data = rename_entry(data, short, long)
            count += 1
        renamed.append((lba, data))
    if count == 0:
        raise ValueError('the write plan has no directory writes')
    return renamed


def main():
    if len(sys.argv) == 3 and sys.argv[1] == '--name':
        try:
            _, sha = read_build(sys.argv[2])
        except OSError:
            raise SystemExit(1)
        if sha not in KNOWN_BUILDS:
            raise SystemExit(1)
        print(KNOWN_BUILDS[sha][0])
        return
    if len(sys.argv) != 3:
        die('usage: sudo python3 -I -B flash_build.py <tool folder> <firmware .bin>')
    tool_dir, path = sys.argv[1], sys.argv[2]
    if os.geteuid() != 0:
        die('run as root (sudo); the station disk is written directly')
    data, sha = read_build(path)
    if sha not in KNOWN_BUILDS:
        die('not a known file of this repository (SHA-256 %s)' % sha)
    name, size, disk_name = KNOWN_BUILDS[sha]
    if len(data) != size:
        die('this file must be %d bytes, it is %d' % (size, len(data)))
    print('File: ' + name, flush=True)

    sys.path.insert(0, os.path.abspath(tool_dir))
    import tc22_flash as tool  # dfrysinger's tool, checked by the calling script

    identity, info = tool.identify()
    tool.check_mounted(info)
    print('Verified GEEBOON-MSD on /dev/%s (USB 0484:5722, 512 KiB)' % identity[0], flush=True)
    fd = tool.open_media(identity[0], os.O_RDONLY)
    try:
        baseline = tool.snapshot(fd)
    finally:
        os.close(fd)
    plan = tool.prepare(baseline, data)   # the tool's layout: data from sector 52
    if disk_name:
        plan = rename_plan(plan, *disk_name)
        print('File name on the station disk: ' + disk_name[1], flush=True)
    print('Validated %d ordered writes against the live media snapshot' % len(plan), flush=True)
    print('Package SHA-256: ' + sha, flush=True)
    tool.flash(identity, baseline, plan)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        die(str(error))
