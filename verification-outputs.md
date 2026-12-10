# Verification Outputs

## 1. OVS Bridge & VXLAN Tunnels (`vtep1` & `VTEP-2`)
- OVS Version: `3.7.1`
- Underlay IPs: `vtep1` (`192.168.190.137`) <-> `VTEP-2` (`192.168.190.138`)
- Bridge: `br-vxlan` with `vxlan100` (`key=100`, `tag=100`) and `vxlan200` (`key=200`, `tag=200`)

## 2. Tenant Isolation & NFV Firewall (`ns-fw`)
- Tenant A (`10.100.10.11` / `10.100.10.12`) and Tenant B (`10.200.20.21` / `10.200.20.22`) isolated by VNI.
- `ip netns exec ns-fw iptables -L FORWARD -v -n` shows ICMP echo-request (`icmptype 8`) packets matched and dropped by the `DROP` rule.