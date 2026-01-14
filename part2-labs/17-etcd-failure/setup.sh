#!/usr/bin/env bash
set -e

# Lab 17: etcd Static Pod Failure - Setup Script
# Breaks etcd by changing its data directory to a nonexistent path

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-17"
# Dynamically find control plane node (works with any kind cluster name)
CONTROL_PLANE_NODE=$(docker ps --filter "name=control-plane" --format '{{.Names}}' | head -1)
if [[ -z "${CONTROL_PLANE_NODE}" ]]; then
    echo "ERROR: Could not find control plane node container."
    exit 1
fi
ETCD_MANIFEST="/etc/kubernetes/manifests/etcd.yaml"

echo "=== Lab 17: etcd Static Pod Failure - Setup ==="
echo ""

# Check that the cluster is running (before we break it)
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo ""

# Check if already broken (idempotency)
if docker exec "${CONTROL_PLANE_NODE}" grep -q "etcd-broken" "${ETCD_MANIFEST}" 2>/dev/null; then
    echo "Lab already set up (etcd manifest already broken)."
    echo ""
    echo "=== Lab 17 Ready ==="
    echo ""
    echo "Scenario: The cluster is completely unresponsive!"
    echo ""
    echo "Hint: You can still access the node with:"
    echo "      docker exec -it ${CONTROL_PLANE_NODE} bash"
    echo ""
    exit 0
fi

# Backup the original etcd manifest (only if backup doesn't exist or is also broken)
echo "Backing up original etcd manifest..."
if docker exec "${CONTROL_PLANE_NODE}" test -f "${ETCD_MANIFEST}.backup" 2>/dev/null; then
    # If backup exists but is broken, don't overwrite with current (also broken) manifest
    if docker exec "${CONTROL_PLANE_NODE}" grep -q "etcd-broken" "${ETCD_MANIFEST}.backup" 2>/dev/null; then
        echo "WARNING: Existing backup is corrupted. Using current manifest as backup."
        docker exec "${CONTROL_PLANE_NODE}" cp "${ETCD_MANIFEST}" "${ETCD_MANIFEST}.backup"
    fi
else
    docker exec "${CONTROL_PLANE_NODE}" cp "${ETCD_MANIFEST}" "${ETCD_MANIFEST}.backup"
fi

# Change the data directory to a nonexistent path (use exact match to avoid double-substitution)
echo "Breaking etcd manifest..."
docker exec "${CONTROL_PLANE_NODE}" sed -i 's|--data-dir=/var/lib/etcd$|--data-dir=/var/lib/etcd-broken|g' "${ETCD_MANIFEST}"

# Also need to update the volume mount path so container starts but can't find data
docker exec "${CONTROL_PLANE_NODE}" sed -i 's|path: /var/lib/etcd$|path: /var/lib/etcd-broken|g' "${ETCD_MANIFEST}"

# Wait for etcd to fail and API to become unresponsive
echo "Waiting for etcd to fail (this will break kubectl)..."
sleep 15

echo ""
echo "=== Lab 17 Ready ==="
echo ""
echo "Scenario: The cluster is completely unresponsive!"
echo ""
echo "WARNING: kubectl commands will now fail or hang."
echo "         This is expected - the lab teaches you to debug"
echo "         when the Kubernetes API is unavailable."
echo ""
echo "Your task: Find out why the cluster is down and fix it!"
echo ""
echo "Hint: You can still access the node with:"
echo "      docker exec -it ${CONTROL_PLANE_NODE} bash"
echo ""
echo "Good luck!"
echo ""
