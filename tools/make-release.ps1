# make-release.ps1 - build the archive for GitHub Releases.
#
#   .\tools\make-release.ps1 -Binary C:\path\llm-alice.patched2
#
# Included: docs, config, scripts, CA bundle, the daemon binary (MIT, with the author's license
# text) and LICENSES\. Deliberately NOT included for legal reasons: AliceBridge.apk and boot
# images (third-party / derived from Yandex firmware) - see THIRD-PARTY.md.
#
# Output: dist\station1-llm-kit.zip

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

# 1. Docs and scripts - flat, as GUIDE.md expects
$flat = @(
    'GUIDE.md', 'ACCESS.md', 'GET-ROOT.md', 'README.md', 'NOTICE.md', 'THIRD-PARTY.md',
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

# 2. CA bundle (public root certificates)
$pem = if ($CaBundle) { $CaBundle } else { Join-Path $repo 'files\ca-bundle.pem' }
if (Test-Path -LiteralPath $pem) { Copy-Item $pem (Join-Path $kit 'ca-bundle.pem') -Force }

# 3. Daemon binary (MIT, lemeshovich) plus the author's license text
if ($Binary) {
    if (-not (Test-Path -LiteralPath $Binary)) { throw "missing file: $Binary" }
    Copy-Item $Binary (Join-Path $kit 'llm-alice.patched2') -Force
    $mit = @(
        'MIT License', '',
        'Copyright (c) 2026 lemeshovich', '',
        'llm-alice: https://github.com/lemeshovich/jbl-link-portable-hackalice', '',
        'This build changes two things (see tools/patch_llm_alice.py):',
        '  1) log path /tmp/llm-alice.log -> /data/llm/alog.log;',
        '  2) in main.speak a conditional branch (beq) is replaced with NOP.', '',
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
    Write-Host '[i] no -Binary given: building the kit without the daemon (user patches it himself)'
}

# 4. Control sums over the kit's own files (flat names, as in the guide)
$kitFiles = Get-ChildItem $kit -File | Where-Object { $_.Name -ne 'checksums.txt' } | Sort-Object Name
$sums = @('SHA-256 files of the station kit (flat paths)', '')
foreach ($f in $kitFiles) { $sums += ("{0}  {1}" -f (Get-FileHash $f.FullName -Algorithm SHA256).Hash.ToLower(), $f.Name) }
[IO.File]::WriteAllText((Join-Path $kit 'checksums.txt'), (($sums -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))

# 5. Version stamp + archive
$stamp = (Get-Date -Format 'yyyyMMdd-HHmm')
Set-Content -Path (Join-Path $kit 'VERSION.txt') -Value "station1-llm-kit $stamp" -Encoding UTF8
Remove-Item (Join-Path $dist 'station1-llm-kit.zip') -ErrorAction SilentlyContinue
Compress-Archive -Path (Join-Path $kit '*') -DestinationPath (Join-Path $dist 'station1-llm-kit.zip') -CompressionLevel Optimal

Get-ChildItem $dist -Filter '*.zip' | ForEach-Object { '{0}  {1:N2} MB' -f $_.Name, ($_.Length / 1MB) }
Write-Host "done: $dist"
