# make-release.ps1 — собирает архив для GitHub Releases.
#
#   .\tools\make-release.ps1 -Binary C:\path\llm-alice.patched2
#
# Что кладём: документы, конфиг, скрипты, CA-бандл, бинарник демона (MIT, с текстом лицензии
# автора) и LICENSES\. Чего НЕ кладём по юридическим причинам: AliceBridge.apk и boot-образы
# (чужие/производные от прошивки Яндекса) — см. THIRD-PARTY.md.
#
# Результат: dist\station1-llm-kit.zip
# Дальше: GitHub -> Releases -> Draft a new release -> прикрепить архив.

param(
    [string]$Binary = '',
    [string]$CaBundle = ''
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $repo 'dist'
$kit = Join-Path $dist 'station1-llm-kit'

Remove-Item $kit -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $kit, (Join-Path $kit 'LICENSES') | Out-Null

# 1. Документы и скрипты — плоско, как ожидает GUIDE.md
$flat = @(
    'GUIDE.md', 'ACCESS.md', 'README.md', 'NOTICE.md', 'THIRD-PARTY.md',
    'LICENSE', 'checksums.txt',
    (Join-Path 'files' 'llm-alice.json'),
    (Join-Path 'files' 'sayd.sh'),
    (Join-Path 'files' 'frame.awk'),
    (Join-Path 'files' 'start_llm.sh'),
    (Join-Path 'files' 'restart_llm.sh'),
    (Join-Path 'files' 'freeze_updatesd.sh'),
    (Join-Path 'files' 'install-recovery.sh'),
    (Join-Path 'tools' 'check_state.sh'),
    (Join-Path 'tools' 'deploy_bridge.ps1'),
    (Join-Path 'tools' 'telnet-run.ps1'),
    (Join-Path 'tools' 'patch_llm_alice.py')
)
foreach ($rel in $flat) {
    $src = Join-Path $repo $rel
    if (Test-Path -LiteralPath $src) { Copy-Item $src (Join-Path $kit (Split-Path -Leaf $rel)) -Force }
}

# 2. CA-бандл (публичные корневые сертификаты)
$pem = if ($CaBundle) { $CaBundle } else { Join-Path $repo 'files\ca-bundle.pem' }
if (Test-Path -LiteralPath $pem) { Copy-Item $pem (Join-Path $kit 'ca-bundle.pem') -Force }

# 3. Бинарник демона (MIT lemeshovich) + текст его лицензии
if ($Binary) {
    if (-not (Test-Path -LiteralPath $Binary)) { throw "нет файла $Binary" }
    Copy-Item $Binary (Join-Path $kit 'llm-alice.patched2') -Force
    $mit = @(
        'MIT License', '',
        'Copyright (c) 2026 lemeshovich', '',
        'Программа llm-alice: https://github.com/lemeshovich/jbl-link-portable-hackalice', '',
        'В этой сборке изменены две вещи (см. tools/patch_llm_alice.py):',
        '  1) путь журнала /tmp/llm-alice.log -> /data/llm/alog.log;',
        '  2) в main.speak условный переход заменён на NOP.', '',
        'Permission is hereby granted, free of charge, to any person obtaining a copy',
        'of this software and associated documentation files (the "Software"), to deal',
        'in the Software without restriction, including without limitation the rights',
        'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell',
        'copies of the Software, and to permit persons to whom the Software is',
        'furnished to do so, subject to the following conditions:', '',
        'The above copyright notice and this permission notice shall be included in all',
        'copies or substantial portions of the Software.', '',
        'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR',
        'IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,',
        'FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE',
        'AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER',
        'LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,',
        'OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE',
        'SOFTWARE.'
    ) -join "`r`n"
    [IO.File]::WriteAllText((Join-Path $kit 'LICENSES\llm-alice-MIT.txt'), $mit, (New-Object Text.UTF8Encoding($true)))
} else {
    Write-Host '[i] бинарник не передан: соберём набор без него (пользователь пропатчит сам)'
}

# 4. Номер сборки + архив
$stamp = (Get-Date -Format 'yyyyMMdd-HHmm')
Set-Content -Path (Join-Path $kit 'VERSION.txt') -Value "station1-llm-kit $stamp" -Encoding UTF8
Remove-Item (Join-Path $dist 'station1-llm-kit.zip') -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $kit '*') -DestinationPath (Join-Path $dist 'station1-llm-kit.zip') -CompressionLevel Optimal

Get-ChildItem $dist -Filter '*.zip' | ForEach-Object { '{0}  {1:N2} МБ' -f $_.Name, ($_.Length / 1MB) }
Write-Host "готово: $dist"
