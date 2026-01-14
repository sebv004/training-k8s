#!/usr/bin/env bash
set -e

# Lab 20: Worker Node Complete Failure - Verification Script
# Checks if the worker node has recovered and rejoined the cluster
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-20"
# Dynamically find first worker node (works with any kind cluster name)
# Check both running and stopped containers
WORKER_NODE=$(docker ps -a --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)
if [[ -z "${WORKER_NODE}" ]]; then
    echo "FAIL: Could not find worker node container."
    exit 1
fi

echo "=== Lab 20: Worker Node Complete Failure - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if Docker container is running
echo "Checking if worker node container is running..."
if ! docker ps --format '{{.Names}}' | grep -q "^${WORKER_NODE}$"; then
    echo "FAIL: Worker node container '${WORKER_NODE}' is not running."
    echo ""
    echo "Cluster containers:"
    docker ps -a --filter "name=worker" --format "table {{.Names}}\t{{.Status}}"
    echo ""
    echo "Lab 20 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: Worker node container is running."

# Check if node is visible in Kubernetes
echo "Checking if node is visible in cluster..."
if ! kubectl get node "${WORKER_NODE}" > /dev/null 2>&1; then
    echo "FAIL: Node '${WORKER_NODE}' not found in cluster."
    echo "      The container is running but kubelet may not have reconnected yet."
    echo "      Wait a moment and try again."
    echo ""
    echo "Lab 20 NOT SOLVED"
    echo ""
    exit 1
fi

# Check if node is Ready
echo "Checking if node is Ready..."
NODE_STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")

if [[ "${NODE_STATUS}" != "True" ]]; then
    echo "FAIL: Node '${WORKER_NODE}' is not Ready (status: ${NODE_STATUS})"
    echo ""
    echo "Current node status:"
    kubectl get nodes
    echo ""
    echo "The node container is running but may still be recovering."
    echo "Wait a moment and try again."
    echo ""
    echo "Lab 20 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: Node '${WORKER_NODE}' is Ready."

echo ""
echo "Worker node has recovered and rejoined the cluster!"
echo ""
echo "Current cluster state:"
kubectl get nodes
echo ""
echo "Lab 20 PASSED!"
echo ""
exit 0
