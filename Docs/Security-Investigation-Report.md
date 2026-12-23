# Security investigation report

**Case:** LAB-001 — Firewall enforcement and authentication triage  
**Environment:** Isolated Windows / Hyper-V home lab  
**Investigation date:** 20 December 2026 (local VM timestamps as recorded)  
**Classification:** Authorised control validation; no confirmed security incident  
**Disposition:** Test completed; temporary block removed and TCP listener stopped

[Project overview](../README.md) · [Reproduction guide](Reproduction-Guide.md) · [Validation notes](README.md)

## 1. Executive summary

The investigation tested whether a routed Windows network can distinguish IP reachability, TCP service availability, and endpoint firewall enforcement. A known TCP listener on NET-CLIENT02 (192.168.20.20:8080) was reachable from NET-CLIENT01 (192.168.10.10). A temporary inbound block then prevented the connection while ICMP remained functional. Removing the block restored TCP connectivity. The listener was subsequently stopped.

A bounded port test found that TCP/8080 was the only reachable port among six tested ports. The destination firewall recorded 34 dropped TCP packets during the selected port-testing window.

A separate, controlled wrong-password test produced Windows Security Event ID 4625 with interactive logon type 2, IPv6 loopback source (::1) and substatus 0xC000006A. The observed authentication failure was local, not a remote intrusion. No evidence of compromise was demonstrated in the investigated activity.

## 2. Scope and methodology

| Asset | Role | Address |
|---|---|---|
| NET-CLIENT01 | Test origin and Wireshark capture | 192.168.10.10/24 |
| NET-ROUTER01 | Windows Server Core RRAS router | 192.168.10.1/24 and 192.168.20.1/24 |
| NET-CLIENT02 | Destination, listener, firewall and Security logs | 192.168.20.20/24 |

The investigation used a baseline/change/retest approach. Network state, listening ports, packet flags, firewall records and Windows event fields were examined independently. Changes were restricted to the owned lab. This report analyses the recorded lab evidence; it is not a claim of a production incident or penetration test.

## 3. Evidence register

| ID | Source | What it establishes |
|---|---|---|
| E01 | [Cross-subnet traceroute](../Screenshots/Phase-2/Phase2-13-Cross-Subnet-Traceroute-Verification.png) | Routed path via the gateway |
| E02 | [ARP/ICMP capture](../Captures/Phase3-ARP-ICMP-Analysis.pcapng) | Four echo requests and replies, six ARP frames |
| E03 | [TCP handshake capture](../Captures/Phase3-TCP-Handshake.pcapng) | SYN, SYN-ACK, ACK, initial FIN-ACK/ACK closure; two ARP frames |
| E04 | [Blocked TCP capture](../Captures/Phase3-TCP-Firewall-Blocked.pcapng) | Five SYN packets from one flow, four ARP frames and two ICMP frames |
| E05 | [Firewall logging enabled](../Screenshots/Phase-4/Phase4-02-Firewall-Logging-Enabled.png) | Successful and blocked connection logging configured |
| E06 | [Firewall ALLOW/DROP comparison](../Screenshots/Phase-4/Phase4-06-Firewall-Allow-vs-Drop-Comparison.png) | Enforcement and subsequent recovery evidence |
| E07 | [Remote port test](../Screenshots/Phase-4/Phase4-10-Remote-TCP-Port-Scan.png) | Observed accessibility of six TCP ports |
| E08 | [Destination port aggregation](../Screenshots/Phase-4/Phase4-13-Port-Scan-Destination-Port-Aggregation.png) | Logged drops grouped by destination port |
| E09 | [Failed authentication event](../Screenshots/Phase-4/Phase4-19-Security-Event-4625-Detection.png) | Local failed logon recorded |
| E10 | [Event XML extraction](../Screenshots/Phase-4/Phase4-20-Security-Event-4625-XML-Extraction.png) | Named event fields available for analysis |
| E11 | [Authentication timeline](../Screenshots/Phase-4/Phase4-22-Authentication-Incident-Timeline.png) | Sequence of success and failure events |
| E12 | [Final firewall verification](../Screenshots/Phase-4/Phase4-24-Final-Firewall-Configuration-Verification.png) | Firewall logging remained enabled |
| E13 | [Final TCP verification](../Screenshots/Phase-4/Phase4-27-Final-TCP-Port-Security-Verification.png) | TCP failed after cleanup |

## 4. Timeline of the firewall and authentication investigations

Times below are the local VM log times supplied in the lab. The packet captures were collected in separate earlier sessions; they demonstrate comparable behaviour, not a verified one-to-one correlation with the December 20 firewall records.

| Time (20 Dec 2026) | Observation | Interpretation |
|---|---|---|
| 17:51:56–17:52:00 | Five ALLOW ICMP records | Routed ICMP baseline |
| 17:57:25 | ALLOW TCP; source 50638, destination 8080; PID 6292 | TCP connectivity established under effective policy |
| 18:09:31–18:09:46 | Five DROP SYNs, source port 50639 | First blocked connection attempt and retries |
| 18:11:24–18:11:39 | Five DROP SYNs, source port 50640 | Second blocked connection attempt and retries |
| 18:13:29–18:13:44 | Five DROP SYNs, source port 50641 | Third blocked connection attempt and retries |
| 18:41:27 | ALLOW TCP; source 50642, destination 8080 | Connection restored following removal of temporary rule |
| 18:55–18:58 | 34 logged DROP packets across four destination ports | Controlled port testing; includes retransmissions |
| 18:58:34 | ALLOW TCP/8080 | Test listener remained reachable during port testing |
| 22:48:23 | Two Event ID 4624 records | Successful logons; details require field inspection |
| 22:48:47 | Event ID 4625 | Controlled wrong-password attempt |
| 22:51:53 | Two Event ID 4624 records, SYSTEM / type 5 | Service logon activity |

