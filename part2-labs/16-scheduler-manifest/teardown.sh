#!/usr/bin/env bash
set -e

# Lab 16: Scheduler Static Pod Manifest Error - Teardown Script
# Restores the scheduler manifest and cleans up lab resources

LAB_NAME="lab-16"
# Dynamically find control plane node (works with any kind cluster name)
CONTROL_PLANE_NODE=$(docker ps --filter "name=control-plane" --format '{{.Names}}' | head -1)
if [[ -z "${CONTROL_PLANE_NODE}" ]]; then
    echo "ERROR: Could not find control plane node container."
    exit 1
fi
SCHEDULER_MANIFEST="/etc/kubernetes/manifests/kube-scheduler.yaml"

echo "=== Lab 16: Scheduler Static Pod Manifest Error - Teardown ==="
echo ""

# Restore the scheduler manifest from backup if it exists
echo "Restoring scheduler manifest from backup..."
if docker exec "${CONTROL_PLANE_NODE}" test -f "${SCHEDULER_MANIFEST}.backup" 2>/dev/null; then
    docker exec "${CONTROL_PLANE_NODE}" cp "${SCHEDULER_MANIFEST}.backup" "${SCHEDULER_MANIFEST}"
    docker exec "${CONTROL_PLANE_NODE}" rm "${SCHEDULER_MANIFEST}.backup"
    echo "Scheduler manifest restored."
else
    echo "No backup found (manifest may already be fixed)."
fi

# Wait for scheduler to recover
echo "Waiting for scheduler to recover..."
sleep 10

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 16 Cleaned Up ==="
echo ""
