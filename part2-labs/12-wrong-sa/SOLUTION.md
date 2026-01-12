# Lab 12: Wrong ServiceAccount - Solution

## Diagnosis

### Step 1: Check the pod logs
```bash
kubectl logs -n lab-12 -l app=api-client
```

**Expected output** shows "forbidden" errors:
```
Error from server (Forbidden): pods is forbidden: User "system:serviceaccount:lab-12:default" cannot list resource "pods" in API group "" in the namespace "lab-12"
```

**Key observation**: The error shows `system:serviceaccount:lab-12:default` - the pod is using the `default` ServiceAccount!

### Step 2: Verify RBAC configuration
```bash
kubectl get sa,roles,rolebindings -n lab-12
```

Output shows all RBAC resources exist:
```
NAME                     SECRETS   AGE
serviceaccount/api-sa    0         1m
serviceaccount/default   0         1m

NAME                                   CREATED AT
role.rbac.authorization.k8s.io/api-role   2024-...

NAME                                              ROLE            AGE
rolebinding.rbac.authorization.k8s.io/api-binding   Role/api-role   1m
```

### Step 3: Check what the api-sa ServiceAccount can do
```bash
kubectl auth can-i list pods --as=system:serviceaccount:lab-12:api-sa -n lab-12
# Output: yes
```

The `api-sa` ServiceAccount CAN list pods - so RBAC is correct!

### Step 4: Check which ServiceAccount the pod is using
```bash
kubectl get pod -n lab-12 -l app=api-client -o jsonpath='{.items[0].spec.serviceAccountName}'
# Output: default
```

**The pod is using `default` ServiceAccount, not `api-sa`!**

### Step 5: Check the deployment spec
```bash
kubectl get deployment api-client -n lab-12 -o yaml | grep -A5 "spec:"
```

Notice the deployment is missing `serviceAccountName: api-sa` in the pod spec.

## Root Cause

The RBAC configuration (ServiceAccount, Role, RoleBinding) is correct. However, the Deployment doesn't specify which ServiceAccount to use, so pods default to using the `default` ServiceAccount in the namespace.

The `default` ServiceAccount has no special permissions, so the pod gets "forbidden" errors despite the `api-sa` ServiceAccount having the correct permissions.

## Fix

### Option 1: Patch the deployment
```bash
kubectl patch deployment api-client -n lab-12 --type='json' -p='[
  {"op": "add", "path": "/spec/template/spec/serviceAccountName", "value": "api-sa"}
]'
```

### Option 2: Edit the deployment
```bash
kubectl edit deployment api-client -n lab-12
```

Add `serviceAccountName: api-sa` under `spec.template.spec`:
```yaml
spec:
  template:
    spec:
      serviceAccountName: api-sa  # Add this line
      containers:
        - name: api-client
          ...
```

### Option 3: Replace the deployment
```bash
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api-client
  namespace: lab-12
spec:
  replicas: 1
  selector:
    matchLabels:
      app: api-client
  template:
    metadata:
      labels:
        app: api-client
    spec:
      serviceAccountName: api-sa  # This was missing!
      containers:
        - name: api-client
          image: bitnami/kubectl:latest
          command:
            - /bin/sh
            - -c
            - |
              while true; do
                echo "\$(date): Attempting to list pods..."
                kubectl get pods -n lab-12 2>&1
                sleep 30
              done
EOF
```

## Verify

### Check the new pod uses the correct ServiceAccount
```bash
kubectl get pod -n lab-12 -l app=api-client -o jsonpath='{.items[0].spec.serviceAccountName}'
# Output: api-sa
```

### Check pod logs
```bash
kubectl logs -n lab-12 -l app=api-client
```

Should now show successful pod listing.

## Key Takeaways

1. **RBAC might be correct, but not applied** - Always verify what ServiceAccount the pod is actually using
2. **Check the error message** - It reveals which ServiceAccount is being used (`system:serviceaccount:namespace:name`)
3. **Default ServiceAccount** - If `serviceAccountName` is not specified, pods use the `default` SA which has minimal permissions
4. **kubectl get pod -o jsonpath** is your friend for checking pod ServiceAccount assignment
5. **Complete troubleshooting flow**:
   - Check logs for the exact error (including SA name)
   - Verify RBAC resources exist
   - Check what the intended SA can do
   - Check what SA the pod is actually using
   - Fix the mismatch

## Common Variations of This Bug

1. **Missing serviceAccountName** - As in this lab
2. **Typo in serviceAccountName** - e.g., `api-svc` instead of `api-sa`
3. **Wrong namespace** - ServiceAccount exists but in different namespace
4. **Old pod** - Deployment updated but old pods still running with wrong SA
