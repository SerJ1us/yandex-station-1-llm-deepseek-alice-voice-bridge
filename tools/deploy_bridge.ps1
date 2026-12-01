# deploy_bridge.ps1 — restore the "Alice -> DeepSeek" bridge on Yandex Station 1.
# Usage: .\deploy_bridge.ps1 -Station 192.168.0.211
# Copies the daemon, config, sayd.sh, frame.awk, start_llm.sh and the OTA freeze guard into
# /data, fixes permissions, checks the autostart hook, runs start_llm.sh (it does not restart a
# running daemon) and prints the state via check_state.sh.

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

Log "connecting to $dev"
& $Adb connect $dev | Out-Null
$list = (& $Adb devices 2>&1) -join "`n"
if ($list -notmatch ([regex]::Escape($dev) + '\s+device')) {
    throw "device $dev not found. Power the station on, check Wi-Fi and port 5555 (see ACCESS.md, section 3)."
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

Log 'creating directories'
AdbSh "su 0 mkdir -p /data/llm /data/freeze" | Out-Null

foreach ($f in $files) {
    $src = Join-Path $here $f.local
    if (-not (Test-Path -LiteralPath $src)) {
        if ($f.required) { throw "missing $($f.local) in $here" }
        Log "skip $($f.local) (not found)"
        continue
    }
    $localLen = (Get-Item -LiteralPath $src).Length
    $remoteLen = ((AdbSh "su 0 $BB wc -c $($f.remote)") -join '').Trim() -split '\s+'
    $same = $remoteLen.Count -gt 0 -and $remoteLen[0] -match '^\d+$' -and [int64]$remoteLen[0] -eq $localLen
    if ($same) {
        AdbSh "su 0 chmod $($f.mode) $($f.remote)" | Out-Null
        Log "already in place: $($f.remote) ($localLen bytes)"
        continue
    }
    $tmp = '/data/local/tmp/' + $f.local
    & $Adb -s $dev push $src $tmp | Out-Null
    AdbSh "su 0 cp -f $tmp $($f.remote); su 0 chmod $($f.mode) $($f.remote)" | Out-Null
    Log "uploaded $($f.remote) ($localLen bytes)"
}

Log 'checking secrets on the station'
if ((AdbSh "su 0 $BB ls /data/llm/key") -join '' -notmatch 'key') {
    Log 'WARNING: /data/llm/key is missing (LLM API key) - there will be no answers'
}
if ((AdbSh "su 0 $BB ls /data/llm/ca.pem") -join '' -notmatch 'ca.pem') {
    Log 'WARNING: /data/llm/ca.pem is missing (CA bundle) - TLS to the API will fail'
}

Log 'checking the autostart hook in /system'
$hook = (AdbSh "su 0 $BB grep -c freeze_updatesd /system/bin/install-recovery.sh") -join ''
if ($hook -notmatch '[1-9]') {
    Log 'WARNING: /system/bin/install-recovery.sh has no freeze_updatesd/start_llm call - nothing will start on boot'
}

Log 'running start_llm.sh'
AdbSh 'su 0 sh /data/llm/start_llm.sh' | Out-Null
Start-Sleep -Seconds 3

Log 'state:'
AdbSh 'su 0 sh /data/local/tmp/check_state.sh' | ForEach-Object { "  $_" }

Log 'done. Voice check: ask "Alice, tell me about quantum mechanics".'
