#Requires -Version 5.1
<#
.SYNOPSIS
Run the same bounded, authorised six-port check used in the lab.
.DESCRIPTION
Only NET-CLIENT01 can run this script; the destination and ports
are fixed to the isolated lab. No discovery of other hosts.
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

if ($env:COMPUTERNAME -ne 'NET-CLIENT01' -or
    -not (Get-NetIPAddress -AddressFamily IPv4 -IPAddress '192.168.10.10' -ErrorAction SilentlyContinue)) {
    throw 'Run on NET-CLIENT01 with its documented lab IPv4 address.'
}

$target = '192.168.20.20'
$ports = 135, 139, 445, 3389, 5040, 8080
$ping = Test-Connection -ComputerName $target -Count 2 -Quiet -ErrorAction SilentlyContinue

Write-Host "ICMP reachability: $ping"
foreach ($port in $ports) {
    $test = Test-NetConnection -ComputerName $target -Port $port -InformationLevel Quiet -WarningAction SilentlyContinue
    [PSCustomObject]@{
        DestinationIP    = $target
        Port             = $port
        TcpTestSucceeded = [bool]$test
    }
}
