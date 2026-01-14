#!/usr/bin/env bash
set -e

# Lab 20: Worker Node Complete Failure - Teardown Script
# Restores the worker node and cleans up lab resources

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_NAME="lab-20"
# Dynamically find first worker node (works with any kind cluster name)
# Check both running and stopped containers
WORKER_NODE=$(docker ps -a --filter "name=worker" --format '{{.Names}}' | grep -v "worker2" | head -1)

echo "=== Lab 20: Worker Node Complete Failure - Teardown ==="
echo ""

# Start the worker node container if it's stopped
echo "Ensuring worker node container is running..."
if docker ps -a --format '{{.Names}}' | grep -q "^${WORKER_NODE}$"; then
    if ! docker ps --format '{{.Names}}' | grep -q "^${WORKER_NODE}$"; then
        echo "Starting worker node container..."
        docker start "${WORKER_NODE}"
        echo "Worker node container started."
    else
        echo "Worker node container is already running."
    fi
else
    echo "Worker node container not found (may have been deleted)."
fi

# Wait for node to become Ready
echo "Waiting for node to rejoin cluster and become Ready..."
MAX_WAIT=120
WAITED=0
while [ $WAITED -lt $MAX_WAIT ]; do
    STATUS=$(kubectl get node "${WORKER_NODE}" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || echo "Unknown")
    if [[ "${STATUS}" == "True" ]]; then
        echo "Node is Ready."
        break
    fi
    sleep 5
    WAITED=$((WAITED + 5))
    if [ $((WAITED % 15)) -eq 0 ]; then
        echo "  Still waiting... (${WAITED}s)"
    fi
done

if [ $WAITED -eq $MAX_WAIT ]; then
    echo "WARNING: Node did not become Ready within ${MAX_WAIT}s."
    echo "         You may need to wait longer or investigate manually."
fi

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found --timeout=60s || true

echo ""
echo "=== Lab 20 Cleaned Up ==="
echo ""
