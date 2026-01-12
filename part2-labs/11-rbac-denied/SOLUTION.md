# Lab 11: RBAC Permission Denied - Solution

## Diagnosis

### Step 1: Check the pod logs
```bash
kubectl logs -n lab-11 -l app=monitor
```

**Expected output** shows "forbidden" errors:
```
Error from server (Forbidden): pods is forbidden: User "system:serviceaccount:lab-11:monitor-sa" cannot list resource "pods" in API group "" in the namespace "lab-11"
```

### Step 2: Identify the ServiceAccount
The error message tells us the ServiceAccount: `system:serviceaccount:lab-11:monitor-sa`

Confirm the pod is using this ServiceAccount:
```bash
kubectl get pod -n lab-11 -l app=monitor -o jsonpath='{.items[0].spec.serviceAccountName}'
# Output: monitor-sa
```

### Step 3: Check ServiceAccount permissions
```bash
kubectl auth can-i list pods --as=system:serviceaccount:lab-11:monitor-sa -n lab-11
# Output: no
```

Check what permissions the ServiceAccount has:
```bash
kubectl auth can-i --list --as=system:serviceaccount:lab-11:monitor-sa -n lab-11
```

### Step 4: Check for RBAC resources
```bash
kubectl get roles,rolebindings -n lab-11
# Output: No resources found
```

## Root Cause

The ServiceAccount `monitor-sa` exists, but there is no Role or RoleBinding granting it permissions to list pods. In Kubernetes RBAC:

- **ServiceAccount** = identity (who)
- **Role** = permissions (what can be done)
- **RoleBinding** = links identity to permissions (who can do what)

Without a Role and RoleBinding, the ServiceAccount has no permissions beyond the default.

## Fix

### Create a Role with pod list permissions

```yaml
# role.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: lab-11
rules:
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["get", "list", "watch"]
```

Apply the Role:
```bash
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: lab-11
rules:
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["get", "list", "watch"]
EOF
```

### Create a RoleBinding to link the Role to the ServiceAccount

```yaml
# rolebinding.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: monitor-sa-pod-reader
  namespace: lab-11
subjects:
  - kind: ServiceAccount
    name: monitor-sa
    namespace: lab-11
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

Apply the RoleBinding:
```bash
kubectl apply -f - <<EOF
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: monitor-sa-pod-reader
  namespace: lab-11
subjects:
  - kind: ServiceAccount
    name: monitor-sa
    namespace: lab-11
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
EOF
```

### One-liner alternative
```bash
kubectl create role pod-reader -n lab-11 --verb=get,list,watch --resource=pods
kubectl create rolebinding monitor-sa-pod-reader -n lab-11 --role=pod-reader --serviceaccount=lab-11:monitor-sa
```

## Verify

### Check permissions are granted
```bash
kubectl auth can-i list pods --as=system:serviceaccount:lab-11:monitor-sa -n lab-11
# Output: yes
```

### Restart the deployment to pick up new permissions
```bash
kubectl rollout restart deployment/app-with-monitor -n lab-11
```

### Check pod logs
```bash
kubectl logs -n lab-11 -l app=monitor
```

Should now show pod listing output instead of "forbidden" errors.

## Key Takeaways

1. **RBAC is deny by default** - ServiceAccounts have no permissions unless explicitly granted
2. **Three components needed**: ServiceAccount + Role + RoleBinding
3. **kubectl auth can-i** is essential for RBAC debugging
4. **Namespace matters**: Roles and RoleBindings are namespaced; use ClusterRole/ClusterRoleBinding for cluster-wide permissions
5. **Check the error message** - it tells you exactly which user and which resource/verb is forbidden
