# RBAC (Role-Based Access Control)

## Core Concepts

### Authorization Model

RBAC uses four objects to control access:

| Object | Scope | Purpose |
|--------|-------|---------|
| **Role** | Namespace | Defines permissions within a namespace |
| **ClusterRole** | Cluster | Defines permissions cluster-wide OR reusable template |
| **RoleBinding** | Namespace | Grants Role/ClusterRole to subjects in a namespace |
| **ClusterRoleBinding** | Cluster | Grants ClusterRole to subjects cluster-wide |

### Key Principle

**RBAC is additive** - there are no "deny" rules. Permissions are granted, never revoked. If no rule grants access, access is denied by default.

### Role vs ClusterRole

```yaml
# Role - namespace-scoped permissions
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: dev
  name: pod-reader
rules:
- apiGroups: [""]          # "" = core API group
  resources: ["pods"]
  verbs: ["get", "list", "watch"]
```

```yaml
# ClusterRole - cluster-wide permissions
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: secret-reader      # No namespace field
rules:
- apiGroups: [""]
  resources: ["secrets"]
  verbs: ["get", "list", "watch"]
```

**ClusterRole Use Cases:**
- Cluster-scoped resources (nodes, PVs, namespaces)
- Non-resource endpoints (/healthz, /metrics)
- Reusable role template across namespaces (bound via RoleBinding)

### RoleBinding vs ClusterRoleBinding

```yaml
# RoleBinding - grants access in a specific namespace
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: read-pods
  namespace: dev
subjects:
- kind: User
  name: jane
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

```yaml
# ClusterRoleBinding - grants access cluster-wide
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: cluster-admin-binding
subjects:
- kind: User
  name: admin
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: cluster-admin
  apiGroup: rbac.authorization.k8s.io
```

### Verbs

| Verb | Description | HTTP Method |
|------|-------------|-------------|
| `get` | Read single resource | GET |
| `list` | List resources | GET |
| `watch` | Watch for changes | GET (streaming) |
| `create` | Create resource | POST |
| `update` | Replace resource | PUT |
| `patch` | Partial update | PATCH |
| `delete` | Delete single resource | DELETE |
| `deletecollection` | Delete multiple resources | DELETE |

**Common verb groups:**
- Read-only: `get`, `list`, `watch`
- Full CRUD: `get`, `list`, `watch`, `create`, `update`, `patch`, `delete`
- All: `*` (wildcard)

### API Groups

| API Group | Resources | apiGroups Value |
|-----------|-----------|-----------------|
| Core | pods, services, secrets, configmaps, nodes | `""` |
| apps | deployments, daemonsets, replicasets, statefulsets | `"apps"` |
| batch | jobs, cronjobs | `"batch"` |
| networking.k8s.io | networkpolicies, ingresses | `"networking.k8s.io"` |
| rbac.authorization.k8s.io | roles, rolebindings | `"rbac.authorization.k8s.io"` |

### Resource Names and Subresources

```yaml
rules:
# Specific resource names
- apiGroups: [""]
  resources: ["pods"]
  resourceNames: ["my-pod"]    # Only this specific pod
  verbs: ["get", "update"]

# Subresources (pods/log, pods/exec)
- apiGroups: [""]
  resources: ["pods/log"]      # Pod logs only
  verbs: ["get"]

- apiGroups: [""]
  resources: ["pods/exec"]     # kubectl exec
  verbs: ["create"]
```

### Aggregated ClusterRoles

ClusterRoles can aggregate other ClusterRoles using labels:

```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: monitoring
  labels:
    rbac.example.com/aggregate-to-admin: "true"
aggregationRule:
  clusterRoleSelectors:
  - matchLabels:
      rbac.example.com/aggregate-to-monitoring: "true"
rules: []  # Rules are auto-populated from aggregated roles
```

**Built-in aggregation labels:**
- `rbac.authorization.k8s.io/aggregate-to-admin`
- `rbac.authorization.k8s.io/aggregate-to-edit`
- `rbac.authorization.k8s.io/aggregate-to-view`

## Essential Commands

```bash
# Create Role
kubectl create role pod-reader \
  --verb=get,list,watch \
  --resource=pods \
  -n dev

# Create ClusterRole
kubectl create clusterrole node-reader \
  --verb=get,list,watch \
  --resource=nodes

# Create RoleBinding (Role to User)
kubectl create rolebinding pod-reader-binding \
  --role=pod-reader \
  --user=jane \
  -n dev

