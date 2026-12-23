#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Read the local firewall log for the exact Client01-to-Client02 TCP flow.
.DESCRIPTION
Start and End use local log time. Summary counts packets, not sessions.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [datetime]$Start,
    [Parameter(Mandatory)] [datetime]$End,
    [switch]$Summary
)
$ErrorActionPreference = 'Stop'

if ($env:COMPUTERNAME -ne 'NET-CLIENT02') {
    throw 'Run on NET-CLIENT02.'
}
if ($Start -ge $End) { throw 'Start must be earlier than End.' }
$logPath = Join-Path $env:SystemRoot 'System32\LogFiles\Firewall\pfirewall.log'
if (-not (Test-Path -LiteralPath $logPath -PathType Leaf)) {
    throw "Firewall log not found at $logPath. Check the configured log path."
}

$fields = @()
$records = @(
    foreach ($line in (Get-Content -LiteralPath $logPath)) {
        if ($line -match '^#Fields:\s*(.+)$') {
            $fields = $Matches[1].Trim() -split '\s+'
            continue
        }
        if ($line -match '^\s*(#|$)' -or $fields.Count -eq 0) { continue }
        $parts = $line.Trim() -split '\s+'
        if ($parts.Count -ne $fields.Count) { continue }
        $row = @{}
        for ($index = 0; $index -lt $fields.Count; $index++) {
            $row[$fields[$index]] = $parts[$index]
        }

        if ($row['protocol'] -ne 'TCP' -or
            $row['src-ip'] -ne '192.168.10.10' -or
            $row['dst-ip'] -ne '192.168.20.20' -or
            $row['action'] -notin @('ALLOW', 'DROP')) { continue }

        $stamp = [datetime]::MinValue
        $validTime = [datetime]::TryParseExact(
            "$($row['date']) $($row['time'])",
            'yyyy-MM-dd HH:mm:ss',
            [System.Globalization.CultureInfo]::InvariantCulture,
            [System.Globalization.DateTimeStyles]::None,
            [ref]$stamp
        )
        if (-not $validTime -or $stamp -lt $Start -or $stamp -ge $End) { continue }

        [PSCustomObject]@{
            Timestamp       = $stamp
            Action          = $row['action']
            SourceIP        = $row['src-ip']
            SourcePort      = $row['src-port']
            DestinationIP   = $row['dst-ip']
            DestinationPort = $row['dst-port']
            TcpFlags        = $row['tcpflags']
            ProcessId       = $row['pid']
        }
    }
)
if ($records.Count -eq 0) {
    Write-Warning 'No matching records. Check time window, log settings and rotation.'
}
if ($Summary) {
    $records | Group-Object -Property Action, DestinationPort |
        Sort-Object Count -Descending |
        Select-Object @{Name='ActionAndPort'; Expression={$_.Name}},
                      @{Name='Packets'; Expression={$_.Count}}
} else {
    $records | Sort-Object Timestamp
}
