#!/system/bin/sh
# freeze_updatesd.sh — держит maind --updatesd в SIGSTOP, чтобы колонка не ушла
# в обязательное обновление 2.376 и не затёрла патченный boot с root.
# Запускается на загрузке из /system/bin/install-recovery.sh.
BB=/system/bin/busybox-smp
LOG=/data/freeze/freeze.log
echo "$($BB date) watcher started pid $$" >> $LOG
while true; do
  for p in /proc/[0-9]*; do
    pid=${p#/proc/}
    [ "$pid" = "$$" ] && continue
    cmd=$($BB tr '\0' ' ' < $p/cmdline 2>/dev/null) 2>/dev/null
    [ -z "$cmd" ] && continue
    case "$cmd" in
      *maind*--updatesd*)
        st=$($BB awk '/^State/{print $2}' $p/status 2>/dev/null) 2>/dev/null
        if [ "$st" != "T" ]; then
          if kill -STOP $pid 2>/dev/null; then
            echo "$($BB date) froze $pid" >> $LOG
          fi
        fi ;;
    esac
  done
  $BB sleep 3
done
