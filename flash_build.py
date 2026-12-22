"""Send the beta build of this repository to the station from a Mac.

dfrysinger's tc22_flash.py accepts only Geeboon's original 1.31 and 1.28 files
(an allowlist of SHA-256 sums). This helper uses the same functions of that
tool (device check, write plan, raw write in the Windows order) for a build
that is listed below by its SHA-256. Nothing else is changed: the same writes,
data from sector 52, as with the original 1.31.

It is run by install_firmware.command, which first checks the tool's files by
their SHA-256 and the build file. Run as root:
    sudo python3 -I -B flash_build.py <tool folder> <build .bin>
Without root, to print the name of a known build (exit status 1 if unknown):
    python3 -I flash_build.py --name <file>
"""
import hashlib
import os
import stat
import subprocess
import sys

# Builds that may be sent. A build is added only after it has been checked.
KNOWN_BUILDS = {
    '8aee43cd18833d0b8934fb20a1df42b5cf9ad3897ec1e52af91b61f9770266ae':
        'HC24_1.31_fanmenu_v2 BETA (C470 fan delay and minimum temperature '
        'in the Tools menu, beta/fanmenu_v2/README.md)',
}
ORIGINAL_131_SIZE = 411392


def die(msg):
    print('ERROR: ' + msg, flush=True)
    raise SystemExit(1)


def read_build(path):
    if not stat.S_ISREG(os.stat(path).st_mode):
        die('not a regular file: ' + path)
    with open(path, 'rb') as f:
        data = f.read()
    return data, hashlib.sha256(data).hexdigest()


def main():
    if len(sys.argv) == 3 and sys.argv[1] == '--name':
        try:
            _, sha = read_build(sys.argv[2])
        except OSError:
            raise SystemExit(1)
        if sha not in KNOWN_BUILDS:
            raise SystemExit(1)
        print(KNOWN_BUILDS[sha])
        return
    if len(sys.argv) != 3:
        die('usage: sudo python3 -I -B flash_build.py <tool folder> <build .bin>')
    tool_dir, path = sys.argv[1], sys.argv[2]
    if os.geteuid() != 0:
        die('run as root (sudo); the station disk is written directly')
    data, sha = read_build(path)
    if sha not in KNOWN_BUILDS:
        die('not a known build of this repository (SHA-256 %s)' % sha)
    if len(data) != ORIGINAL_131_SIZE:
        die('a 1.31 build must be %d bytes, this is %d' % (ORIGINAL_131_SIZE, len(data)))
    print('Build: ' + KNOWN_BUILDS[sha], flush=True)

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
    plan = tool.prepare(baseline, data)   # same layout as the original 1.31 (sector 52)
    print('Validated %d ordered writes against the live media snapshot' % len(plan), flush=True)
    print('Package SHA-256: ' + sha, flush=True)
    tool.flash(identity, baseline, plan)


if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        die(str(error))
