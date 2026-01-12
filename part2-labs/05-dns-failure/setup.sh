#!/usr/bin/env bash
set -e

# Lab 05: DNS Resolution Failure - Setup Script
# Creates a scenario where NetworkPolicy blocks DNS traffic

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-05"

echo "=== Lab 05: DNS Resolution Failure - Setup ==="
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
echo "Waiting for webapp pods to start..."
kubectl wait --for=condition=available deployment/webapp -n "${LAB_NAME}" --timeout=60s

echo ""
echo "=== Lab 05 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo "Resources: deployment/webapp, networkpolicy/strict-egress"
echo ""
echo "The customer reports: 'App can't connect to database - hostname not found'"
echo ""
echo "Good luck!"
echo ""
