#!/usr/bin/env bash
set -e

# Lab 03: ImagePullBackOff - Registry Authentication - Setup Script
# Creates a deployment referencing a private registry image without credentials

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-03"

echo "=== Lab 03: ImagePullBackOff - Registry Authentication - Setup ==="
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

# Wait for ImagePullBackOff
echo "Waiting for pod to fail image pull..."
sleep 10

echo ""
echo "=== Lab 03 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: The private-app deployment pods won't start."
echo "Your task: Figure out why and fix it!"
echo ""
echo "Good luck!"
echo ""
