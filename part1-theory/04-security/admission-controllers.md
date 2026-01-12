# Admission Controllers

## Core Concepts

### What are Admission Controllers?

Admission controllers intercept requests to the Kubernetes API server after authentication and authorization, but before objects are persisted to etcd. They can:

1. **Validate** - Accept or reject requests (ValidatingAdmissionWebhook)
2. **Mutate** - Modify requests (MutatingAdmissionWebhook)

### Request Flow

```
Client Request
     ↓
Authentication (who are you?)
     ↓
Authorization (are you allowed? - RBAC)
     ↓
Mutating Admission Controllers (modify request)
     ↓
Schema Validation (is it valid YAML/JSON?)
     ↓
Validating Admission Controllers (accept/reject)
     ↓
Persist to etcd
```

### Types of Admission Controllers

**Built-in Controllers:**
- Compiled into the API server
- Enabled/disabled via API server flags

**Dynamic Controllers (Webhooks):**
- External services called by API server
- MutatingAdmissionWebhook
- ValidatingAdmissionWebhook

## Common Built-in Admission Controllers

### LimitRanger

Enforces default and limit constraints on pods in a namespace.

```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: limit-range
  namespace: dev
spec:
  limits:
  - default:                    # Default limits if not specified
      cpu: "500m"
      memory: "256Mi"
    defaultRequest:             # Default requests if not specified
      cpu: "100m"
      memory: "128Mi"
    max:                        # Maximum allowed
      cpu: "2"
      memory: "1Gi"
    min:                        # Minimum required
      cpu: "50m"
      memory: "64Mi"
    type: Container
```

**Function:** Automatically sets resource requests/limits on pods, enforces min/max.

### ResourceQuota

Limits total resource consumption per namespace.

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
  namespace: dev
spec:
  hard:
    requests.cpu: "4"
    requests.memory: 4Gi
    limits.cpu: "8"
    limits.memory: 8Gi
    pods: "10"
    services: "5"
    secrets: "10"
    configmaps: "10"
    persistentvolumeclaims: "5"
```

**Function:** Prevents namespace from consuming more than allocated resources.

### PodSecurity (Replaces PodSecurityPolicy)

Enforces Pod Security Standards at namespace level (Kubernetes 1.25+).

**Labels on namespace:**
```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: restricted-ns
  labels:
    pod-security.kubernetes.io/enforce: restricted
    pod-security.kubernetes.io/enforce-version: latest
    pod-security.kubernetes.io/audit: restricted
    pod-security.kubernetes.io/warn: restricted
```

**Modes:**
| Mode | Behavior |
|------|----------|
| `enforce` | Reject pods violating policy |
| `audit` | Log violations (allow pod) |
| `warn` | User warning (allow pod) |

**Levels:**
| Level | Description |
|-------|-------------|
| `privileged` | No restrictions |
| `baseline` | Minimal restrictions, prevents known escalations |
| `restricted` | Heavily restricted, security best practices |

### NamespaceLifecycle

- Prevents creating objects in terminating namespaces
- Prevents deleting system namespaces (default, kube-system, kube-public)
- Always enabled

### ServiceAccount

- Automatically adds `default` ServiceAccount to pods
- Mounts ServiceAccount tokens
- Always enabled

### DefaultStorageClass

- Automatically adds default StorageClass to PVCs without one
- Requires a default StorageClass to be defined

### DefaultTolerationSeconds

- Adds default tolerations for `node.kubernetes.io/not-ready` and `node.kubernetes.io/unreachable`
- Default: 300 seconds (5 minutes)

### MutatingAdmissionWebhook / ValidatingAdmissionWebhook

- Calls external webhooks for custom admission logic
- Used by tools like Istio, Gatekeeper, Kyverno

## Enabling/Disabling Admission Controllers

**API server flags:**
```bash
# Enable specific controllers
--enable-admission-plugins=NodeRestriction,PodSecurity

# Disable specific controllers
--disable-admission-plugins=DefaultStorageClass
```

**View enabled controllers:**
```bash
# On kubeadm cluster
kubectl exec -n kube-system kube-apiserver-<node> -- \
  kube-apiserver -h | grep enable-admission

# Check API server manifest
cat /etc/kubernetes/manifests/kube-apiserver.yaml | grep admission
```

**Default enabled controllers (varies by version):**
- NamespaceLifecycle
- LimitRanger
- ServiceAccount
- DefaultStorageClass
- ResourceQuota
- MutatingAdmissionWebhook
- ValidatingAdmissionWebhook
- And others...

## Essential Commands

```bash
# Check if admission controller is affecting requests
kubectl describe pod <pod-name>  # Look for events/annotations

# View LimitRange in namespace
kubectl get limitrange -n dev
kubectl describe limitrange -n dev

# View ResourceQuota and usage
kubectl get resourcequota -n dev
kubectl describe resourcequota -n dev

# Check Pod Security labels on namespace
kubectl get ns <namespace> --show-labels

# Label namespace for Pod Security
kubectl label ns dev pod-security.kubernetes.io/enforce=baseline

# View webhook configurations
kubectl get mutatingwebhookconfigurations
kubectl get validatingwebhookconfigurations

