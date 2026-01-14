#!/usr/bin/env bash
set -e

# Lab 18: Worker Node NotReady (Kubelet Issue) - Teardown Script
# Restarts kubelet and cleans up lab resources

LAB_NAME="lab-18"
# Dynamically find first worker node (works with any kind cluster name)
WORKER_NODE=$(docker ps --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)

echo "=== Lab 18: Worker Node NotReady (Kubelet Issue) - Teardown ==="
echo ""

# Restart kubelet on worker node if it's stopped
echo "Ensuring kubelet is running on '${WORKER_NODE}'..."
if docker ps --format '{{.Names}}' | grep -q "^${WORKER_NODE}$"; then
    docker exec "${WORKER_NODE}" systemctl start kubelet 2>/dev/null || true
    echo "Kubelet started."
else
    echo "Worker node container not found (may have been removed)."
fi

# Wait for node to become Ready
echo "Waiting for node to become Ready..."
MAX_WAIT=60
WAITED=0
while [ $WAITED -lt $MAX_WAIT ]; do
    STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")
    if [[ "${STATUS}" == "True" ]]; then
        echo "Node is Ready."
        break
    fi
    sleep 5
    WAITED=$((WAITED + 5))
done

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 18 Cleaned Up ==="
echo ""
