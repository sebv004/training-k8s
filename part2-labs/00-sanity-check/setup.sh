#!/usr/bin/env bash
set -e

# Lab 00: Sanity Check - Setup Script
# Creates a deployment with replicas: 0 (broken state)

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-00"

echo "=== Lab 00: Sanity Check - Setup ==="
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

# Wait for deployment to be created
echo "Waiting for deployment to be created..."
kubectl wait --for=condition=available=false deployment/sanity-check -n "${LAB_NAME}" --timeout=10s 2>/dev/null || true

echo ""
echo "=== Lab 00 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: A deployment has been created but no pods are running."
echo "Your task: Figure out why and fix it!"
echo ""
echo "Good luck!"
echo ""
