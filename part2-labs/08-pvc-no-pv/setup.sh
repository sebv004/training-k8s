#!/usr/bin/env bash
set -e

# Lab 08: PVC Pending - No Matching PV - Setup Script
# Creates a PVC that will stay Pending because no PV matches (static provisioning)

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-08"

echo "=== Lab 08: PVC Pending - No Matching PV - Setup ==="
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

# Wait for pod to show Pending state
echo "Waiting for pod to enter Pending state..."
sleep 3

echo ""
echo "=== Lab 08 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: Pods are stuck in Pending state."
echo "Your task: Figure out why and fix it!"
echo ""
echo "Good luck!"
echo ""