# Check API server admission plugins (requires node access)
ps aux | grep kube-apiserver | grep admission
```

## Interview Questions

**Q: What are admission controllers?**
> Admission controllers intercept requests to the API server after authentication and authorization. They can validate requests (accept/reject) or mutate them (modify). They run before objects are persisted to etcd.

**Q: What's the difference between mutating and validating admission controllers?**
> Mutating controllers modify requests (add defaults, inject sidecars). Validating controllers accept or reject requests without modification. Mutating runs first, then validating.

**Q: What replaced PodSecurityPolicy?**
> Pod Security Admission (PSA), using the Pod Security Standards. It's configured via namespace labels with enforce/audit/warn modes and privileged/baseline/restricted levels.

**Q: What does LimitRanger do?**
> LimitRanger enforces default resource requests/limits on pods if not specified, and enforces minimum/maximum constraints. It operates per-namespace via LimitRange objects.

**Q: What does ResourceQuota do?**
> ResourceQuota limits the total resource consumption in a namespace—total CPU, memory, number of pods, services, etc. It prevents any single namespace from consuming excessive cluster resources.

**Q: How do you check which admission controllers are enabled?**
> Check the API server configuration for `--enable-admission-plugins` and `--disable-admission-plugins` flags, either in the pod spec or process arguments.

**Q: What happens if an admission controller rejects a request?**
> The request fails with an error message. The object is not created. For pods, you'll see the rejection reason in `kubectl describe` events.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Confusing admission with authorization | RBAC (authorization) checks if you CAN do something; admission validates/mutates the actual request |
| Forgetting LimitRange affects defaults | Pods without resources get LimitRange defaults applied |
| Ignoring ResourceQuota when pods fail | Check quota usage: `kubectl describe resourcequota` |
| Wrong Pod Security level | Start with `warn`/`audit` before `enforce` to see violations |
| Expecting PodSecurityPolicy to work | PSP removed in 1.25; use Pod Security Admission |
| Not checking webhook failures | Failing webhooks can block all requests; check webhook configs |

## Common Patterns

### Namespace with Resource Controls
```yaml
# Namespace with Pod Security
apiVersion: v1
kind: Namespace
metadata:
  name: dev
  labels:
    pod-security.kubernetes.io/enforce: baseline
    pod-security.kubernetes.io/warn: restricted
---
# LimitRange for defaults
apiVersion: v1
kind: LimitRange
metadata:
  name: default-limits
  namespace: dev
spec:
  limits:
  - default:
      cpu: "200m"
      memory: "256Mi"
    defaultRequest:
      cpu: "100m"
      memory: "128Mi"
    type: Container
---
# ResourceQuota for totals
apiVersion: v1
kind: ResourceQuota
metadata:
  name: dev-quota
  namespace: dev
spec:
  hard:
    requests.cpu: "4"
    requests.memory: 4Gi
    limits.cpu: "8"
    limits.memory: 8Gi
    pods: "20"
```

### Restricted Namespace (Maximum Security)
```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: secure
  labels:
    pod-security.kubernetes.io/enforce: restricted
    pod-security.kubernetes.io/enforce-version: latest
```

**Restricted requirements:**
- Must run as non-root
- Must drop all capabilities
- Must not use hostNetwork/hostPID/hostIPC
- Must not use privileged containers
- Must use read-only root filesystem (recommended)

### Testing Pod Security Levels
```bash
# Check if pod would be allowed (dry-run)
kubectl label ns test pod-security.kubernetes.io/warn=restricted

# Create pod and see warnings
kubectl run test --image=nginx -n test

# Check what violations occurred
kubectl get events -n test
```

## Webhook Admission Controllers

### ValidatingWebhookConfiguration
```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingWebhookConfiguration
metadata:
  name: my-validator
webhooks:
- name: validate.example.com
  clientConfig:
    service:
      name: webhook-service
      namespace: default
      path: /validate
    caBundle: <base64-ca>
  rules:
  - operations: ["CREATE", "UPDATE"]
    apiGroups: [""]
    apiVersions: ["v1"]
    resources: ["pods"]
  admissionReviewVersions: ["v1"]
  sideEffects: None
  failurePolicy: Fail    # Fail or Ignore
```

### MutatingWebhookConfiguration
```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: MutatingWebhookConfiguration
metadata:
  name: my-mutator
webhooks:
- name: mutate.example.com
  clientConfig:
    service:
      name: webhook-service
      namespace: default
      path: /mutate
    caBundle: <base64-ca>
  rules:
  - operations: ["CREATE"]
    apiGroups: [""]
    apiVersions: ["v1"]
    resources: ["pods"]
  admissionReviewVersions: ["v1"]
  sideEffects: None
  failurePolicy: Ignore   # More forgiving for mutations
```

## Quick Reference

| Controller | Purpose |
|------------|---------|
| LimitRanger | Default/enforce resource limits per container |
| ResourceQuota | Limit total resources per namespace |
| PodSecurity | Enforce Pod Security Standards |
| NamespaceLifecycle | Prevent operations on terminating namespaces |
| ServiceAccount | Auto-mount SA tokens |
| DefaultStorageClass | Auto-assign default StorageClass to PVCs |
| MutatingAdmissionWebhook | Call external mutating webhooks |
| ValidatingAdmissionWebhook | Call external validating webhooks |

| Pod Security Level | Description |
|-------------------|-------------|
| privileged | Unrestricted |
| baseline | Prevent known privilege escalations |
| restricted | Hardened, best practices |
