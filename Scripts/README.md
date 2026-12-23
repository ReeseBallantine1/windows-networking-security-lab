# PowerShell reproduction scripts

These scripts were assembled from the manual lab workflow after the original practical tests. They are intended for Windows PowerShell 5.1 on the three named, isolated VMs. They have been code-reviewed, but not executed on the Windows lab VMs. The screenshots and captures are the evidence of the original manual tests.

## Script inventory

| Script | Where | Purpose |
|---|---|---|
| [Get-LabNetworkState.ps1](Get-LabNetworkState.ps1) | Any lab VM | Read-only adapter, IP, route and ARP/neighbor inventory |
| [Test-LabConnectivity.ps1](Test-LabConnectivity.ps1) | NET-CLIENT01 | Fixed, six-port authorised connectivity test |
| [Invoke-LabTcp8080Test.ps1](Invoke-LabTcp8080Test.ps1) | NET-CLIENT02 (admin) | Interactive TCP 8080 baseline, block, restore and cleanup |
| [Get-LabFirewallEvidence.ps1](Get-LabFirewallEvidence.ps1) | NET-CLIENT02 (admin) | Read-only firewall log extraction, with packet aggregation |
| [Get-LabLogonEvents.ps1](Get-LabLogonEvents.ps1) | NET-CLIENT02 (admin) | Read-only named-field extraction for events 4624 and 4625 |

## Running the scripts

From the repository's root directory on the correct VM:

```powershell
.\Scripts\Get-LabNetworkState.ps1
.\Scripts\Test-LabConnectivity.ps1
```

The network inventory is a human-readable display; the TCP test returns objects that can be exported if needed.

The interactive TCP experiment changes only the temporary, explicitly named TCP/8080 test rules and creates a local listener. It rejects non-lab hostnames/IPs, an existing listener or test rule, and disabled firewalls. A finally block attempts cleanup. Read the [reproduction guide](../Docs/Reproduction-Guide.md) before use.

### Firewall investigation

The following example uses the historical port-test window. Substitute the local times for your new lab run. End is exclusive.

```powershell
.\Scripts\Get-LabFirewallEvidence.ps1 -Start '2026-12-20T18:55:00' -End '2026-12-20T18:59:00' -Summary
```

Without the Summary switch, matching records are returned individually. Results count logged packets and preserve the distinction between packet retries and connection attempts. The script reads the standard firewall log only; if the file has rotated or logging was disabled, absence of records does not prove absence of traffic.

### Authentication triage

```powershell
.\Scripts\Get-LabLogonEvents.ps1 -Start '2026-12-20T22:48:00' -End '2026-12-20T22:53:00' -MaxEvents 200
```

The result includes named XML fields suitable for investigation. Review account names, addresses, machine identifiers and timestamps before sharing outputs.

### Cleanup verification

After the interactive experiment completes on Client02, verify:

```powershell
Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue
Get-NetFirewallRule -Name 'PortfolioLab-Temporary-Allow-TCP8080','PortfolioLab-Temporary-Block-TCP8080' -ErrorAction SilentlyContinue
Get-NetFirewallProfile | Format-Table Name, Enabled, LogAllowed, LogBlocked
```

If interrupted, inspect and remove only the leftover rules with these exact names after confirming their ownership. Do not disable the firewall or loosen execution policy globally to run a script. Use your approved script-execution process.

[Return to project README](../README.md)
