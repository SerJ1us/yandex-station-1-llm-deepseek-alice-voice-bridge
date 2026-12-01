#!/system/bin/sh
# sayd.sh — Алиса читает ответ DeepSeek, а её собственный ответ не звучит.
#
# 1) Как только демон отправил вопрос в модель ("question \"...\"" / "rule: question"),
#    сразу шлём cancel — её ответ отменяется до того, как начнёт звучать.
# 2) Когда в журнале появляется "LLM answered ...: \"текст\"", отправляем
#    subscribe AliceCapability + START_VOCALIZE, и Алиса читает наш текст.
#
# Кадры собирает /data/llm/frame.awk (побайтово совпадает с contrib/alice-say.py).

BB=/system/bin/busybox-smp
LOG=/data/llm/alog.log
AWK=/data/llm/frame.awk
POS=/data/llm/sayd.pos
MYLOG=/data/llm/sayd.log

log() { echo "$($BB date '+%H:%M:%S') $*" >> "$MYLOG"; }

send_cancel() {
    esc=$($BB awk -v mode=cancel -f "$AWK" /dev/null)
    { $BB printf '%b' "$esc"; $BB sleep 1; } | $BB nc 127.0.0.1 9875 >/dev/null 2>&1 &
    log "cancel sent"
}

send_say() {
    $BB printf '%s' "$1" > /data/llm/say.text
    esc=$($BB od -An -tu1 -v /data/llm/say.text | $BB awk -v mode=say -f "$AWK")
    { $BB printf '%b' "$esc"; $BB sleep 2; } | $BB nc 127.0.0.1 9875 >/dev/null 2>&1 &
    log "vocalize ${#1} chars"
}

log "sayd started, waiting for $LOG"
while [ ! -f "$LOG" ]; do $BB sleep 2; done
$BB wc -c < "$LOG" > "$POS" 2>/dev/null
log "log found, offset $(cat $POS 2>/dev/null)"

while true; do
    size=$($BB wc -c < "$LOG" 2>/dev/null)
    if [ -z "$size" ]; then $BB sleep 2; continue; fi
    pos=$(cat "$POS" 2>/dev/null)
    [ -z "$pos" ] && pos=$size
    if [ "$size" -lt "$pos" ]; then pos=0; fi
    if [ "$size" -gt "$pos" ]; then
        $BB tail -c +$((pos + 1)) "$LOG" > /data/llm/sayd.chunk 2>/dev/null
        echo "$size" > "$POS"

        # вопрос ушёл в модель -> гасим её собственный ответ заранее
        if $BB grep -qE 'question "' /data/llm/sayd.chunk; then
            send_cancel
        fi

        # пришёл ответ модели -> читаем его её голосом
        text=$($BB sed -n 's/.*LLM answered in [^:]*: "\(.*\)"$/\1/p' /data/llm/sayd.chunk | $BB tail -n 1)
        if [ -n "$text" ]; then
            send_say "$text"
        fi
    fi
    $BB sleep 0.2
done
