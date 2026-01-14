#!/usr/bin/env bash
set -e

# Lab 18: Worker Node NotReady (Kubelet Issue) - Verification Script
# Checks if the worker node is Ready and kubelet is running
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-18"
# Dynamically find first worker node (works with any kind cluster name)
WORKER_NODE=$(docker ps --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)
if [[ -z "${WORKER_NODE}" ]]; then
    echo "FAIL: Could not find worker node container."
    exit 1
fi

echo "=== Lab 18: Worker Node NotReady (Kubelet Issue) - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if worker node exists
if ! kubectl get node "${WORKER_NODE}" > /dev/null 2>&1; then
    echo "FAIL: Worker node '${WORKER_NODE}' not found."
    exit 1
fi

# Check if node is Ready
echo "Checking if node '${WORKER_NODE}' is Ready..."
NODE_STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")

if [[ "${NODE_STATUS}" != "True" ]]; then
    echo "FAIL: Node '${WORKER_NODE}' is not Ready (status: ${NODE_STATUS})"
    echo ""
    echo "Current node status:"
    kubectl get nodes
    echo ""
    echo "Node conditions:"
    kubectl describe node "${WORKER_NODE}" | grep -A 10 "Conditions:" || true
    echo ""
    echo "Lab 18 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: Node '${WORKER_NODE}' is Ready."

# Check if kubelet is running on the node
echo "Checking if kubelet is running on '${WORKER_NODE}'..."
KUBELET_ACTIVE=$(docker exec "${WORKER_NODE}" systemctl is-active kubelet 2>/dev/null || echo "inactive")

if [[ "${KUBELET_ACTIVE}" != "active" ]]; then
    echo "FAIL: kubelet is not active (status: ${KUBELET_ACTIVE})"
    echo ""
    echo "Kubelet must be running for the node to stay Ready."
    echo ""
    echo "Lab 18 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: kubelet is running."

echo ""
echo "Worker node '${WORKER_NODE}' is healthy!"
echo ""
echo "Lab 18 PASSED!"
echo ""
exit 0
