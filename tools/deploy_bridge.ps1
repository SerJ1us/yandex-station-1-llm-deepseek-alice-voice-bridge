# deploy_bridge.ps1 — восстановить мост «Алиса -> DeepSeek» на Станции 1 из этой папки.
# Usage: .\deploy_bridge.ps1 -Station 192.168.0.211
# Кладёт в /data/llm бинарник, конфиг, sayd.sh, frame.awk, start_llm.sh и заморозку,
# ставит права, проверяет хук автозапуска, запускает start_llm.sh (работающий демон не трогает)
# и печатает состояние (check_state.sh).

param(
    [string]$Station = '192.168.0.211',
    [string]$Adb = 'C:\Android\adb.exe'
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dev = "${Station}:5555"
$BB = '/system/bin/busybox-smp'

function Log([string]$m) { Write-Host "[deploy] $m" }
function AdbSh([string]$cmd) { & $Adb -s $dev shell $cmd 2>&1 }

Log "подключаюсь к $dev"
& $Adb connect $dev | Out-Null
$list = (& $Adb devices 2>&1) -join "`n"
if ($list -notmatch ([regex]::Escape($dev) + '\s+device')) {
    throw "устройство $dev не найдено. Включи колонку, проверь Wi-Fi и порт 5555 (ACCESS.md, раздел 3)."
}

$files = @(
    @{ local = 'llm-alice.patched2'; remote = '/data/llm/llm-alice';             mode = '755'; required = $true  },
    @{ local = 'llm-alice.json';     remote = '/data/llm/llm-alice.json';        mode = '644'; required = $true  },
    @{ local = 'sayd.sh';            remote = '/data/llm/sayd.sh';               mode = '755'; required = $true  },
    @{ local = 'frame.awk';          remote = '/data/llm/frame.awk';             mode = '644'; required = $true  },
    @{ local = 'start_llm.sh';       remote = '/data/llm/start_llm.sh';          mode = '755'; required = $true  },
    @{ local = 'restart_llm.sh';     remote = '/data/llm/restart_llm.sh';        mode = '755'; required = $false },
    @{ local = 'freeze_updatesd.sh'; remote = '/data/freeze/freeze_updatesd.sh'; mode = '755'; required = $false },
    @{ local = 'check_state.sh';     remote = '/data/local/tmp/check_state.sh';  mode = '755'; required = $false }
)

Log 'проверяю каталоги'
AdbSh "su 0 mkdir -p /data/llm /data/freeze" | Out-Null

foreach ($f in $files) {
    $src = Join-Path $here $f.local
    if (-not (Test-Path -LiteralPath $src)) {
        if ($f.required) { throw "нет файла $($f.local) в $here" }
        Log "пропускаю $($f.local) (нет в папке)"
        continue
    }
    $localLen = (Get-Item -LiteralPath $src).Length
    $remoteLen = ((AdbSh "su 0 $BB wc -c $($f.remote)") -join '').Trim() -split '\s+'
    $same = $remoteLen.Count -gt 0 -and $remoteLen[0] -match '^\d+$' -and [int64]$remoteLen[0] -eq $localLen
    if ($same) {
        AdbSh "su 0 chmod $($f.mode) $($f.remote)" | Out-Null
        Log "уже на месте $($f.remote) ($localLen байт)"
        continue
    }
    $tmp = '/data/local/tmp/' + $f.local
    & $Adb -s $dev push $src $tmp | Out-Null
    AdbSh "su 0 cp -f $tmp $($f.remote); su 0 chmod $($f.mode) $($f.remote)" | Out-Null
    Log "залит $($f.remote) ($localLen байт)"
}

Log 'проверяю секреты на колонке'
if ((AdbSh "su 0 $BB ls /data/llm/key") -join '' -notmatch 'key') {
    Log 'ВНИМАНИЕ: нет /data/llm/key (ключ DeepSeek) — ответов не будет'
}
if ((AdbSh "su 0 $BB ls /data/llm/ca.pem") -join '' -notmatch 'ca.pem') {
    Log 'ВНИМАНИЕ: нет /data/llm/ca.pem (CA-бандл) — TLS к api.deepseek.com упадёт'
}

Log 'проверяю хук автозапуска в /system'
$hook = (AdbSh "su 0 $BB grep -c freeze_updatesd /system/bin/install-recovery.sh") -join ''
if ($hook -notmatch '[1-9]') {
    Log 'ВНИМАНИЕ: в /system/bin/install-recovery.sh нет вызова freeze_updatesd/start_llm — автозапуска не будет'
}

Log 'запускаю start_llm.sh'
AdbSh 'su 0 sh /data/llm/start_llm.sh' | Out-Null
Start-Sleep -Seconds 3

Log 'состояние:'
AdbSh 'su 0 sh /data/local/tmp/check_state.sh' | ForEach-Object { "  $_" }

Log 'готово. Проверка голосом: «Алиса, расскажи про квантовую механику».'
