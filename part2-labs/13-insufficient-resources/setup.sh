#!/usr/bin/env bash
set -e

# Lab 13: Insufficient Resources - Setup Script
# Creates a deployment requesting more resources than any node can provide

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-13"

echo "=== Lab 13: Insufficient Resources - Setup ==="
echo ""

# Check that the cluster is running
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo ""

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
echo "=== Lab 13 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: A data processing deployment has been stuck in Pending for 20 minutes."
echo "Your task: Figure out why it won't schedule and fix it!"
echo ""
echo "Good luck!"
echo ""
