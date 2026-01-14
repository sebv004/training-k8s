#!/usr/bin/env bash
set -e

# Lab 18: Worker Node NotReady (Kubelet Issue) - Setup Script
# Stops the kubelet service on a worker node to cause NotReady status

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-18"
# Dynamically find first worker node (works with any kind cluster name)
WORKER_NODE=$(docker ps --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)
if [[ -z "${WORKER_NODE}" ]]; then
    echo "ERROR: Could not find worker node container."
    echo "This lab requires a kind cluster with at least one worker node."
    exit 1
fi

echo "=== Lab 18: Worker Node NotReady (Kubelet Issue) - Setup ==="
echo ""

# Check that the cluster is running
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo ""

echo "Using worker node: ${WORKER_NODE}"
echo ""

# Create the namespace
echo "Creating namespace '${LAB_NAME}'..."
kubectl create namespace "${LAB_NAME}" --dry-run=client -o yaml | kubectl apply -f -

# Create a test deployment
echo "Creating test deployment..."
kubectl create deployment test-app --image=nginx:1.21 -n "${LAB_NAME}" --replicas=2

# Wait for deployment to be ready
echo "Waiting for deployment to be ready..."
kubectl rollout status deployment/test-app -n "${LAB_NAME}" --timeout=60s || true

# Stop the kubelet on worker node
echo "Stopping kubelet on '${WORKER_NODE}'..."
docker exec "${WORKER_NODE}" systemctl stop kubelet

# Wait for node to transition to NotReady
echo "Waiting for node to transition to NotReady (this may take up to 40 seconds)..."
MAX_WAIT=60
WAITED=0
while [ $WAITED -lt $MAX_WAIT ]; do
    STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")
    if [[ "${STATUS}" == "False" || "${STATUS}" == "Unknown" ]]; then
        echo "Node is now NotReady."
        break
    fi
    sleep 5
    WAITED=$((WAITED + 5))
    echo "  Waiting... (${WAITED}s)"
done

echo ""
echo "=== Lab 18 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: One of your worker nodes is showing NotReady status."
echo "          Pods on that node are being evicted."
echo ""
echo "Your task: Find out why the worker node is NotReady and fix it!"
echo ""
echo "Start by checking: kubectl get nodes"
echo ""
echo "Good luck!"
echo ""
