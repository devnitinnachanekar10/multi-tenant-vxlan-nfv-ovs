#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Script: setup_vtep2.sh
# Role:   Configure VTEP-2 (192.168.190.138) with Open vSwitch VXLAN overlay
#         and isolated Tenant A (ns-a2, VNI 100) and Tenant B (ns-b2, VNI 200)
#         network namespaces.
# ==============================================================================

REMOTE_VTEP="192.168.190.137"

echo "[1/3] Creating OVS bridge 'br-vxlan' and VXLAN tunnel ports..."
ovs-vsctl --may-exist add-br br-vxlan
ip link set br-vxlan up

ovs-vsctl --may-exist add-port br-vxlan vxlan100 \
  -- set interface vxlan100 type=vxlan options:remote_ip="${REMOTE_VTEP}" options:key=100

ovs-vsctl --may-exist add-port br-vxlan vxlan200 \
  -- set interface vxlan200 type=vxlan options:remote_ip="${REMOTE_VTEP}" options:key=200

echo "[2/3] Setting up Tenant A (ns-a2, VNI 100 / tag=100)..."
ip netns add ns-a2 2>/dev/null || true
ip link add veth-a2 type veth peer name br-a2 2>/dev/null || true
ip link set veth-a2 netns ns-a2
ip netns exec ns-a2 ip addr replace 10.100.10.12/24 dev veth-a2
ip netns exec ns-a2 ip link set veth-a2 up
ip netns exec ns-a2 ip link set lo up
ip link set br-a2 up
ovs-vsctl --may-exist add-port br-vxlan br-a2 tag=100

echo "[3/3] Setting up Tenant B (ns-b2, VNI 200 / tag=200)..."
ip netns add ns-b2 2>/dev/null || true
ip link add veth-b2 type veth peer name br-b2 2>/dev/null || true
ip link set veth-b2 netns ns-b2
ip netns exec ns-b2 ip addr replace 10.200.20.22/24 dev veth-b2
ip netns exec ns-b2 ip link set veth-b2 up
ip netns exec ns-b2 ip link set lo up
ip link set br-b2 up
ovs-vsctl --may-exist add-port br-vxlan br-b2 tag=200

echo "Done: VTEP-2 configured."