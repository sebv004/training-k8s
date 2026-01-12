#!/usr/bin/env bash
set -e

# Lab 11: RBAC Permission Denied - Setup Script
# Creates a scenario where ServiceAccount lacks permissions to list pods

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-11"

echo "=== Lab 11: RBAC Permission Denied - Setup ==="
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
echo "Waiting for monitoring pod to start..."
kubectl wait --for=condition=available deployment/app-with-monitor -n "${LAB_NAME}" --timeout=120s

# Give it a moment to attempt its first API call
sleep 5

echo ""
echo "=== Lab 11 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo "Resources: serviceaccount/monitor-sa, deployment/app-with-monitor"
echo ""
echo "The customer reports: 'Monitoring sidecar keeps getting forbidden errors'"
echo ""
echo "Check the pod logs to see the error:"
echo "  kubectl logs -n ${LAB_NAME} -l app=monitor"
echo ""
echo "Good luck!"
echo ""
