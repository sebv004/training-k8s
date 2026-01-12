# Service Accounts

## Core Concepts

### What is a ServiceAccount?

ServiceAccounts provide identity for processes running in pods. Unlike Users (for humans, managed externally), ServiceAccounts are:
- Kubernetes objects (namespaced)
- Managed by Kubernetes
- Used by pods to authenticate to the API server

### Default ServiceAccount

Every namespace has a `default` ServiceAccount automatically created:

```bash
kubectl get sa -n default
# NAME      SECRETS   AGE
# default   0         30d
```

**Behavior:**
- Pods without `serviceAccountName` use the `default` SA
- The default SA typically has minimal permissions
- A token is auto-mounted at `/var/run/secrets/kubernetes.io/serviceaccount/`

### ServiceAccount Tokens

**Kubernetes 1.24+:** Tokens are no longer auto-created as Secrets. Instead:
- **Projected tokens** are mounted into pods (time-limited, audience-bound)
- Tokens can be requested via `kubectl create token`

**Mounted token location:**
```
/var/run/secrets/kubernetes.io/serviceaccount/
├── token       # JWT token
├── ca.crt      # Cluster CA certificate
└── namespace   # Pod's namespace
```

### Creating ServiceAccounts

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-app-sa
  namespace: dev
```

### Using ServiceAccount in Pod

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: my-pod
  namespace: dev
spec:
  serviceAccountName: my-app-sa    # Use custom SA
  containers:
  - name: app
    image: nginx
```

### Disabling Token Auto-Mounting

**At ServiceAccount level:**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: no-token-sa
automountServiceAccountToken: false
```

**At Pod level (overrides SA setting):**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: my-pod
spec:
  serviceAccountName: my-app-sa
  automountServiceAccountToken: false   # Don't mount token
  containers:
  - name: app
    image: nginx
```

**When to disable:**
- Pod doesn't need API access
- Reduced attack surface
- Following least-privilege principle

### RBAC for ServiceAccounts

ServiceAccounts are subjects in RBAC. Grant permissions via RoleBinding/ClusterRoleBinding:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: my-app-binding
  namespace: dev
subjects:
- kind: ServiceAccount
  name: my-app-sa
  namespace: dev
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

**ServiceAccount naming in RBAC:**
- Full form: `system:serviceaccount:<namespace>:<name>`
- Example: `system:serviceaccount:dev:my-app-sa`

### Token Request API (1.22+)

Request time-limited tokens programmatically:

```bash
# Create token (default 1 hour)
kubectl create token my-app-sa -n dev

# Create token with custom duration
kubectl create token my-app-sa -n dev --duration=24h

# Create token with specific audience
kubectl create token my-app-sa -n dev --audience=my-service
```

### Legacy Token Secrets (Pre-1.24)

For backward compatibility, you can still create long-lived tokens:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: my-sa-token
  namespace: dev
  annotations:
    kubernetes.io/service-account.name: my-app-sa
type: kubernetes.io/service-account-token
```

**Note:** This is discouraged in favor of projected tokens or TokenRequest API.

## Essential Commands

```bash
# Create ServiceAccount
kubectl create serviceaccount my-sa -n dev
kubectl create sa my-sa -n dev  # Short form

# List ServiceAccounts
kubectl get serviceaccounts -n dev
kubectl get sa -A  # All namespaces

# Describe ServiceAccount
kubectl describe sa my-sa -n dev

# Create token for ServiceAccount
kubectl create token my-sa -n dev
kubectl create token my-sa -n dev --duration=48h

# Check SA permissions
kubectl auth can-i get pods --as system:serviceaccount:dev:my-sa

# Create RoleBinding for ServiceAccount
kubectl create rolebinding my-sa-binding \
  --role=pod-reader \
  --serviceaccount=dev:my-sa \
  -n dev

# Create ClusterRoleBinding for ServiceAccount
kubectl create clusterrolebinding my-sa-admin \
  --clusterrole=cluster-admin \
  --serviceaccount=dev:my-sa

