#!/usr/bin/env bash
set -e

# Cluster deletion script for k8s-training kind cluster
# Cleanly removes the training cluster

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="k8s-training"

echo "=== K8s Training Cluster Deletion ==="
echo ""

# Check if kind is installed
if ! command -v kind &> /dev/null; then
    echo "ERROR: 'kind' is not installed or not in PATH"
    exit 1
fi

# Check if cluster exists
if ! kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo "Cluster '${CLUSTER_NAME}' does not exist."
    echo "Nothing to delete."
    exit 0
fi

echo "Deleting cluster '${CLUSTER_NAME}'..."
echo ""

# Delete the cluster
kind delete cluster --name "${CLUSTER_NAME}"

echo ""
echo "=== Cluster Deleted Successfully ==="
echo ""
echo "The '${CLUSTER_NAME}' cluster has been removed."
echo "To create a new cluster, run: ${SCRIPT_DIR}/cluster-create.sh"
