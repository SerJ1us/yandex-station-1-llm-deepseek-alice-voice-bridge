#!/system/bin/sh
# start_llm.sh — поднимает llm-alice (мост "Алиса -> DeepSeek") и sayd.sh (озвучка)
# после загрузки станции. Запускается из /system/bin/install-recovery.sh.
# Ключ: /data/llm/key, конфиг: /data/llm/llm-alice.json (читается из cwd /data/llm).

BB=/system/bin/busybox-smp
LOG=/data/llm/serve.log

# ждём, пока Android действительно загрузится (до 180 с)
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 180 ]; do
    $BB sleep 1
    i=$((i + 1))
done

# Демон пишет журнал в /data/llm/alog.log (путь /tmp/llm-alice.log заменён в бинарнике:
# /tmp на этой прошивке живёт в rootfs и после загрузки может отсутствовать).
cd /data/llm || exit 1

# adbd после загрузки остаётся в состоянии stopped (запускался вручную при получении root),
# поэтому поднимаем его здесь: без этого пропадает adb по сети 5555.
setprop ctl.start adbd

# В Android 6 нет корневого сертификата Amazon Root CA 1, через который идёт
# api.deepseek.com. Свой бандл (системные + Amazon) кладём отдельно, /system не трогаем.
export SSL_CERT_FILE=/data/llm/ca.pem

# sayd.sh озвучивает ответ модели голосом Алисы (AliceCapability, START_VOCALIZE).
# Он нужен и когда llm-alice уже работает, поэтому запускаем до проверки ниже.
if ! $BB pgrep -f '/data/llm/sayd.sh' >/dev/null 2>&1; then
    nohup sh /data/llm/sayd.sh >/dev/null 2>&1 &
    echo "$($BB date) launched sayd pid $!" >> $LOG
fi

if $BB pgrep -f '/data/llm/llm-alice' >/dev/null 2>&1; then
    echo "$($BB date) already running, skip" >> $LOG
    exit 0
fi

echo "$($BB date) starting llm-alice serve" >> $LOG
nohup /data/llm/llm-alice serve >> $LOG 2>&1 &
echo "$($BB date) launched pid $!" >> $LOG
