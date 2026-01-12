#!/usr/bin/env bash
set -e

# Lab 11: RBAC Permission Denied - Verification Script
# Checks if the ServiceAccount can now list pods
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-11"

echo "=== Lab 11: RBAC Permission Denied - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if ServiceAccount can list pods
echo "Checking if monitor-sa can list pods..."
if ! kubectl auth can-i list pods --as=system:serviceaccount:${LAB_NAME}:monitor-sa -n "${LAB_NAME}" 2>/dev/null; then
    echo ""
    echo "FAIL: ServiceAccount 'monitor-sa' still cannot list pods."
    echo ""
    echo "Current RBAC state:"
    echo "  Roles:"
    kubectl get roles -n "${LAB_NAME}" 2>/dev/null || echo "    (none)"
    echo "  RoleBindings:"
    kubectl get rolebindings -n "${LAB_NAME}" 2>/dev/null || echo "    (none)"
    echo ""
    exit 1
fi

echo "ServiceAccount has permission to list pods."
echo ""

# Verify the pod can actually list pods by checking recent logs
echo "Checking pod logs for successful API calls..."
POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=monitor -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [ -z "$POD_NAME" ]; then
    echo "FAIL: No monitoring pod found."
    exit 1
fi

# Check if the pod logs show a successful list (look for NAME header or pod names)
RECENT_LOGS=$(kubectl logs -n "${LAB_NAME}" "${POD_NAME}" --tail=20 2>/dev/null || echo "")

if echo "$RECENT_LOGS" | grep -q "NAME"; then
    echo ""
    echo "SUCCESS! The RBAC permissions have been fixed."
    echo "The monitoring app can now list pods in the namespace."
    echo ""
    echo "Recent successful output from pod:"
    echo "$RECENT_LOGS" | tail -10
    echo ""
    exit 0
fi

# If still showing forbidden, fail
if echo "$RECENT_LOGS" | grep -q "forbidden"; then
    echo ""
    echo "FAIL: Pod logs still show 'forbidden' errors."
    echo "      The pod may need to be restarted to pick up new permissions."
    echo ""
    echo "Try restarting the deployment:"
    echo "  kubectl rollout restart deployment/app-with-monitor -n ${LAB_NAME}"
    echo ""
    exit 1
fi

echo ""
echo "WARNING: Could not determine success from logs. Permission appears granted."
echo "The ServiceAccount can list pods - try restarting the deployment if needed."
echo ""
exit 0