## 5. Finding F01 — Cross-subnet ICMP blocked by firewall scope

**Observed:** Both gateway interfaces were reachable, but ping to the peer subnet initially failed. The inbound echo-request rule on the destination was limited to LocalSubnet4.

**Action:** Added inbound ICMPv4 echo-request rules restricted to the opposite /24 on the active Public profiles. Bidirectional pings and two-hop traceroutes then succeeded.

**Conclusion:** The demonstrated fault was endpoint firewall scope rather than an inability of RRAS to route. Retaining enabled firewall profiles and modifying only the necessary rule scope reduced the risk of unnecessary exposure.

## 6. Finding F02 — TCP 8080 enforcement and recovery

| Condition | ICMP | TCP/8080 | Corroborating observation |
|---|---|---|---|
| Baseline with listener | Reachable | Accessible | TCP handshake and ALLOW evidence |
| Inbound test block active | Reachable | Unsuccessful | Repeated SYNs and destination DROP logs |
| Test block removed | Reachable | Accessible | ALLOW and successful retest |
| Listener stopped | Reachable | Unsuccessful | Listener no longer present |

The blocked capture contains five SYN packets with the same source port (55397), destination port (8080) and initial TCP sequence number. Relative capture times were approximately 0, 1, 3, 7 and 15 seconds. No SYN-ACK was present; an ICMP request/reply was captured later. This supports the continued IP reachability and failed TCP connection hypothesis. The controlled policy change and destination logs provide stronger attribution than the packet capture alone.

The December 20 DROP records represent three connection attempts with five SYN packets each. They are not fifteen separate user attempts.

**Conclusion:** A failed TCP connection is not sufficient by itself to classify a firewall block. Listener availability, policy and log evidence must be checked together.

## 7. Finding F03 — Observed service exposure

| TCP port | Remote test | Logged DROP packets in selected window |
|---:|---|---:|
| 135 | Unsuccessful | 10 |
| 139 | Unsuccessful | 10 |
| 445 | Unsuccessful | 9 |
| 3389 | Unsuccessful | Not established |
| 5040 | Unsuccessful | 5 |
| 8080 | Successful | No DROP in selected port-testing window |
| **Total** | | **34** |

The local listening-port snapshot and owning process IDs were compared with remote reachability. The TCP/8080 listener belonged to PowerShell (PID 6292) in that session. Failed tests on 135, 139, 445 and 5040 were supported by destination firewall DROP evidence. TCP/3389 was not observed listening in that snapshot and lacked a corresponding DROP record; its failed test cannot be attributed to a firewall block from the available evidence.

This authorised activity resembled a limited port-discovery pattern. Packet counts include retransmissions and do not establish the number of independent scans or malicious intent.

## 8. Finding F04 — Controlled authentication failure

| Field | Recorded value | Analysis |
|---|---|---|
| Event ID | 4625 | Failed logon |
| Target account | NET-CLIENT02 | Local lab account |
| Source address | ::1 | Local IPv6 loopback |
| Logon type | 2 | Interactive |
| Status | 0xC000006D | Logon failure |
| Substatus | 0xC000006A | Incorrect password |
| Logon process | seclogo | Recorded logon mechanism |
| Authentication package | Negotiate | Recorded authentication package |

The event was created during a deliberate incorrect-password test. Later successful logon events with SYSTEM, logon type 5, and services.exe were consistent with service activity. The local failure occurred hours after the port tests. Nothing in the reviewed evidence establishes a remote login attempt, brute force, or compromise.

**Disposition:** Expected test activity. No incident escalation warranted for these specific lab events. A production analyst would still confirm context, account ownership, surrounding activity and any other indicators before closing an alert.

## 9. Recommendations and limitations

1. Maintain the documented narrow ICMP rules and audit effective inbound allowances. Do not leave test service exceptions or temporary listeners behind.
2. Keep firewall logging active; review log rotation and retention. The lab used 16 MiB per profile. This is not a substitute for centralised collection.
3. Review the lab's local password and lockout policy; minimum password length and password history should be deliberately configured according to the organisation's policy in a real environment.
4. Correlate packet captures, exact timestamps, destination port, source port, protocol and process ownership. Avoid linking separate capture sessions based only on similar traffic.
5. Validate exposure from both directions and assess routing policy, DNS/DHCP and centralised monitoring as separate future exercises.

**Limitations:** Three small packet captures, endpoint firewall logs and selected Windows events were analysed. This was a point-in-time validation, not comprehensive monitoring. No SIEM, remote compromise, vulnerability exploitation or attack attribution was demonstrated. Original captures contain routine VM capture metadata; review such metadata and screenshots before public distribution.

## 10. Closeout

Temporary block removed, listener stopped and firewall logging retained. Final ping remained successful while TCP/8080 failed, as expected with no listener. The investigation demonstrates diagnostic reasoning, evidence correlation and controlled cleanup.
