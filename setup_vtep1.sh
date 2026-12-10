#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Script: setup_vtep1.sh
# Role:   Configure VTEP-1 (192.168.190.137) with Open vSwitch VXLAN overlay,
#         Tenant A (VNI 100) and Tenant B (VNI 200) namespaces, and the
#         virtual firewall NFV (ns-fw) service chain.
# ==============================================================================

REMOTE_VTEP="192.168.190.138"

echo "[1/4] Creating OVS bridge 'br-vxlan' and VXLAN tunnel ports..."
ovs-vsctl --may-exist add-br br-vxlan
ip link set br-vxlan up

ovs-vsctl --may-exist add-port br-vxlan vxlan100 \
  -- set interface vxlan100 type=vxlan options:remote_ip="${REMOTE_VTEP}" options:key=100

ovs-vsctl --may-exist add-port br-vxlan vxlan200 \
  -- set interface vxlan200 type=vxlan options:remote_ip="${REMOTE_VTEP}" options:key=200

echo "[2/4] Setting up Tenant A (ns-a1, VNI 100 / tag=100)..."
ip netns add ns-a1 2>/dev/null || true
ip link add veth-a1 type veth peer name br-a1 2>/dev/null || true
ip link set veth-a1 netns ns-a1
ip netns exec ns-a1 ip addr replace 10.100.10.11/24 dev veth-a1
ip netns exec ns-a1 ip link set veth-a1 up
ip netns exec ns-a1 ip link set lo up
ip link set br-a1 up
ovs-vsctl --may-exist add-port br-vxlan br-a1 tag=100

echo "[3/4] Setting up Tenant B (ns-b1, VNI 200 / tag=200)..."
ip netns add ns-b1 2>/dev/null || true
ip link add veth-b1 type veth peer name br-b1 2>/dev/null || true
ip link set veth-b1 netns ns-b1
ip netns exec ns-b1 ip addr replace 10.200.20.21/24 dev veth-b1
ip netns exec ns-b1 ip link set veth-b1 up
ip netns exec ns-b1 ip link set lo up
ip link set br-b1 up
ovs-vsctl --may-exist add-port br-vxlan br-b1 tag=200

echo "[4/4] Deploying Virtual Firewall NFV (ns-fw) for Tenant A..."
ip netns add ns-fw 2>/dev/null || true
ip netns exec ns-fw sysctl -w net.ipv4.ip_forward=1 >/dev/null
ip netns exec ns-fw ip link set lo up

# Ingress leg from Tenant A into ns-fw
ip link add fw-in type veth peer name br-fw-in 2>/dev/null || true
ip link set fw-in netns ns-fw
ip netns exec ns-fw ip addr replace 10.100.10.254/24 dev fw-in
ip netns exec ns-fw ip link set fw-in up
ip link set br-fw-in up
ovs-vsctl --may-exist add-port br-vxlan br-fw-in tag=100

# Egress leg from ns-fw toward VXLAN segment 100
ip link add fw-out type veth peer name br-fw-a1 2>/dev/null || true
ip link set fw-out netns ns-fw
ip netns exec ns-fw ip addr replace 10.100.20.254/24 dev fw-out
ip netns exec ns-fw ip link set fw-out up
ip link set br-fw-a1 up
ovs-vsctl --may-exist add-port br-vxlan br-fw-a1 tag=100

# Enable Proxy ARP and sample firewall policy (drop ICMP echo-request)
ip netns exec ns-fw sysctl -w net.ipv4.conf.fw-in.proxy_arp=1 >/dev/null
ip netns exec ns-fw sysctl -w net.ipv4.conf.fw-out.proxy_arp=1 >/dev/null

ip netns exec ns-fw iptables -F FORWARD
ip netns exec ns-fw iptables -A FORWARD -p icmp --icmp-type echo-request -j DROP

echo "Done: VTEP-1 and NFV firewall (ns-fw) configured."