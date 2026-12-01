#!/system/bin/sh
LOG=/data/llm/serve.log
cd /data/llm || exit 1
export SSL_CERT_FILE=/data/llm/ca.pem
p=$(/system/bin/busybox-smp pgrep -f '^/data/llm/llm-alice serve')
if [ -n "$p" ]; then echo "already running: $p"; exit 0; fi
echo "$(/system/bin/busybox-smp date) manual start" >> $LOG
nohup /data/llm/llm-alice serve >> $LOG 2>&1 &
echo "launched $!"
