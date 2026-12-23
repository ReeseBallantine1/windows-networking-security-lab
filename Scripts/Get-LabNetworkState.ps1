#Requires -Version 5.1
<#
.SYNOPSIS
Read-only network inventory for the three Windows lab VMs.
#>
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$allowedHosts = 'NET-CLIENT01', 'NET-CLIENT02', 'NET-ROUTER01'
if ($env:COMPUTERNAME -notin $allowedHosts) {
    throw 'Run this only on one of the named lab VMs.'
}

Write-Host "Network state: $env:COMPUTERNAME"
Get-NetAdapter | Sort-Object ifIndex |
    Format-Table Name, ifIndex, Status, MacAddress
Get-NetIPAddress -AddressFamily IPv4 |
    Format-Table InterfaceAlias, IPAddress, PrefixLength, AddressState
Get-NetRoute -AddressFamily IPv4 |
    Sort-Object DestinationPrefix, RouteMetric |
    Format-Table DestinationPrefix, NextHop, InterfaceAlias, RouteMetric
Get-NetIPInterface -AddressFamily IPv4 |
    Format-Table InterfaceAlias, Forwarding, ConnectionState
Get-NetConnectionProfile |
    Format-Table InterfaceAlias, NetworkCategory, IPv4Connectivity
Get-NetNeighbor -AddressFamily IPv4 |
    Format-Table InterfaceAlias, IPAddress, LinkLayerAddress, State

if ($env:COMPUTERNAME -eq 'NET-ROUTER01') {
    Get-Service -Name RemoteAccess | Format-Table Name, Status
}
