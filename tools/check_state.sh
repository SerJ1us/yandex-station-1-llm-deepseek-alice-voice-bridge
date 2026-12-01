#!/system/bin/sh
# check_state.sh — быстрое состояние моста «Алиса -> DeepSeek» и заморозки OTA.
# Запускать: su 0 sh /data/local/tmp/check_state.sh   (после ребута, переезда, «что-то молчит»)

BB=/system/bin/busybox-smp

echo "== процессы =="
for p in /proc/[0-9]*; do
    c=$(tr '\000' ' ' < "$p/cmdline" 2>/dev/null)
    case "$c" in
        *llm-alice*|*sayd*) echo "${p#/proc/} :: $c" ;;
    esac
done

echo "== порты =="
$BB netstat -tln 2>/dev/null | $BB grep -E '5555|9875'

echo "== adbd =="
getprop init.svc.adbd

echo "== dns =="
echo "dns1=$(getprop net.dns1) dns2=$(getprop net.dns2)"

echo "== заморозка OTA =="
pid=$($BB pgrep -f 'maind --updatesd' | $BB head -1)
if [ -n "$pid" ]; then
    echo "updatesd pid=$pid state=$($BB grep -m1 '^State:' /proc/$pid/status | $BB awk '{print $2}') (T = заморожен)"
else
    echo "updatesd не найден"
fi
$BB tail -n 2 /data/freeze/freeze.log 2>/dev/null

echo "== журнал демона =="
$BB tail -n 3 /data/llm/alog.log 2>/dev/null

echo "== журнал озвучки =="
$BB tail -n 3 /data/llm/sayd.log 2>/dev/null
