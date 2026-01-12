#!/usr/bin/env bash
set -e

# Lab 12: Wrong ServiceAccount - Setup Script
# Creates a scenario where RBAC is correctly configured but pod uses wrong SA

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-12"

echo "=== Lab 12: Wrong ServiceAccount - Setup ==="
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
echo "Waiting for api-client pod to start..."
kubectl wait --for=condition=available deployment/api-client -n "${LAB_NAME}" --timeout=120s

# Give it a moment to attempt its first API call
sleep 5

echo ""
echo "=== Lab 12 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo "Resources: serviceaccount/api-sa, role/api-role, rolebinding/api-binding, deployment/api-client"
echo ""
echo "The customer reports: 'We set up RBAC correctly but still getting forbidden'"
echo ""
echo "RBAC resources are already configured. Check them with:"
echo "  kubectl get sa,roles,rolebindings -n ${LAB_NAME}"
echo ""
echo "Check the pod logs:"
echo "  kubectl logs -n ${LAB_NAME} -l app=api-client"
echo ""
echo "Good luck!"
echo ""
