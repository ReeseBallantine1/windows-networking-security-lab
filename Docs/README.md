# Technical validation notes

## Further reading

- [Formal security investigation report](Security-Investigation-Report.md)
- [Reproduction guide](Reproduction-Guide.md)
- [PowerShell scripts and usage](../Scripts/README.md)

## Environment

An isolated Hyper-V lab with two Windows 11 Pro clients on separate private virtual switches and a Windows Server 2022 Core router using RRAS. No upstream internet connectivity, Active Directory or external targets were required.

| Device | IP configuration | Gateway |
|---|---|---|
| NET-CLIENT01 | 192.168.10.10/24 | 192.168.10.1 |
| NET-ROUTER01 | 192.168.10.1/24 and 192.168.20.1/24 | None |
| NET-CLIENT02 | 192.168.20.20/24 | 192.168.20.1 |

## Test results

| Test | Observed result |
|---|---|
| Cross-subnet ICMP, before scoped firewall rules | Timeout despite gateway reachability |
| Cross-subnet ICMP, after scoped rules | Bidirectional success; traceroute verified router hop |
| TCP/8080 with listener running | Connection succeeded |
| TCP/8080 with temporary inbound block | Connection failed; ICMP remained successful; DROP records confirmed |
| TCP/8080 after removing temporary block | Connection restored |
| TCP/8080 after stopping listener | TCP test failed; ICMP remained successful |
| Controlled port test | Only TCP/8080 accessible among ports 135, 139, 445, 3389, 5040 and 8080 |
| Failed local logon | Event ID 4625, type 2, source ::1, substatus 0xC000006A |

## Packet capture inventory

| Capture | Frames | Findings |
|---|---:|---|
| [ARP and ICMP](../Captures/Phase3-ARP-ICMP-Analysis.pcapng) | 14 | Eight ICMP frames and six ARP frames; reply TTL 127 |
| [TCP handshake](../Captures/Phase3-TCP-Handshake.pcapng) | 7 | SYN/SYN-ACK/ACK, FIN-ACK/ACK and two ARP frames |
| [Blocked TCP](../Captures/Phase3-TCP-Firewall-Blocked.pcapng) | 11 | Five SYN attempts for one connection, four ARP frames and two ICMP frames; no TCP reply |

## Investigation conclusions

- A listening TCP socket is not necessarily remotely accessible. Compare listening state, routing, endpoint firewall policy and logged traffic.
- The selected port-testing window contained 34 logged DROP packets, including retransmissions: 10 on TCP/135, 10 on TCP/139, 9 on TCP/445 and 5 on TCP/5040. No corresponding DROP record or listener was demonstrated for TCP/3389, so its failed connection does not establish a firewall block.
- The failed authentication event originated from the local IPv6 loopback address; subsequent SYSTEM logons with type 5 were service logons. These observations do not establish a remote attack or compromise.
- The temporary firewall block was removed, the test listener was stopped, and firewall logging remained enabled.

## Scope and limitations

All tests were performed against the author's own isolated virtual machines. Results describe the observed time windows and controlled configuration. The lab is a networking and defensive security exercise, not a comprehensive security audit.

[Return to the project README](../README.md)
