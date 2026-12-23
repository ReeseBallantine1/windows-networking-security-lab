# Reproduction guide

These instructions reproduce the core concepts in a fresh, isolated Hyper-V lab. The original results are documented in the [security investigation report](Security-Investigation-Report.md). The PowerShell scripts are newly assembled reproduction aids based on the lab commands, not additional executed evidence. Review them before running; their Windows-specific execution has not yet been validated on the VMs.

## 1. Build the environment

Create two private Hyper-V switches, one for each subnet. Attach the two Windows 11 Pro clients to different switches, and connect a Windows Server 2022 Core VM to both. Use local VM accounts. Do not bridge these private networks to production or internet-facing networks.

| VM | Interface | Static IPv4 | Prefix | Gateway |
|---|---|---|---:|---|
| NET-CLIENT01 | LAN A | 192.168.10.10 | 24 | 192.168.10.1 |
| NET-ROUTER01 | LAN A | 192.168.10.1 | 24 | None |
| NET-ROUTER01 | LAN B | 192.168.20.1 | 24 | None |
| NET-CLIENT02 | LAN B | 192.168.20.20 | 24 | 192.168.20.1 |

Assign IPv4 and gateways in the guest adapter settings or using PowerShell after identifying the correct interface. Leave DNS unspecified for this IP-only lab. Do not assign addresses already in use or change the Hyper-V host adapter.

## 2. Enable routing on Server Core

From elevated PowerShell on the router VM, inspect the two adapters, configure the addresses above, then install and initialise routing.

```powershell
Get-NetAdapter
Get-NetIPAddress -AddressFamily IPv4
Install-WindowsFeature -Name Routing -IncludeManagementTools
Restart-Computer
```

After restarting:

```powershell
Install-RemoteAccess -VpnType RoutingOnly
Get-Service RemoteAccess
Get-NetIPInterface -AddressFamily IPv4
```

Verify the two connected routes and IPv4 forwarding. Use the installed server role rather than installing Active Directory. On each VM, the network inventory script provides the relevant address, route and adapter state.

## 3. Verify network connectivity

From NET-CLIENT01:

```powershell
ping 127.0.0.1
ping 192.168.10.1
ping 192.168.20.20
tracert -d 192.168.20.20
arp -a
```

Check the return path from NET-CLIENT02. A gateway must respond to ICMP for a gateway ping test to succeed; if it does not, inspect router ICMP rules, adapter status and routes.

If cross-subnet ICMP fails and the destination's built-in echo-request rule is limited to LocalSubnet4, inspect the interface network category and existing policy before modifying rules. On each client, an elevated PowerShell rule for the active Public profile can permit ICMPv4 echo requests from only the opposite subnet. Example for NET-CLIENT02:

```powershell
New-NetFirewallRule -DisplayName "Lab - Allow Cross-Subnet ICMPv4" -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -RemoteAddress 192.168.10.0/24 -Action Allow -Profile Public
```

On Client01 use 192.168.20.0/24 instead. Use the actual active profile if it differs. Keep all firewalls enabled and review any existing rules so you do not create duplicates. Retest both directions.

## 4. Capture and compare traffic

On Client01, install Wireshark and Npcap from an authorised source, then capture the lab's Ethernet adapter. Use display filters:

| Filter | Purpose |
|---|---|
| `arp` | Local neighbour resolution |
| `icmp` | Echo requests and replies |
| `tcp.port == 8080` | Test TCP stream |
| `tcp.flags.syn == 1 && tcp.flags.ack == 0` | Initial SYN attempts |
| `tcp.analysis.retransmission` | Wireshark retransmission analysis |

Collect a baseline and blocked capture before stopping the listener. Save only lab traffic and review metadata if you intend to publish captures.

## 5. Run the controlled TCP experiment

Copy the repository's Scripts folder onto the appropriate lab VMs. From an elevated shell on NET-CLIENT02, after verifying firewall logging and that no listener is currently running:

```powershell
.\Scripts\Invoke-LabTcp8080Test.ps1
```

The script temporarily creates an explicitly scoped allow rule then a block rule. This makes the replacement experiment reproducible; the exact baseline allow policy in the original lab was not independently established.

At each prompt on NET-CLIENT02, switch to NET-CLIENT01 and record actual results:

```powershell
ping 192.168.20.20 -n 5
Test-NetConnection -ComputerName 192.168.20.20 -Port 8080
```

Expected: baseline True, blocked False (with ICMP still responding), restored True. A scoped allow does not override an existing explicit block. Investigate discrepancies rather than changing broad firewall settings. After clean-up, test TCP once more; the stopped listener should no longer be accessible.

## 6. Firewall and port observations

On NET-CLIENT02, inspect firewall profiles. The original lab enabled successful and blocked logging and increased the log size to 16384 KiB.

```powershell
Get-NetFirewallProfile
Set-NetFirewallProfile -Profile Domain,Private,Public -LogAllowed True -LogBlocked True -LogMaxSizeKilobytes 16384
```

During the baseline stage, run the fixed six-port test from Client01. Review listening state on Client02 using Get-NetTCPConnection and identify the owning process using Get-Process. Compare the results with the relevant local-time window in the firewall log. See the [script usage](../Scripts/README.md).

## 7. Authentication analysis

On Client02, verify local logon auditing and account lockout policy. Use an authorised local test account and perform one controlled incorrect-password attempt; do not repeatedly attempt passwords.

```powershell
auditpol /get /subcategory:"Logon"
net accounts
```

Use the local Security log query script to inspect Event IDs 4624 and 4625 in a bounded time range. Compare account, source address, logon type, status, substatus and process. Do not treat every successful logon as a human login or every failure as a remote attack.

## 8. Completion checklist

- [ ] Both clients route through Server Core.
- [ ] Firewall remains enabled; logging verified.
- [ ] ARP/ICMP and TCP baseline captured.
- [ ] Blocked TCP and restored connectivity independently verified.
- [ ] Port results compared with listening state and log entries.
- [ ] Failed logon fields inspected and event timeline documented.
- [ ] Temporary listener stopped; exact test rules removed.
- [ ] Remaining scoped rules and public evidence reviewed.

Do not use the scripts on systems outside this isolated lab. Record deviations from this procedure and retain the actual outputs rather than claiming expected results occurred.
