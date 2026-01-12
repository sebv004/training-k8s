#!/usr/bin/env bash
set -e

# Cluster status script for k8s-training kind cluster
# Shows cluster health and node status

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLUSTER_NAME="k8s-training"

echo "=== K8s Training Cluster Status ==="
echo ""

# Check if kind is installed
if ! command -v kind &> /dev/null; then
    echo "ERROR: 'kind' is not installed or not in PATH"
    exit 1
fi

# Check if cluster exists
if ! kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo "Cluster '${CLUSTER_NAME}' does not exist."
    echo ""
    echo "To create the cluster, run: ${SCRIPT_DIR}/cluster-create.sh"
    exit 1
fi

echo "Cluster '${CLUSTER_NAME}' exists."
echo ""

# Set kubectl context to our cluster
kubectl config use-context "kind-${CLUSTER_NAME}" > /dev/null 2>&1 || true

echo "Node Status:"
echo "------------"
kubectl get nodes -o wide
echo ""

# Check if all nodes are Ready
NOT_READY=$(kubectl get nodes --no-headers 2>/dev/null | grep -v " Ready " | wc -l || echo "999")

if [[ "${NOT_READY}" -gt 0 ]]; then
    echo "WARNING: ${NOT_READY} node(s) are NOT Ready"
    echo ""
    exit 1
fi

echo "All nodes are Ready!"
echo ""
echo "Cluster Info:"
echo "-------------"
echo "  Cluster name: ${CLUSTER_NAME}"
echo "  Kubectl context: kind-${CLUSTER_NAME}"
echo "  Node count: $(kubectl get nodes --no-headers | wc -l)"
echo ""
exit 0
