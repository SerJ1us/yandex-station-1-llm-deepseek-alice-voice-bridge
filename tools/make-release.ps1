# make-release.ps1 — собирает архивы для GitHub Releases.
#
#   .\tools\make-release.ps1                       # только набор без бинарников (~50 КБ)
#   .\tools\make-release.ps1 -Binary C:\path\llm-alice.patched2
#   .\tools\make-release.ps1 -Binary ... -BootRoot ...\boot-root.img -BootStock ...\boot.img -AliceBridge ...\AliceBridge-1.0.21.apk
#
# Результат: dist\station1-llm-kit.zip и (если переданы бинарники) dist\station1-llm-kit-full.zip
# Дальше: GitHub -> Releases -> Draft a new release -> прикрепить файлы из dist\.

param(
    [string]$Binary,
    [string]$BootRoot,
    [string]$BootStock,
    [string]$AliceBridge,
    [string]$PatchBoot
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $repo 'dist'
$lite = Join-Path $dist 'station1-llm-kit'
$full = Join-Path $dist 'station1-llm-kit-full'

Remove-Item $lite, $full -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $lite, $full | Out-Null

# 1. Документы и скрипты — в оба набора, плоско (как в GUIDE.md)
$flat = @(
    'GUIDE.md', 'ACCESS.md', 'README.md', 'NOTICE.md', 'LICENSE', 'checksums.txt',
    (Join-Path 'files' 'llm-alice.json'),
    (Join-Path 'files' 'sayd.sh'),
    (Join-Path 'files' 'frame.awk'),
    (Join-Path 'files' 'start_llm.sh'),
    (Join-Path 'files' 'restart_llm.sh'),
    (Join-Path 'files' 'freeze_updatesd.sh'),
    (Join-Path 'files' 'install-recovery.sh'),
    (Join-Path 'files' 'ca-bundle.pem'),
    (Join-Path 'tools' 'check_state.sh'),
    (Join-Path 'tools' 'deploy_bridge.ps1'),
    (Join-Path 'tools' 'telnet-run.ps1'),
    (Join-Path 'tools' 'patch_llm_alice.py')
)
foreach ($rel in $flat) {
    $src = Join-Path $repo $rel
    if (-not (Test-Path -LiteralPath $src)) { continue }
    Copy-Item $src (Join-Path $lite (Split-Path -Leaf $rel)) -Force
}

# 2. Бинарник демона — в оба набора, если передан
if ($Binary) {
    if (-not (Test-Path -LiteralPath $Binary)) { throw "нет файла $Binary" }
    Copy-Item $Binary (Join-Path $lite 'llm-alice.patched2') -Force
}

# 3. Root-часть — только в полный набор
$fullOnly = @{ $BootRoot = 'boot-root.img'; $BootStock = 'boot.img'; $AliceBridge = 'AliceBridge-1.0.21.apk'; $PatchBoot = 'patch_boot.py' }
foreach ($k in $fullOnly.Keys) {
    if ($k -and (Test-Path -LiteralPath $k)) { Copy-Item $k (Join-Path $full $fullOnly[$k]) -Force }
}

# 4. Полный набор = копия лёгкого + тяжёлые файлы
Copy-Item (Join-Path $lite '*') $full -Force

# 5. Архивы
Remove-Item (Join-Path $dist 'station1-llm-kit.zip'), (Join-Path $dist 'station1-llm-kit-full.zip') -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $lite '*') -DestinationPath (Join-Path $dist 'station1-llm-kit.zip') -CompressionLevel Optimal
$hasFull = (Get-ChildItem $full -File | Where-Object { $_.Extension -in '.img', '.apk' }).Count -gt 0
if ($hasFull) {
    Compress-Archive -Path (Join-Path $full '*') -DestinationPath (Join-Path $dist 'station1-llm-kit-full.zip') -CompressionLevel Optimal
}

Get-ChildItem $dist -Filter '*.zip' | ForEach-Object {
    '{0}  {1:N2} МБ' -f $_.Name, ($_.Length / 1MB)
}
Write-Host "готово: $dist"
