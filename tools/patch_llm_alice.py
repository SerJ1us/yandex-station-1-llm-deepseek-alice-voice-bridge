#!/usr/bin/env python3
"""patch_llm_alice.py — prepares llm-alice to work on Yandex Station 1.

Two patches in the llm-alice 0.4.4 binary:
  1. Log path "/tmp/llm-alice.log" -> "/data/llm/alog.log".
     On Station 1 /tmp lives in the read-only rootfs and disappears after a reboot,
     so the daemon silently lost its log and sayd.sh had nothing to read.
  2. In main.speak a conditional branch (beq) is replaced with NOP: the "say text"
     path no longer depends on the last character of the answer. Not critical for us
     (sayd.sh does the voicing), but harmless.

Usage:
    python patch_llm_alice.py llm-alice llm-alice.patched2

Expected sha256 of the result: 54ba215d7f413c9a...
"""
import hashlib
import sys

# File offsets inside the UNPACKED llm-alice 0.4.4 binary.
# Other versions are refused (byte checks below).
BRANCH_OFFSET = 0x2D9C50
BRANCH_OLD = bytes.fromhex('a900000a')   # beq 0x2d9efc
BRANCH_NEW = bytes.fromhex('e1a00000')   # nop

LOG_OFFSET = 0x385551
LOG_OLD = b'/tmp/llm-alice.log'
LOG_NEW = b'/data/llm/alog.log'          # exactly the same length, 18 bytes

EXPECTED_PATCHED_SHA256 = '54ba215d7f413c9aa3e281f3a78f396942c054c39ec3c480ff039a04561c6084'


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    data = bytearray(open(src, 'rb').read())

    if data[BRANCH_OFFSET:BRANCH_OFFSET + 4] != BRANCH_OLD:
        print('ERROR: no beq 0x2d9efc at offset 0x%X — this is a different build.' % BRANCH_OFFSET)
        return 1
    if data[LOG_OFFSET:LOG_OFFSET + len(LOG_OLD)] != LOG_OLD:
        print('ERROR: no /tmp/llm-alice.log string at offset 0x%X.' % LOG_OFFSET)
        return 1

    data[BRANCH_OFFSET:BRANCH_OFFSET + 4] = BRANCH_NEW
    data[LOG_OFFSET:LOG_OFFSET + len(LOG_OLD)] = LOG_NEW
    open(dst, 'wb').write(data)

    digest = hashlib.sha256(data).hexdigest()
    print('done:', dst)
    print('sha256:', digest)
    if digest == EXPECTED_PATCHED_SHA256:
        print('matches the reference build')
    else:
        print('WARNING: hash differs from the reference (maybe a different build)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
