#!/system/bin/sh
# install-recovery.sh — стандартный скрипт AOSP (восстановление recovery из boot),
# дополнен 30.11.2026: на загрузке поднимает сторож, который держит updatesd
# в SIGSTOP, чтобы колонка не ушла в обязательное обновление 2.376 и не затёрла
# патченный boot с root. Оригинал лежит рядом как install-recovery.sh.real.
BB=/system/bin/busybox-smp
if [ -x /data/freeze/freeze_updatesd.sh ]; then
    if ! $BB pgrep -f freeze_updatesd.sh >/dev/null 2>&1; then
        nohup /system/bin/sh /data/freeze/freeze_updatesd.sh >/data/freeze/boot.log 2>&1 &
    fi
fi
# мост "Алиса -> DeepSeek": /data/llm/llm-alice serve на 127.0.0.1:9875
if [ -x /data/llm/start_llm.sh ]; then
    if ! $BB pgrep -f start_llm.sh >/dev/null 2>&1; then
        nohup /system/bin/sh /data/llm/start_llm.sh >/data/llm/boot.log 2>&1 &
    fi
fi

if [ -x /system/bin/install-recovery.sh.real ]; then
    exec /system/bin/install-recovery.sh.real
fi
