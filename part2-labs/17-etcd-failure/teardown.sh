#!/usr/bin/env bash
set -e

# Lab 17: etcd Static Pod Failure - Teardown Script
# Restores the etcd manifest from backup

LAB_NAME="lab-17"
# Dynamically find control plane node (works with any kind cluster name)
CONTROL_PLANE_NODE=$(docker ps --filter "name=control-plane" --format '{{.Names}}' | head -1)
if [[ -z "${CONTROL_PLANE_NODE}" ]]; then
    echo "ERROR: Could not find control plane node container."
    exit 1
fi
ETCD_MANIFEST="/etc/kubernetes/manifests/etcd.yaml"

echo "=== Lab 17: etcd Static Pod Failure - Teardown ==="
echo ""

# Restore the etcd manifest from backup if it exists
echo "Restoring etcd manifest from backup..."
if docker exec "${CONTROL_PLANE_NODE}" test -f "${ETCD_MANIFEST}.backup" 2>/dev/null; then
    docker exec "${CONTROL_PLANE_NODE}" cp "${ETCD_MANIFEST}.backup" "${ETCD_MANIFEST}"
    docker exec "${CONTROL_PLANE_NODE}" rm "${ETCD_MANIFEST}.backup"
    echo "etcd manifest restored."
else
    echo "No backup found (manifest may already be fixed)."
fi

# Wait for etcd and API server to recover
echo "Waiting for etcd and API server to recover..."
echo "(This may take up to 60 seconds)"

# Wait for kubectl to work again
MAX_ATTEMPTS=30
ATTEMPT=0
while [ $ATTEMPT -lt $MAX_ATTEMPTS ]; do
    if kubectl get nodes > /dev/null 2>&1; then
        echo "API server is responsive!"
        break
    fi
    ATTEMPT=$((ATTEMPT + 1))
    sleep 2
done

if [ $ATTEMPT -eq $MAX_ATTEMPTS ]; then
    echo "WARNING: API server may still be recovering. Please wait a moment."
fi

echo ""
echo "=== Lab 17 Cleaned Up ==="
echo ""
