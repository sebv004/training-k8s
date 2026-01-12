# Resource Management

Managing CPU, memory, and other resources for pods and namespaces.

## Requests and Limits

### Definitions

| Setting | Purpose | Scheduling | Runtime |
|---------|---------|------------|---------|
| **Request** | Guaranteed minimum | Used for scheduling | Guaranteed available |
| **Limit** | Maximum allowed | Not used | Enforced (throttle/kill) |

### Resource Specification

```yaml
spec:
  containers:
  - name: app
    resources:
      requests:
        memory: "256Mi"
        cpu: "250m"
      limits:
        memory: "512Mi"
        cpu: "500m"
```

### CPU vs Memory Behavior

| Resource | Over limit behavior |
|----------|-------------------|
| **CPU** | Throttled (slowed down) |
| **Memory** | OOMKilled (container terminated) |

### CPU Units

| Value | Meaning |
|-------|---------|
| `1` | 1 vCPU/core |
| `1000m` | 1 vCPU/core (millicores) |
| `500m` | Half a core |
| `100m` | 0.1 core |

### Memory Units

| Value | Meaning |
|-------|---------|
| `128Mi` | 128 mebibytes (2^20) |
| `1Gi` | 1 gibibyte (2^30) |
| `128M` | 128 megabytes (10^6) |
| `1G` | 1 gigabyte (10^9) |

**Use Mi/Gi** (binary) for consistency with Kubernetes internals.

## QoS Classes

Kubernetes assigns QoS class based on resource settings.

### Guaranteed

```yaml
# All containers have requests = limits for CPU and memory
resources:
  requests:
    memory: "256Mi"
    cpu: "500m"
  limits:
    memory: "256Mi"
    cpu: "500m"
```

- Highest priority
- Last to be evicted
- Best for critical workloads

### Burstable

```yaml
# At least one container has request < limit
resources:
  requests:
    memory: "256Mi"
    cpu: "250m"
  limits:
    memory: "512Mi"
    cpu: "500m"
```

- Middle priority
- Evicted after BestEffort
- Common for most workloads

### BestEffort

```yaml
# No requests or limits specified
resources: {}
```

- Lowest priority
- First to be evicted under pressure
- Avoid in production

### QoS Summary

| Class | Requests | Limits | Eviction Priority |
|-------|----------|--------|-------------------|
| Guaranteed | Set | = Requests | Lowest (last) |
| Burstable | Set | > Requests | Middle |
| BestEffort | None | None | Highest (first) |

### Checking QoS Class

```bash
kubectl get pod <pod-name> -o jsonpath='{.status.qosClass}'
```

## LimitRanges

Default and constrain resources at namespace level.

### LimitRange Spec

```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: resource-limits
  namespace: dev
spec:
  limits:
  # Container defaults
  - type: Container
    default:
      cpu: "500m"
      memory: "256Mi"
    defaultRequest:
      cpu: "100m"
      memory: "128Mi"
    min:
      cpu: "50m"
      memory: "64Mi"
    max:
      cpu: "2"
      memory: "2Gi"

  # Pod limits
  - type: Pod
    max:
      cpu: "4"
      memory: "4Gi"

  # PVC limits
  - type: PersistentVolumeClaim
    min:
      storage: "1Gi"
    max:
      storage: "10Gi"
```

### LimitRange Effects

| Field | Effect |
|-------|--------|
| `default` | Applied to containers without limits |
| `defaultRequest` | Applied to containers without requests |
| `min` | Minimum allowed (pod rejected if below) |
| `max` | Maximum allowed (pod rejected if above) |
| `maxLimitRequestRatio` | Max allowed ratio of limit/request |

### Viewing LimitRanges

```bash
kubectl get limitranges -n dev
kubectl describe limitrange resource-limits -n dev
```

## ResourceQuotas

Limit total resource consumption per namespace.

### ResourceQuota Spec

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
  namespace: dev
spec:
  hard:
    # Compute resources
    requests.cpu: "10"
    requests.memory: "20Gi"
    limits.cpu: "20"
    limits.memory: "40Gi"

    # Object counts
    pods: "50"
    services: "10"
    secrets: "20"
    configmaps: "20"
    persistentvolumeclaims: "10"

    # Storage
    requests.storage: "100Gi"
```

### Scoped Quotas

```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: critical-pods
  namespace: prod
spec:
  hard:
    pods: "10"
  scopeSelector:
    matchExpressions:
    - operator: In
      scopeName: PriorityClass
      values:
      - high-priority
