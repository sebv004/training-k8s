#!/usr/bin/env bash
set -e

# Lab 16: Scheduler Static Pod Manifest Error - Setup Script
# Breaks the kube-scheduler by introducing a typo in its image name

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
LAB_NAME="lab-16"
# Dynamically find control plane node (works with any kind cluster name)
CONTROL_PLANE_NODE=$(docker ps --filter "name=control-plane" --format '{{.Names}}' | head -1)
if [[ -z "${CONTROL_PLANE_NODE}" ]]; then
    echo "ERROR: Could not find control plane node container."
    exit 1
fi
SCHEDULER_MANIFEST="/etc/kubernetes/manifests/kube-scheduler.yaml"

echo "=== Lab 16: Scheduler Static Pod Manifest Error - Setup ==="
echo ""

# Check that the cluster is running
if ! "${REPO_ROOT}/scripts/cluster-status.sh" > /dev/null 2>&1; then
    echo "ERROR: Cluster is not ready. Please run:"
    echo "  ${REPO_ROOT}/scripts/cluster-create.sh"
    exit 1
fi

echo "Cluster is ready."
echo ""

# Backup the original scheduler manifest
echo "Backing up original scheduler manifest..."
docker exec "${CONTROL_PLANE_NODE}" cp "${SCHEDULER_MANIFEST}" "${SCHEDULER_MANIFEST}.backup"

# Introduce a typo in the scheduler image name (kube-scheduler -> kube-schedulerrrr)
echo "Breaking the scheduler manifest..."
docker exec "${CONTROL_PLANE_NODE}" sed -i 's/kube-scheduler:/kube-schedulerrrr:/g' "${SCHEDULER_MANIFEST}"

# Wait for the scheduler to fail
echo "Waiting for scheduler to fail..."
sleep 10

# Create the namespace
echo "Creating namespace '${LAB_NAME}'..."
kubectl create namespace "${LAB_NAME}" --dry-run=client -o yaml | kubectl apply -f -

# Create a test deployment that will stay Pending
echo "Creating test deployment (will be stuck pending)..."
kubectl create deployment test-app --image=nginx:1.21 -n "${LAB_NAME}" --replicas=1

# Wait a moment
sleep 5

echo ""
echo "=== Lab 16 Ready ==="
echo ""
echo "Namespace: ${LAB_NAME}"
echo ""
echo "Scenario: New pods are stuck in Pending state forever."
echo "          Existing pods are running fine, but any new deployments"
echo "          just sit there waiting."
echo ""
echo "Your task: Investigate and fix the scheduling problem!"
echo ""
echo "Good luck!"
echo ""