# Create RoleBinding (ClusterRole to ServiceAccount)
kubectl create rolebinding secret-reader \
  --clusterrole=secret-reader \
  --serviceaccount=dev:my-sa \
  -n dev

# Create ClusterRoleBinding
kubectl create clusterrolebinding admin-binding \
  --clusterrole=cluster-admin \
  --user=admin

# Check permissions
kubectl auth can-i get pods                    # Current user
kubectl auth can-i get pods --as jane          # Impersonate user
kubectl auth can-i get pods --as system:serviceaccount:dev:my-sa  # As SA
kubectl auth can-i --list                      # List all permissions
kubectl auth can-i --list --as jane -n dev     # List user's permissions

# View RBAC objects
kubectl get roles,rolebindings -n dev
kubectl get clusterroles,clusterrolebindings
kubectl describe role pod-reader -n dev
```

## Common Permission Patterns

### Read-only access to pods in namespace
```bash
kubectl create role pod-reader --verb=get,list,watch --resource=pods -n dev
kubectl create rolebinding pod-reader-binding --role=pod-reader --user=jane -n dev
```

### Deployment manager (create/update deployments)
```bash
kubectl create role deployment-manager \
  --verb=get,list,watch,create,update,patch,delete \
  --resource=deployments.apps \
  -n dev
```

### Allow exec into pods
```bash
kubectl create role pod-exec \
  --verb=create \
  --resource=pods/exec \
  -n dev
```

### View logs
```bash
kubectl create role log-reader \
  --verb=get \
  --resource=pods/log \
  -n dev
```

### Namespace admin
```bash
kubectl create rolebinding admin \
  --clusterrole=admin \
  --user=jane \
  -n dev
```

## Interview Questions

**Q: What's the difference between Role and ClusterRole?**
> Role is namespace-scoped and can only grant access within a namespace. ClusterRole is cluster-scoped and can grant access to cluster-scoped resources (nodes, PVs), non-resource endpoints, or be used as a template bound in multiple namespaces.

**Q: Can a RoleBinding reference a ClusterRole?**
> Yes. This grants the ClusterRole's permissions but only within the RoleBinding's namespace. This is useful for reusing a ClusterRole as a template across namespaces.

**Q: What happens when no RBAC rule grants a permission?**
> Access is denied. RBAC is deny-by-default and additive-only—there are no deny rules.

**Q: How do you check if a user can perform an action?**
> Use `kubectl auth can-i <verb> <resource> --as <user>`. For example: `kubectl auth can-i create pods --as jane -n dev`

**Q: What's the apiGroup for core resources like pods and secrets?**
> Empty string `""`. Core API group resources don't have a group prefix.

**Q: How do you grant access to pod logs?**
> Create a rule with `resources: ["pods/log"]` and `verbs: ["get"]`. Subresources use the format `resource/subresource`.

**Q: What are aggregated ClusterRoles?**
> ClusterRoles that automatically combine rules from other ClusterRoles based on label selectors. The built-in admin/edit/view roles use aggregation to automatically include custom resource permissions.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Forgetting namespace on RoleBinding | Always specify `-n namespace` for namespace-scoped objects |
| Using Role for cluster resources | Nodes, PVs, namespaces require ClusterRole + ClusterRoleBinding |
| Wrong apiGroups | Core resources use `""`, deployments use `"apps"` |
| Forgetting subresources | `pods/log`, `pods/exec`, `pods/portforward` are separate |
| Mixing singular/plural | Always use plural: `pods` not `pod` |
| ClusterRoleBinding with Role | ClusterRoleBinding can only reference ClusterRole |
| Expecting deny rules | RBAC has no deny—only grant permissions |

## Built-in ClusterRoles

| ClusterRole | Description |
|-------------|-------------|
| `cluster-admin` | Full cluster access (superuser) |
| `admin` | Full namespace access (no quotas/limits) |
| `edit` | Read/write most namespace resources |
| `view` | Read-only access to namespace resources |

## YAML Reference

### Complete Role Example
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: dev
  name: developer
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log", "pods/exec"]
  verbs: ["get", "list", "watch", "create", "delete"]
- apiGroups: [""]
  resources: ["configmaps", "secrets"]
  verbs: ["get", "list"]
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "watch", "create", "update", "patch"]
```

### Subject Types
```yaml
subjects:
# User
- kind: User
  name: jane
  apiGroup: rbac.authorization.k8s.io

# Group
- kind: Group
  name: developers
  apiGroup: rbac.authorization.k8s.io

# ServiceAccount
- kind: ServiceAccount
  name: my-sa
  namespace: dev
```
