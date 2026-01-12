#!/usr/bin/env bash
set -e

# Lab 14: Taint Without Toleration - Setup Script
# Taints a node and creates a deployment without the matching toleration

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-14"

echo "=== Lab 14: Taint Without Toleration - Setup ==="
echo ""

# Check that the cluster is running
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo ""

# Get the node name (for kind cluster, it's typically k8s-training-control-plane)
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
echo "Found node: ${NODE_NAME}"

# Add a taint to the node (simulating maintenance)
echo "Adding taint to node (simulating maintenance)..."
kubectl taint nodes "${NODE_NAME}" dedicated=special:NoSchedule --overwrite

# Create the namespace
echo "Creating namespace '${LAB_NAME}'..."
kubectl create namespace "${LAB_NAME}" --dry-run=client -o yaml | kubectl apply -f -

# Apply the manifests that create the broken state
echo "Applying lab manifests..."
kubectl apply -f "${SCRIPT_DIR}/manifests/" -n "${LAB_NAME}"

# Wait for scheduler to process
echo "Waiting for scheduler to process the pod..."
sleep 3

echo ""
echo "=== Lab 14 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: After node maintenance, new pods won't schedule."
echo "Your task: Figure out why and fix the scheduling problem!"
echo ""
echo "Good luck!"
echo ""
