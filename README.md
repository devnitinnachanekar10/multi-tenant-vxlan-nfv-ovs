# Multi-Tenant VXLAN Overlay with NFV Service Chaining (Open vSwitch)

## Objective
Design and deploy a multi-tenant overlay network using **VXLAN** and **Open vSwitch (OVS 3.7.1)** across two VXLAN Tunnel Endpoints (`vtep1` and `VTEP-2`), isolating **Tenant A (VNI 100)** and **Tenant B (VNI 200)** while chaining Tenant A traffic through a Linux network-namespace virtual firewall NFV (`ns-fw`) configured with `iptables`.

---

## Network Topology

```text
+-------------------------------------------------------+       +-----------------------------------------------+
|                    VTEP-1 (192.168.190.137)           |       |             VTEP-2 (192.168.190.138)          |
|                                                       |       |                                               |
|  [ns-a1: 10.100.10.11/24]      [ns-b1: 10.200.20.21]  |       |  [ns-a2: 10.100.10.12/24]  [ns-b2: 10.200.20.22]|
|            |                             |            |       |            |                       |          |
|     (veth-a1/br-a1)               (veth-b1/br-b1)     |       |     (veth-a2/br-a2)         (veth-b2/br-b2)   |
|         tag=100                       tag=200         |       |         tag=100                 tag=200       |
|            |                             |            |       |            |                       |          |
|            +--------------+--------------+            |       |            +-----------+-----------+          |
|                           |                           |       |                        |                      |
|                    [ OVS: br-vxlan ]                  |       |                 [ OVS: br-vxlan ]             |
|                     /      |      \                   |       |                  /            \               |
|         (br-fw-a1)    (vxlan100)  (vxlan200)          |       |            (vxlan100)      (vxlan200)         |
|          tag=100       key=100     key=200            |       |             key=100         key=200           |
|             |              |          |               |       |                |               |              |
|     [ NFV: ns-fw ]         +----------+===============+=======+================+---------------+              |
|   fw-in:  10.100.10.254/24      Underlay IP Network (192.168.190.0/24)                                        |
|   fw-out: 10.100.20.254/24                                                                                    |
|   (iptables FORWARD rules)                                                                                    |
+-------------------------------------------------------+       +-----------------------------------------------+
