#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
Extract named XML fields from successful and failed Windows logons.
.DESCRIPTION
Read-only local Security log query. A bounded time window and result
limit are required. Review every result before public sharing.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [datetime]$Start,
    [Parameter(Mandatory)] [datetime]$End,
    [ValidateRange(1,1000)] [int]$MaxEvents = 200
)
$ErrorActionPreference = 'Stop'

if ($env:COMPUTERNAME -ne 'NET-CLIENT02') {
    throw 'Run on NET-CLIENT02.'
}
if ($Start -ge $End) { throw 'Start must be earlier than End.' }

$filter = @{
    LogName   = 'Security'
    Id        = 4624, 4625
    StartTime = $Start
    EndTime   = $End
}
try {
    $events = @(Get-WinEvent -FilterHashtable $filter -MaxEvents $MaxEvents)
} catch {
    if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') {
        Write-Warning 'No matching Security events in the requested window.'
        return
    }
    throw
}
if ($events.Count -eq $MaxEvents) {
    Write-Warning 'Result limit reached; the timeline may be incomplete. Narrow the window.'
}
foreach ($event in ($events | Sort-Object TimeCreated)) {
    $xml = [xml]$event.ToXml()
    $data = @{}
    foreach ($entry in $xml.Event.EventData.Data) {
        $data[[string]$entry.Name] = [string]$entry.'#text'
    }
    [PSCustomObject]@{
        Timestamp             = $event.TimeCreated
        EventID               = $event.Id
        RecordID              = $event.RecordId
        TargetAccount         = $data['TargetUserName']
        TargetDomain          = $data['TargetDomainName']
        SourceAddress         = $data['IpAddress']
        Workstation           = $data['WorkstationName']
        LogonType             = $data['LogonType']
        Status                = $data['Status']
        SubStatus             = $data['SubStatus']
        LogonProcess          = $data['LogonProcessName']
        AuthenticationPackage = $data['AuthenticationPackageName']
        ProcessName           = $data['ProcessName']
    }
}