# View token mounted in pod
kubectl exec my-pod -- cat /var/run/secrets/kubernetes.io/serviceaccount/token
```

## Interview Questions

**Q: What is the default ServiceAccount?**
> Every namespace has a `default` ServiceAccount automatically created. Pods that don't specify `serviceAccountName` use this default SA. It typically has minimal RBAC permissions.

**Q: How is a ServiceAccount different from a User?**
> ServiceAccounts are Kubernetes objects (namespaced, API-managed) for pod processes. Users are for humans, managed externally (certificates, OIDC), and are not Kubernetes objects.

**Q: Where are ServiceAccount tokens mounted in a pod?**
> At `/var/run/secrets/kubernetes.io/serviceaccount/` containing `token`, `ca.crt`, and `namespace` files.

**Q: How do you prevent a pod from accessing the API server?**
> Set `automountServiceAccountToken: false` in the pod spec or ServiceAccount. This prevents the token from being mounted.

**Q: How do you grant a ServiceAccount permissions?**
> Create a Role/ClusterRole with the required permissions, then bind it to the ServiceAccount using RoleBinding/ClusterRoleBinding with subject kind `ServiceAccount`.

**Q: What changed with ServiceAccount tokens in Kubernetes 1.24?**
> Tokens are no longer auto-created as Secrets. Instead, projected tokens (time-limited, audience-bound) are used. Use `kubectl create token` for on-demand tokens.

**Q: How do you specify a ServiceAccount in a pod?**
> Use `spec.serviceAccountName: <sa-name>`. The pod must be in the same namespace as the ServiceAccount.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Expecting default SA to have permissions | Default SA has minimal permissions; create custom SA with RBAC |
| Using SA from different namespace | ServiceAccount must be in same namespace as pod |
| Forgetting `automountServiceAccountToken` | Explicitly disable if pod doesn't need API access |
| Creating long-lived secrets for tokens | Use projected tokens or TokenRequest API instead |
| Not scoping SA per workload | Create dedicated SA per application for least privilege |
| Wrong RBAC subject format | Use `--serviceaccount=<namespace>:<name>` in kubectl |

## Common Patterns

### Minimal API Access Pod
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: no-api-pod
spec:
  automountServiceAccountToken: false
  containers:
  - name: app
    image: nginx
```

### Application with Custom Permissions
```yaml
# ServiceAccount
apiVersion: v1
kind: ServiceAccount
metadata:
  name: app-sa
  namespace: dev
---
# Role
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: app-role
  namespace: dev
rules:
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list", "watch"]
---
# RoleBinding
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: app-binding
  namespace: dev
subjects:
- kind: ServiceAccount
  name: app-sa
  namespace: dev
roleRef:
  kind: Role
  name: app-role
  apiGroup: rbac.authorization.k8s.io
---
# Pod using the ServiceAccount
apiVersion: v1
kind: Pod
metadata:
  name: app-pod
  namespace: dev
spec:
  serviceAccountName: app-sa
  containers:
  - name: app
    image: my-app:latest
```

### Cross-Namespace Access
```yaml
# ClusterRoleBinding allows SA in dev to access cluster-wide
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: dev-sa-cluster-view
subjects:
- kind: ServiceAccount
  name: app-sa
  namespace: dev
roleRef:
  kind: ClusterRole
  name: view
  apiGroup: rbac.authorization.k8s.io
```

## Quick Reference

| Task | Command |
|------|---------|
| Create SA | `kubectl create sa my-sa -n dev` |
| Get token | `kubectl create token my-sa -n dev` |
| Check permissions | `kubectl auth can-i get pods --as system:serviceaccount:dev:my-sa` |
| Bind role to SA | `kubectl create rolebinding rb --role=myrole --serviceaccount=dev:my-sa -n dev` |
| List all SA | `kubectl get sa -A` |
