# Requires: PowerShell. Simple telnet client for the station's root telnetd (port 2323).
# Usage: .\telnet-run.ps1 -Commands @('id','ls')  (or -File <local text file with one command per line>)

param(
    [string]$HostIp = '192.168.0.211',
    [int]$Port = 2323,
    [string[]]$Commands,
    [string]$File
)

$ErrorActionPreference = 'Stop'
if ($File) { $Commands = Get-Content -LiteralPath $File }

$client = New-Object System.Net.Sockets.TcpClient
$client.Connect($HostIp, $Port)
$stream = $client.GetStream()
$stream.ReadTimeout = 1500

$out = New-Object System.Text.StringBuilder

function Read-Chunk {
    param($stream, $out, [int]$ms = 900)
    $buf = New-Object byte[] 8192
    $deadline = (Get-Date).AddMilliseconds($ms)
    while ((Get-Date) -lt $deadline) {
        try {
            if (-not $stream.DataAvailable) { Start-Sleep -Milliseconds 60; continue }
            $n = $stream.Read($buf, 0, $buf.Length)
            if ($n -le 0) { break }
            [void]$out.Append([System.Text.Encoding]::ASCII.GetString($buf, 0, $n))
        } catch { break }
    }
}

function Send-Bytes { param($stream, [byte[]]$b) $stream.Write($b, 0, $b.Length); $stream.Flush() }

# Initial negotiation: answer WILL/DO with DONT/WONT so telnetd starts the shell
Read-Chunk -stream $stream -out $out -ms 600
$neg = [byte[]](0xFF,0xFC,0x01, 0xFF,0xFE,0x01, 0xFF,0xFC,0x1F, 0xFF,0xFE,0x1F, 0xFF,0xFD,0x03, 0xFF,0xFB,0x03)
Send-Bytes -stream $stream -b $neg
Read-Chunk -stream $stream -out $out -ms 700

foreach ($cmd in $Commands) {
    $line = $cmd + "`r`n"
    Send-Bytes -stream $stream -b ([System.Text.Encoding]::UTF8.GetBytes($line))
    Read-Chunk -stream $stream -out $out -ms 1200
}

Send-Bytes -stream $stream -b ([System.Text.Encoding]::UTF8.GetBytes("exit`r`n"))
Read-Chunk -stream $stream -out $out -ms 900
$client.Close()

# Strip telnet IAC sequences and control chars for readability
$text = $out.ToString()
$text = [regex]::Replace($text, "\xFF[\xFB-\xFE].", '', 'Singleline')
$text = $text -replace "`r`n", "`n"
$text = $text -replace "`r", ''
Write-Output $text
