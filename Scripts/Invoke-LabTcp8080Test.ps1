#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Interactive, temporary allow/block/restore experiment on NET-CLIENT02.
.DESCRIPTION
Creates tightly scoped test rules and a temporary TCP listener.
Run only in the documented isolated lab. Tests are performed from
NET-CLIENT01 while this script waits at the prompts.
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$localIP = '192.168.20.20'
$sourceIP = '192.168.10.10'
$port = 8080
$allowName = 'PortfolioLab-Temporary-Allow-TCP8080'
$blockName = 'PortfolioLab-Temporary-Block-TCP8080'

if ($env:COMPUTERNAME -ne 'NET-CLIENT02' -or
    -not (Get-NetIPAddress -AddressFamily IPv4 -IPAddress $localIP -ErrorAction SilentlyContinue)) {
    throw 'Run only on NET-CLIENT02 with its documented lab IPv4 address.'
}
if (Get-NetFirewallProfile | Where-Object { [string]$_.Enabled -ne 'True' }) {
    throw 'All firewall profiles must remain enabled for this experiment.'
}
if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
    throw 'Port 8080 is already in use. Stop the existing lab listener first.'
}
foreach ($name in $allowName, $blockName) {
    if (Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue) {
        throw "A test rule already exists: $name. Review and remove it before retrying."
    }
}

$listener = $null
$allowCreated = $false
$blockCreated = $false
$ruleParameters = @{
    Direction     = 'Inbound'
    Protocol      = 'TCP'
    LocalAddress  = $localIP
    RemoteAddress = $sourceIP
    LocalPort     = $port
    Profile       = 'Any'
}
try {
    $listener = [System.Net.Sockets.TcpListener]::new(
        [System.Net.IPAddress]::Parse($localIP), $port
    )
    $listener.Start(32)

    New-NetFirewallRule -Name $allowName -DisplayName $allowName @ruleParameters -Action Allow | Out-Null
    $allowCreated = $true

    Get-NetTCPConnection -LocalAddress $localIP -LocalPort $port -State Listen |
        Format-Table LocalAddress, LocalPort, State, OwningProcess

    Write-Host 'BASELINE: from Client01, test TCP 8080. Expected: True.'
    Read-Host 'Record the actual result, then press Enter' | Out-Null

    New-NetFirewallRule -Name $blockName -DisplayName $blockName @ruleParameters -Action Block | Out-Null
    $blockCreated = $true

    Write-Host 'BLOCKED: Wireshark on Client01 can capture tcp.port == 8080.'
    Write-Host 'Test ICMP and TCP 8080. Expected: ICMP succeeds; TCP fails.'
    Read-Host 'Record the actual result, then press Enter' | Out-Null

    Remove-NetFirewallRule -Name $blockName
    $blockCreated = $false
    Write-Host 'RESTORED: test TCP 8080 again. Expected: True.'
    Read-Host 'Record the actual result, then press Enter to clean up' | Out-Null
}
finally {
    if ($null -ne $listener) {
        try { $listener.Stop() } catch { Write-Warning $_.Exception.Message }
    }
    if ($blockCreated) {
        try { Remove-NetFirewallRule -Name $blockName }
        catch { Write-Warning "Review and remove leftover rule $blockName." }
    }
    if ($allowCreated) {
        try { Remove-NetFirewallRule -Name $allowName }
        catch { Write-Warning "Review and remove leftover rule $allowName." }
    }
    Write-Host 'Cleanup attempted. Verify the two test rules and listener are absent.'
}
