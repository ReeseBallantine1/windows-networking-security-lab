# Windows Networking & Cybersecurity Lab

## Project Overview

A hands-on cybersecurity home lab designed to develop practical skills in network engineering, packet analysis, firewall troubleshooting, security monitoring and SOC-style investigations.

I built this project using Microsoft Hyper-V as part of my transition from Third-Line IT Support into cybersecurity.

## Project deliverables

- [Security investigation report](./Docs/Security-Investigation-Report.md) — evidence register, timeline, findings, scope and closeout.
- [Reproduction guide](./Docs/Reproduction-Guide.md) — lab build, validation and cleanup procedure.
- [PowerShell scripts](./Scripts/README.md) — repeatable, lab-scoped investigation and validation commands.
- [Technical validation notes](./Docs/README.md) — recorded tests and packet inventory.

The scripts were prepared after the manual lab exercise and have not yet been executed on the Windows VMs. The captures and screenshots document the original observed results.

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

### Selected Evidence

**Private Hyper-V switch configuration**

![Private Hyper-V switch configuration](./Screenshots/Phase-1/01-NET-LAB-SWITCH-Created.png)

**Initial local connectivity tests**

![NET-CLIENT01 initial ping tests](./Screenshots/Phase-1/03-NET-CLIENT01-Ping-Tests.png)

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

### Selected Evidence

**RRAS and IPv4 forwarding verification**

![RRAS service and IPv4 forwarding verification](./Screenshots/Phase-2/Phase2-06-RRAS-and-IP-Forwarding-Verification.png)

**Successful cross-subnet traceroute**

![Two-hop traceroute through the Windows Server router](./Screenshots/Phase-2/Phase2-13-Cross-Subnet-Traceroute-Verification.png)

[View successful cross-subnet ping test](./Screenshots/Phase-2/Phase2-12-Cross-Subnet-Connectivity-Success.png)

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
| [ARP-ICMP Analysis](./Captures/Phase3-ARP-ICMP-Analysis.pcapng) | 14 | ARP resolution and routed ICMP traffic |
| [TCP Handshake](./Captures/Phase3-TCP-Handshake.pcapng) | 7 | Successful connection establishment and initial closure |
| [TCP Firewall Blocked](./Captures/Phase3-TCP-Firewall-Blocked.pcapng) | 11 | Unanswered SYN retransmissions and successful ICMP traffic |

A controlled TCP listener was created on port 8080 to demonstrate the difference between successful connectivity and firewall-filtered traffic.

### Selected Evidence

**ICMP echo requests and replies across the routed network**

![Wireshark ICMP echo request and reply capture](./Screenshots/Phase-3/Phase3-02-ICMP-Echo-Request-and-Reply.png)

**TCP SYN retransmissions during the firewall block test**

![Wireshark TCP SYN retransmission analysis](./Screenshots/Phase-3/Phase3-TCP-SYN-Retransmissions.png.png)

Additional packet analysis: [SYN](./Screenshots/Phase-3/Phase3-12-TCP-SYN-Flag-Analysis.png) · [SYN-ACK](./Screenshots/Phase-3/Phase3-13-TCP-SYN-ACK-Flag-Analysis.png.png)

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

**Firewall DROP log evidence**

![Windows Firewall dropped TCP traffic log](./Screenshots/Phase-4/Phase4-05-Firewall-Dropped-TCP-Traffic.png)

[View the controlled remote TCP port test](./Screenshots/Phase-4/Phase4-10-Remote-TCP-Port-Scan.png)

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

**Event ID 4625 detection**

![Windows Security Event 4625 detection](./Screenshots/Phase-4/Phase4-19-Security-Event-4625-Detection.png)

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

- [Screenshots/Phase-1/](./Screenshots/Phase-1/) — Networking fundamentals (3 screenshots)
- [Screenshots/Phase-2/](./Screenshots/Phase-2/) — Routing and troubleshooting (17 screenshots)
- [Screenshots/Phase-3/](./Screenshots/Phase-3/) — Wireshark packet analysis (18 screenshots)
- [Screenshots/Phase-4/](./Screenshots/Phase-4/) — Firewall and Windows security investigations (25 screenshots)
- [Captures/](./Captures/) — Three original Wireshark packet captures
- [Docs/](./Docs/) — Investigation report, reproduction guide and technical validation notes
- [Scripts/](./Scripts/) — Five PowerShell reproduction scripts and usage guidance

Selected screenshots are displayed throughout this README. Each phase folder contains the full supporting evidence.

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
