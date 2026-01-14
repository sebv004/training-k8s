#!/usr/bin/env bash
set -e

# Lab 19: kube-proxy Failure (Service Routing Broken) - Teardown Script
# Restores kube-proxy and cleans up lab resources

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_NAME="lab-19"
BACKUP_FILE="${SCRIPT_DIR}/kube-proxy-backup.yaml"

echo "=== Lab 19: kube-proxy Failure (Service Routing Broken) - Teardown ==="
echo ""

# Restore kube-proxy if backup exists and it's not running
echo "Checking kube-proxy status..."
KUBE_PROXY_PODS=$(kubectl get pods -n kube-system -l k8s-app=kube-proxy --no-headers 2>/dev/null | wc -l)

if [[ "${KUBE_PROXY_PODS}" -eq 0 ]]; then
    if [[ -f "${BACKUP_FILE}" ]]; then
        echo "Restoring kube-proxy DaemonSet from backup..."
        kubectl apply -f "${BACKUP_FILE}"
        echo "kube-proxy DaemonSet restored."

        # Wait for kube-proxy pods to be running
        echo "Waiting for kube-proxy pods to be ready..."
        sleep 10
        kubectl wait --for=condition=Ready pods -l k8s-app=kube-proxy -n kube-system --timeout=60s || true
    else
        echo "WARNING: No backup file found at ${BACKUP_FILE}"
        echo "         kube-proxy may need to be manually restored."
    fi
else
    echo "kube-proxy is already running (${KUBE_PROXY_PODS} pod(s))."
fi

# Clean up backup file
if [[ -f "${BACKUP_FILE}" ]]; then
    echo "Removing backup file..."
    rm -f "${BACKUP_FILE}"
fi

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 19 Cleaned Up ==="
echo ""
