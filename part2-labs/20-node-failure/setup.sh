#!/usr/bin/env bash
set -e

# Lab 20: Worker Node Complete Failure - Setup Script
# Simulates complete node failure by stopping the Docker container

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-20"
# Dynamically find first worker node (works with any kind cluster name)
WORKER_NODE=$(docker ps --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)
if [[ -z "${WORKER_NODE}" ]]; then
    echo "ERROR: Could not find worker node container."
    echo "This lab requires a kind cluster with at least one worker node."
    exit 1
fi

echo "=== Lab 20: Worker Node Complete Failure - Setup ==="
echo ""

# Check that the cluster is running
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo "Using worker node: ${WORKER_NODE}"
echo ""

# Create the namespace
echo "Creating namespace '${LAB_NAME}'..."
kubectl create namespace "${LAB_NAME}" --dry-run=client -o yaml | kubectl apply -f -

# Deploy test application
echo "Deploying test application..."
kubectl apply -f "${SCRIPT_DIR}/manifests/deployment.yaml"

# Wait for deployment to be ready
echo "Waiting for deployment to be ready..."
kubectl rollout status deployment/web-app -n "${LAB_NAME}" --timeout=120s

# Show initial pod distribution
echo ""
echo "Initial pod distribution:"
kubectl get pods -n "${LAB_NAME}" -o wide

# Stop the worker node container (simulating hardware/VM failure)
echo ""
echo "Simulating worker node failure..."
docker stop "${WORKER_NODE}"

# Wait for Kubernetes to detect the failure
echo "Waiting for Kubernetes to detect node failure (this may take up to 60 seconds)..."
MAX_WAIT=90
WAITED=0
while [ $WAITED -lt $MAX_WAIT ]; do
    STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Missing")
    if [[ "${STATUS}" == "Unknown" || "${STATUS}" == "False" || "${STATUS}" == "Missing" ]]; then
        echo "Node is now detected as failed."
        break
    fi
    sleep 5
    WAITED=$((WAITED + 5))
    echo "  Waiting... (${WAITED}s)"
done

echo ""
echo "=== Lab 20 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: A worker node has completely disappeared!"
echo "          Pods that were running on it are stuck in Unknown/Terminating."
echo ""
echo "Your task: Find out what happened to the worker node and recover it!"
echo ""
echo "Start by checking: kubectl get nodes"
echo ""
echo "Good luck!"
echo ""
