#!/usr/bin/env bash
set -e

# Lab 17: etcd Static Pod Failure - Verification Script
# Checks if etcd is running and kubectl works
# Exit 0 = solved, Exit 1 = not solved

# Dynamically find control plane node (works with any kind cluster name)
CONTROL_PLANE_NODE=$(docker ps --filter "name=control-plane" --format '{{.Names}}' | head -1)

echo "=== Lab 17: etcd Static Pod Failure - Verification ==="
echo ""

# Check if kubectl works (API server responding)
echo "Checking if kubectl can reach the API server..."
if ! kubectl get nodes > /dev/null 2>&1; then
    echo "FAIL: kubectl cannot reach the API server."
    echo ""
    echo "The API server is still not responding."
    echo "etcd must be running for the API server to work."
    echo ""
    echo "Lab 17 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: kubectl can reach the API server."

# Check if etcd is running
echo "Checking if etcd is running..."
ETCD_STATUS=$(kubectl get pods -n kube-system -l component=etcd -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "NotFound")

if [[ "${ETCD_STATUS}" != "Running" ]]; then
    echo "FAIL: etcd is not running (status: ${ETCD_STATUS})"
    echo ""
    echo "Current kube-system pods with etcd:"
    kubectl get pods -n kube-system | grep -i etcd || echo "  (no etcd pods found)"
    echo ""
    echo "Lab 17 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: etcd is running."

# Verify nodes are visible
echo "Checking cluster nodes..."
NODE_COUNT=$(kubectl get nodes --no-headers 2>/dev/null | wc -l)
if [[ "${NODE_COUNT}" -lt 1 ]]; then
    echo "FAIL: No nodes visible in cluster."
    echo ""
    echo "Lab 17 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: ${NODE_COUNT} node(s) visible in cluster."

echo ""
echo "Cluster control plane is fully operational!"
echo ""
echo "Lab 17 PASSED!"
echo ""
exit 0
