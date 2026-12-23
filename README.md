
# Windows Networking & Cybersecurity Lab

## Project Overview

A hands-on cybersecurity home lab designed to develop practical skills in network engineering, packet analysis, firewall troubleshooting, security monitoring and SOC-style investigations.

I built this project using Microsoft Hyper-V as part of my transition from Third-Line IT Support into cybersecurity.

## Network Architecture

```mermaid
flowchart LR
    A["NET-CLIENT01<br/>192.168.10.10/24"] --- S1["Private Switch<br/>192.168.10.0/24"]
    S1 --- R["NET-ROUTER01<br/>192.168.10.1<br/>192.168.20.1<br/>RRAS"]
    R --- S2["Private Switch<br/>192.168.20.0/24"]
    S2 --- B["NET-CLIENT02<br/>192.168.20.20/24"]
```

| Device | Operating System | IPv4 Address | Default Gateway |
|---|---|---|---|
| NET-CLIENT01 | Windows 11 Pro | 192.168.10.10/24 | 192.168.10.1 |
| NET-ROUTER01 | Windows Server 2022 Core | 192.168.10.1/24 and 192.168.20.1/24 | None |
| NET-CLIENT02 | Windows 11 Pro | 192.168.20.20/24 | 192.168.20.1 |

## Phase 1 — Networking Fundamentals

- Hyper-V private virtual switches
- Static IPv4 addressing
- Subnet configuration
- ICMP connectivity testing
- ARP and MAC address analysis

## Phase 2 — Routing and Troubleshooting

- Dual network adapter configuration
- Routing and Remote Access Service (RRAS)
- IPv4 forwarding
- Default gateway configuration
- Cross-subnet connectivity
- Scoped Windows Firewall rules
- Bidirectional traceroute verification

### Troubleshooting Case

Cross-subnet ICMP connectivity initially failed because the existing inbound ICMP firewall rules were restricted to the local subnet.

I identified the restriction, configured scoped firewall rules and successfully restored bidirectional connectivity without disabling Windows Firewall.

## Phase 3 — Wireshark Packet Analysis

- Ethernet and IPv4 header inspection
- ARP requests and replies
- ICMP echo requests and replies
- TCP three-way handshake
- FIN-ACK analysis
- SYN retransmissions
- Firewall drop behaviour

### Packet Capture Evidence

| Capture | Packets | Analysis |
|---|---:|---|
| ARP-ICMP Analysis | 14 | ARP resolution and routed ICMP traffic |
| TCP Handshake | 7 | Successful connection establishment and initial closure |
| TCP Firewall Blocked | 11 | Unanswered SYN retransmissions and successful ICMP traffic |

A controlled TCP listener was created on port 8080 to demonstrate the difference between successful connectivity and firewall-filtered traffic.

## Phase 4 — Security Monitoring and Investigation

- Windows Firewall logging configuration
- ALLOW and DROP traffic analysis
- Controlled TCP port enumeration
- Listening port and process identification
- Windows Security Event Log analysis
- PowerShell-based evidence extraction
- Authentication failure investigation

### Firewall Investigation Results

| TCP Port | Remote Accessibility |
|---|---|
| 135 | Unsuccessful |
| 139 | Unsuccessful |
| 445 | Unsuccessful |
| 3389 | Unsuccessful |
| 5040 | Unsuccessful |
| 8080 | Successful |

Firewall logs recorded 34 dropped packets during the selected port-testing period, including retransmissions.

An unsuccessful remote connection does not necessarily indicate a firewall block. Listening service availability and firewall logs must also be investigated.

### Authentication Investigation

| Event or Field | Finding |
|---|---|
| 4624 | Successful logon |
| 4625 | Failed logon |
| Logon Type 2 | Interactive logon |
| Logon Type 5 | Service logon |
| 0xC000006A | Incorrect password |
| ::1 | IPv6 loopback address |

The controlled failed logon was identified as a local authentication failure rather than a remote attack.

## Validation Results

| Test | Result |
|---|---|
| Bidirectional subnet routing | Passed |
| TCP three-way handshake | Verified |
| Temporary TCP firewall block | Verified |
| Connectivity after removing block | Restored |
| Firewall logging | Enabled |
| Authentication failure detection | Verified |

## Tools and Technologies

- Microsoft Hyper-V
- Windows Server 2022 Core
- Windows 11 Pro
- PowerShell
- Wireshark
- RRAS
- Windows Defender Firewall
- Windows Security Event Logs

## Repository Structure

- `Screenshots/` — Implementation and investigation evidence
- `Captures/` — Wireshark packet capture files
- `Docs/` — Technical documentation

## Key Learning Outcomes

- Network design and subnet routing
- Structured network troubleshooting
- Packet-level traffic analysis
- Network security and firewall enforcement
- Security log correlation
- Evidence-based investigation
- Defensive cybersecurity fundamentals

## Ethical and Security Scope

All testing was conducted against my own isolated virtual machines in an authorised home lab environment.

## Author

**Reese Ballantine**

Third-Line IT Support | Aspiring Cybersecurity Professional
