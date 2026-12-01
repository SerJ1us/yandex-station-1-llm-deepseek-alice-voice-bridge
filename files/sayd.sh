#!/system/bin/sh
# sayd.sh РІР‚вЂќ Р С’Р В»Р С‘РЎРѓР В° Р С•РЎвЂљР Р†Р ВµРЎвЂЎР В°Р ВµРЎвЂљ РЎвЂљР ВµР С”РЎРѓРЎвЂљР С•Р С DeepSeek, Р С‘ Р ВµРЎвЂ РЎРѓР С•Р В±РЎРѓРЎвЂљР Р†Р ВµР Р…Р Р…РЎвЂ№Р в„– Р С•РЎвЂљР Р†Р ВµРЎвЂљ Р Р…Р Вµ Р В·Р Р†РЎС“РЎвЂЎР С‘РЎвЂљ.
#
# 1) Р С™Р В°Р С” РЎвЂљР С•Р В»РЎРЉР С”Р С• Р Т‘Р ВµР СР С•Р Р… Р С•РЎвЂљР С—РЎР‚Р В°Р Р†Р С‘Р В» Р Р†Р С•Р С—РЎР‚Р С•РЎРѓ Р Р† Р СР С•Р Т‘Р ВµР В»РЎРЉ ("question \"...\"" / "rule: question"),
#    РЎРѓРЎР‚Р В°Р В·РЎС“ РЎв‚¬Р В»РЎвЂР С cancel РІР‚вЂќ Р ВµРЎвЂ Р С•РЎвЂљР Р†Р ВµРЎвЂљ Р С•РЎвЂљР СР ВµР Р…РЎРЏР ВµРЎвЂљРЎРѓРЎРЏ Р Т‘Р С• РЎвЂљР С•Р С–Р С•, Р С”Р В°Р С” Р Р…Р В°РЎвЂЎР Р…РЎвЂРЎвЂљ Р В·Р Р†РЎС“РЎвЂЎР В°РЎвЂљРЎРЉ.
# 2) Р С™Р С•Р С–Р Т‘Р В° Р Р† Р В¶РЎС“РЎР‚Р Р…Р В°Р В»Р Вµ Р С—Р С•РЎРЏР Р†Р В»РЎРЏР ВµРЎвЂљРЎРѓРЎРЏ "LLM answered ...: \"РЎвЂљР ВµР С”РЎРѓРЎвЂљ\"", Р С•РЎвЂљР С—РЎР‚Р В°Р Р†Р В»РЎРЏР ВµР С
#    subscribe AliceCapability + START_VOCALIZE Р С‘ Р С’Р В»Р С‘РЎРѓР В° РЎвЂЎР С‘РЎвЂљР В°Р ВµРЎвЂљ Р Р…Р В°РЎв‚¬ РЎвЂљР ВµР С”РЎРѓРЎвЂљ.
#
# Р С™Р В°Р Т‘РЎР‚РЎвЂ№ РЎРѓР С•Р В±Р С‘РЎР‚Р В°Р ВµРЎвЂљ /data/llm/frame.awk (Р С—Р С•Р В±Р В°Р в„–РЎвЂљР С•Р Р†Р С• РЎРѓР С•Р Р†Р С—Р В°Р Т‘Р В°Р ВµРЎвЂљ РЎРѓ contrib/alice-say.py).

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

        # Р Р†Р С•Р С—РЎР‚Р С•РЎРѓ РЎС“РЎв‚¬РЎвЂР В» Р Р† Р СР С•Р Т‘Р ВµР В»РЎРЉ -> Р С–Р В°РЎРѓР С‘Р С Р ВµРЎвЂ РЎРѓР С•Р В±РЎРѓРЎвЂљР Р†Р ВµР Р…Р Р…РЎвЂ№Р в„– Р С•РЎвЂљР Р†Р ВµРЎвЂљ Р В·Р В°РЎР‚Р В°Р Р…Р ВµР Вµ
        if $BB grep -qE 'question "' /data/llm/sayd.chunk; then
            send_cancel
        fi

        # Р С—РЎР‚Р С‘РЎв‚¬РЎвЂР В» Р С•РЎвЂљР Р†Р ВµРЎвЂљ Р СР С•Р Т‘Р ВµР В»Р С‘ -> РЎвЂЎР С‘РЎвЂљР В°Р ВµР С Р ВµР С–Р С• Р ВµРЎвЂ Р С–Р С•Р В»Р С•РЎРѓР С•Р С
        text=$($BB sed -n 's/.*LLM answered in [^:]*: "\(.*\)"$/\1/p' /data/llm/sayd.chunk | $BB tail -n 1)
        if [ -n "$text" ]; then
            send_say "$text"
        fi
    fi
    $BB sleep 0.2
done
