#!/usr/bin/env python3
"""patch_llm_alice.py — готовит llm-alice к работе на Яндекс Станции 1.

Что делает (две правки в бинарнике llm-alice 0.4.4):
  1. Меняет путь журнала "/tmp/llm-alice.log" на "/data/llm/alog.log".
     На прошивке Station 1 /tmp лежит в read-only rootfs и после ребута
     отсутствует, поэтому демон молча терял журнал, а озвучка (sayd.sh)
     оставалась без данных.
  2. В main.speak заменяет условный переход (beq) на NOP: ветка «сказать
     текст» больше не зависит от последнего символа ответа. Нам это не
     критично (озвучкой занимается sayd.sh), но пусть будет.

Использование:
    python patch_llm_alice.py llm-alice llm-alice.patched2

Проверка результата — sha256 должен совпасть с 54ba215d7f413c9a…
"""
import hashlib
import sys

# Адреса — файловые смещения в РАСПАКОВАННОМ бинарнике llm-alice 0.4.4.
# Если у вас другая версия, скрипт откажется патчить (проверка байтов).
BRANCH_OFFSET = 0x2D9C50
BRANCH_OLD = bytes.fromhex('a900000a')   # beq 0x2d9efc
BRANCH_NEW = bytes.fromhex('e1a00000')   # nop

LOG_OFFSET = 0x385551
LOG_OLD = b'/tmp/llm-alice.log'
LOG_NEW = b'/data/llm/alog.log'          # ровно та же длина, 18 байт

EXPECTED_PATCHED_SHA256 = '54ba215d7f413c9aa3e281f3a78f396942c054c39ec3c480ff039a04561c6084'


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    data = bytearray(open(src, 'rb').read())

    if data[BRANCH_OFFSET:BRANCH_OFFSET + 4] != BRANCH_OLD:
        print('ОШИБКА: по смещению 0x%X не beq 0x2d9efc — это другая версия бинарника.' % BRANCH_OFFSET)
        return 1
    if data[LOG_OFFSET:LOG_OFFSET + len(LOG_OLD)] != LOG_OLD:
        print('ОШИБКА: по смещению 0x%X нет строки /tmp/llm-alice.log.' % LOG_OFFSET)
        return 1

    data[BRANCH_OFFSET:BRANCH_OFFSET + 4] = BRANCH_NEW
    data[LOG_OFFSET:LOG_OFFSET + len(LOG_OLD)] = LOG_NEW
    open(dst, 'wb').write(data)

    digest = hashlib.sha256(data).hexdigest()
    print('готово:', dst)
    print('sha256:', digest)
    if digest == EXPECTED_PATCHED_SHA256:
        print('совпадает с эталоном — бинарник тот самый')
    else:
        print('ВНИМАНИЕ: хеш отличается от эталона (возможно, другая сборка)')
    return 0


if __name__ == '__main__':
    sys.exit(main())