```

### Common Quota Types

| Resource | Description |
|----------|-------------|
| `pods` | Total pod count |
| `services` | Total services |
| `services.loadbalancers` | LoadBalancer services |
| `services.nodeports` | NodePort services |
| `secrets` | Total secrets |
| `configmaps` | Total configmaps |
| `persistentvolumeclaims` | Total PVCs |
| `requests.storage` | Total storage requested |
| `requests.cpu` | Total CPU requests |
| `requests.memory` | Total memory requests |
| `limits.cpu` | Total CPU limits |
| `limits.memory` | Total memory limits |

### Quota + LimitRange

When ResourceQuota is set for compute resources, pods MUST specify requests/limits (or have LimitRange defaults).

```bash
# Check quota usage
kubectl get resourcequota -n dev
kubectl describe resourcequota compute-quota -n dev
```

## Pod Overhead

Account for runtime overhead (sandbox, etc.).

```yaml
# Set by RuntimeClass, not manually
spec:
  overhead:
    memory: "120Mi"
```

Adds to pod's resource calculations for scheduling.

## Ephemeral Storage

```yaml
resources:
  requests:
    ephemeral-storage: "1Gi"
  limits:
    ephemeral-storage: "2Gi"
```

Limits local storage usage (logs, emptyDir, container writes).

## Interview Questions

**Q: What's the difference between requests and limits?**
> Requests are guaranteed minimums used for scheduling. Limits are maximums enforced at runtime. CPU is throttled at limit; memory exceeding limit causes OOMKill.

**Q: How are QoS classes determined?**
> Guaranteed: all containers have requests = limits. Burstable: at least one request/limit set. BestEffort: no requests or limits.

**Q: Which pods get evicted first under memory pressure?**
> BestEffort first, then Burstable (by how much they exceed request), then Guaranteed last.

**Q: What happens if no LimitRange exists and I create a pod without limits?**
> Pod is created with no limits. If ResourceQuota exists, pod is rejected (quota requires all pods have requests/limits).

**Q: How do you set default resources for a namespace?**
> Create a LimitRange with `default` (for limits) and `defaultRequest` (for requests).

**Q: Can a container use more CPU than its limit?**
> No, it's throttled. But it CAN use more memory temporarily before being OOMKilled.

**Q: What happens when namespace quota is exhausted?**
> New pods/resources are rejected with "exceeded quota" error.

## Essential Commands

```bash
# View node resources
kubectl describe node <node-name> | grep -A 5 "Allocated resources"
kubectl top nodes
kubectl top pods

# LimitRanges
kubectl get limitranges --all-namespaces
kubectl describe limitrange <name> -n <namespace>

# ResourceQuotas
kubectl get resourcequotas --all-namespaces
kubectl describe resourcequota <name> -n <namespace>

# Check pod resources
kubectl get pod <pod-name> -o jsonpath='{.spec.containers[*].resources}'
kubectl get pod <pod-name> -o jsonpath='{.status.qosClass}'

# Create quota imperatively
kubectl create quota my-quota --hard=pods=10,services=5 -n dev
```

## Common Pitfalls

1. **Requests without limits**: Burstable QoS, may cause noisy neighbor issues
2. **Limits without requests**: Requests default to limits, may over-provision
3. **Memory limit = request for JVM apps**: JVMs need headroom, consider slightly higher limit
4. **CPU limits on latency-sensitive apps**: Throttling causes latency spikes
5. **BestEffort in production**: First evicted under pressure
6. **ResourceQuota without LimitRange**: Pods rejected without explicit requests/limits
7. **Mi vs M confusion**: 128Mi (mebibytes) != 128M (megabytes)
8. **Ignoring ephemeral storage**: Container writes can fill node disk
9. **Setting CPU request = limit**: Prevents bursting, may underutilize
10. **Forgetting container-level vs pod-level**: Quota tracks totals, LimitRange can limit per-container

## Resource Patterns

### Production Pod Pattern

```yaml
resources:
  requests:
    cpu: "100m"
    memory: "256Mi"
  limits:
    cpu: "500m"      # Allow burst
    memory: "512Mi"  # Some headroom, but bounded
```

### Guaranteed Critical Pod

```yaml
resources:
  requests:
    cpu: "500m"
    memory: "512Mi"
  limits:
    cpu: "500m"      # Same as request
    memory: "512Mi"  # Same as request
```

### Development Namespace Setup

```yaml
# LimitRange for defaults
apiVersion: v1
kind: LimitRange
metadata:
  name: dev-limits
spec:
  limits:
  - type: Container
    default:
      cpu: "200m"
      memory: "256Mi"
    defaultRequest:
      cpu: "50m"
      memory: "64Mi"
---
# Quota for total usage
apiVersion: v1
kind: ResourceQuota
metadata:
  name: dev-quota
spec:
  hard:
    requests.cpu: "4"
    requests.memory: "8Gi"
    limits.cpu: "8"
    limits.memory: "16Gi"
    pods: "20"
```
