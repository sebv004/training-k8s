#!/usr/bin/env bash
set -e

# Lab 04: Service Selector Mismatch - Setup Script
# Creates a scenario where Service selector doesn't match Pod labels

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-04"

echo "=== Lab 04: Service Selector Mismatch - Setup ==="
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

# Wait for deployment to be ready
echo "Waiting for backend pods to start..."
kubectl wait --for=condition=available deployment/backend -n "${LAB_NAME}" --timeout=60s

echo ""
echo "=== Lab 04 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo "Resources: deployment/backend, service/backend-svc"
echo ""
echo "The customer reports: 'Can't reach the backend service - curl times out'"
echo ""
echo "Good luck!"
echo ""
