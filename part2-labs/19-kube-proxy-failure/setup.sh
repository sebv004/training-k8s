#!/usr/bin/env bash
set -e

# Lab 19: kube-proxy Failure (Service Routing Broken) - Setup Script
# Breaks service routing by deleting the kube-proxy DaemonSet

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-19"
BACKUP_FILE="${SCRIPT_DIR}/kube-proxy-backup.yaml"

echo "=== Lab 19: kube-proxy Failure (Service Routing Broken) - Setup ==="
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

# Deploy test application and service
echo "Deploying test application..."
kubectl apply -f "${SCRIPT_DIR}/manifests/test-app.yaml"

# Wait for deployment to be ready
echo "Waiting for backend deployment to be ready..."
kubectl rollout status deployment/backend-app -n "${LAB_NAME}" --timeout=120s

# Wait for debug pod to be ready
echo "Waiting for debug pod to be ready..."
kubectl wait --for=condition=Ready pod/debug-pod -n "${LAB_NAME}" --timeout=120s

# Verify service works initially
echo "Verifying service works initially..."
SERVICE_IP=$(kubectl get svc backend-svc -n "${LAB_NAME}" -o jsonpath='{.spec.clusterIP}')
echo "Service ClusterIP: ${SERVICE_IP}"

# Test connectivity (should work before we break it)
if kubectl exec debug-pod -n "${LAB_NAME}" -- curl -s --connect-timeout 5 "http://${SERVICE_IP}" > /dev/null 2>&1; then
    echo "Initial service connectivity: OK"
else
    echo "WARNING: Initial service test failed. Continuing anyway..."
fi

# Backup kube-proxy DaemonSet before deleting
echo ""
echo "Backing up kube-proxy DaemonSet..."
kubectl get daemonset kube-proxy -n kube-system -o yaml > "${BACKUP_FILE}"
echo "Backup saved to: ${BACKUP_FILE}"

# Delete kube-proxy DaemonSet
echo ""
echo "Deleting kube-proxy DaemonSet..."
kubectl delete daemonset kube-proxy -n kube-system --wait=true

# Wait for pods to terminate
echo "Waiting for kube-proxy pods to terminate..."
sleep 10

# Note: Existing iptables rules will remain, but new services won't work
# and eventually the rules become stale

echo ""
echo "=== Lab 19 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: Services are unreachable by ClusterIP!"
echo "          Pod-to-pod communication works, but services don't."
echo ""
echo "Test service access with:"
echo "  kubectl exec debug-pod -n ${LAB_NAME} -- curl --connect-timeout 5 http://${SERVICE_IP}"
echo ""
echo "Your task: Figure out why service routing is broken and fix it!"
echo ""
echo "Good luck!"
echo ""
