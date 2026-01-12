#!/usr/bin/env bash
set -e

# Cluster creation script for k8s-training kind cluster
# Creates a multi-node kind cluster for Kubernetes training labs

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${SCRIPT_DIR}/kind-config.yaml"
CLUSTER_NAME="k8s-training"

echo "=== K8s Training Cluster Setup ==="
echo ""

# Check if kind is installed
if ! command -v kind &> /dev/null; then
    echo "ERROR: 'kind' is not installed or not in PATH"
    echo ""
    echo "Please install kind first:"
    echo "  - macOS: brew install kind"
    echo "  - Linux: See https://kind.sigs.k8s.io/docs/user/quick-start/#installation"
    exit 1
fi

echo "Found kind: $(kind version)"
echo ""

# Check if cluster already exists
if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
    echo "Cluster '${CLUSTER_NAME}' already exists."
    echo ""
    read -p "Do you want to delete it and create a new one? [y/N] " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "Deleting existing cluster..."
        kind delete cluster --name "${CLUSTER_NAME}"
        echo "Existing cluster deleted."
        echo ""
    else
        echo "Keeping existing cluster. Skipping creation."
        echo ""
        echo "Current kubectl context: $(kubectl config current-context)"
        exit 0
    fi
fi

# Verify config file exists
if [[ ! -f "${CONFIG_FILE}" ]]; then
    echo "ERROR: Config file not found: ${CONFIG_FILE}"
    exit 1
fi

echo "Creating cluster '${CLUSTER_NAME}' with config: ${CONFIG_FILE}"
echo "This may take a few minutes..."
echo ""

# Create the cluster
kind create cluster --config "${CONFIG_FILE}"

echo ""
echo "Waiting for all nodes to be Ready..."

# Wait for all nodes to be Ready (timeout after 5 minutes)
TIMEOUT=300
ELAPSED=0
INTERVAL=5

while true; do
    # Get node status
    NOT_READY=$(kubectl get nodes --no-headers 2>/dev/null | grep -v " Ready " | wc -l || echo "999")

    if [[ "${NOT_READY}" -eq 0 ]]; then
        echo "All nodes are Ready!"
        break
    fi

    if [[ "${ELAPSED}" -ge "${TIMEOUT}" ]]; then
        echo "ERROR: Timeout waiting for nodes to be Ready"
        kubectl get nodes
        exit 1
    fi

    echo "  Waiting for ${NOT_READY} node(s) to be Ready... (${ELAPSED}s/${TIMEOUT}s)"
    sleep "${INTERVAL}"
    ELAPSED=$((ELAPSED + INTERVAL))
done

echo ""
echo "=== Cluster Created Successfully ==="
echo ""
echo "Cluster name: ${CLUSTER_NAME}"
echo "Kubectl context: $(kubectl config current-context)"
echo ""
echo "Nodes:"
kubectl get nodes
echo ""
echo "To verify the cluster, run: ${SCRIPT_DIR}/cluster-status.sh"
echo "To delete the cluster, run: ${SCRIPT_DIR}/cluster-delete.sh"
