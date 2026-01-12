# Scheduling

How Kubernetes decides where to run pods. Covers node selection, affinity rules, and taints/tolerations.

## Scheduler Overview

The scheduler assigns pods to nodes through:
1. **Filtering**: Eliminate nodes that can't run the pod
2. **Scoring**: Rank remaining nodes by preference
3. **Binding**: Assign pod to highest-scoring node

### Scheduler Plugins (Filtering)

- NodeResourcesFit: Sufficient CPU/memory?
- NodePorts: Required ports available?
- NodeAffinity: Node matches affinity rules?
- TaintToleration: Pod tolerates node taints?
- PodTopologySpread: Maintains even distribution?

## Node Selection Methods

### nodeSelector (Simplest)

```yaml
spec:
  nodeSelector:
    disktype: ssd
    region: us-west
```

Pod only runs on nodes with ALL specified labels. Simple but inflexible.

```bash
# Label a node
kubectl label nodes node1 disktype=ssd
```

### nodeName (Direct Assignment)

```yaml
spec:
  nodeName: node1  # Bypasses scheduler entirely
```

Use cases: Debugging, testing. Avoid in production.

## Node Affinity

More expressive than nodeSelector. Supports soft preferences.

### Required (Hard)

```yaml
spec:
  affinity:
    nodeAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
        - matchExpressions:
          - key: topology.kubernetes.io/zone
            operator: In
            values:
            - us-west-1a
            - us-west-1b
```

Pod MUST run on matching nodes. Scheduling fails if no match.

### Preferred (Soft)

```yaml
spec:
  affinity:
    nodeAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
      - weight: 100
        preference:
          matchExpressions:
          - key: disktype
            operator: In
            values:
            - ssd
      - weight: 50
        preference:
          matchExpressions:
          - key: zone
            operator: In
            values:
            - us-west-1a
```

Scheduler prefers matching nodes but schedules elsewhere if needed. Weights influence scoring.

### Operators

| Operator | Description |
|----------|-------------|
| `In` | Value is in the set |
| `NotIn` | Value is not in the set |
| `Exists` | Label key exists (any value) |
| `DoesNotExist` | Label key doesn't exist |
| `Gt` | Value greater than (numeric) |
| `Lt` | Value less than (numeric) |

## Pod Affinity/Anti-Affinity

Schedule pods relative to other pods.

### Pod Affinity (Co-locate)

```yaml
spec:
  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app: cache
        topologyKey: kubernetes.io/hostname
```

Run on same node as pods labeled `app: cache`.

### Pod Anti-Affinity (Spread)

```yaml
spec:
  affinity:
    podAntiAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
      - labelSelector:
          matchLabels:
            app: web
        topologyKey: kubernetes.io/hostname
```

Don't run on nodes that have pods labeled `app: web`. Common for spreading replicas.

### Topology Keys

| Key | Scope |
|-----|-------|
| `kubernetes.io/hostname` | Same node |
| `topology.kubernetes.io/zone` | Same zone |
| `topology.kubernetes.io/region` | Same region |

### Pod Anti-Affinity for HA

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 3
  template:
    spec:
      affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchLabels:
                  app: web
              topologyKey: kubernetes.io/hostname
```

Spreads web pods across nodes when possible.

## Taints and Tolerations

Taints repel pods. Tolerations allow pods to schedule on tainted nodes.

### Taint Effects

| Effect | Behavior |
|--------|----------|
| `NoSchedule` | Don't schedule new pods (existing stay) |
| `PreferNoSchedule` | Avoid scheduling (soft) |
| `NoExecute` | Evict existing pods, prevent new ones |

### Managing Taints

```bash
# Add taint
kubectl taint nodes node1 key=value:NoSchedule

# Add taint without value
kubectl taint nodes node1 special:NoSchedule

# Remove taint (note the minus)
kubectl taint nodes node1 key=value:NoSchedule-
kubectl taint nodes node1 key-  # Remove all taints with this key
```

### Tolerations

```yaml
spec:
  tolerations:
  # Exact match
  - key: "key"
    operator: "Equal"
    value: "value"
    effect: "NoSchedule"

  # Key exists (any value)
  - key: "special"
    operator: "Exists"
    effect: "NoSchedule"

  # Tolerate all taints
  - operator: "Exists"
```

### NoExecute and tolerationSeconds

```yaml
spec:
  tolerations:
  - key: "node.kubernetes.io/not-ready"
    operator: "Exists"
    effect: "NoExecute"
    tolerationSeconds: 300  # Evict after 5 minutes
```

Pod stays for 300 seconds after node becomes not-ready, then evicted.

### Common System Taints

| Taint | When Applied |
|-------|--------------|
| `node.kubernetes.io/not-ready` | Node not ready |
| `node.kubernetes.io/unreachable` | Node unreachable |
| `node.kubernetes.io/memory-pressure` | Node has memory pressure |
| `node.kubernetes.io/disk-pressure` | Node has disk pressure |
| `node.kubernetes.io/pid-pressure` | Node has PID pressure |
| `node.kubernetes.io/unschedulable` | Node cordoned |
| `node-role.kubernetes.io/control-plane` | Control plane node |

## Priority and Preemption

Higher priority pods can evict lower priority pods.

### PriorityClass

```yaml
apiVersion: scheduling.k8s.io/v1
kind: PriorityClass
metadata:
  name: high-priority
value: 1000000
globalDefault: false
preemptionPolicy: PreemptLowerPriority
description: "For critical workloads"
```

### Using Priority

```yaml
spec:
  priorityClassName: high-priority
```

### Built-in Priority Classes

- `system-cluster-critical`: 2000000000 (cluster-critical pods)
- `system-node-critical`: 2000001000 (node-critical pods)

## Static Pods

Managed directly by kubelet, not API server.

```bash
# Kubelet watches this directory (configurable)
/etc/kubernetes/manifests/

# Static pod manifests placed here are automatically started
```

Static pods:
- Appear in API server as mirror pods (read-only)
- Controlled solely by kubelet
- Used for control plane components (kube-apiserver, etcd, etc.)
- Cannot be deleted via kubectl (deleted file = deleted pod)

## Interview Questions

**Q: What's the difference between nodeSelector and node affinity?**
> nodeSelector is simple key-value matching. Node affinity supports complex expressions, soft preferences, and operators like In, NotIn, Exists.

**Q: How do you ensure pods don't run on the same node?**
> Pod anti-affinity with `topologyKey: kubernetes.io/hostname` and `requiredDuringSchedulingIgnoredDuringExecution`.

**Q: What's the difference between NoSchedule and NoExecute?**
> NoSchedule prevents new pods. NoExecute also evicts existing pods that don't tolerate the taint.

**Q: How does preemption work?**
> When a high-priority pod can't be scheduled, the scheduler evicts lower-priority pods to make room. Preempted pods get graceful termination.

**Q: How do you run a DaemonSet on control plane nodes?**
> Add toleration for `node-role.kubernetes.io/control-plane:NoSchedule`.

**Q: What's a static pod?**
> Pod managed directly by kubelet from manifest files (usually `/etc/kubernetes/manifests/`). Not managed by API server. Used for control plane components.

**Q: How do you schedule to a specific node?**
> `nodeName` for direct assignment (bypasses scheduler), or `nodeSelector`/`nodeAffinity` for label-based selection.

## Essential Commands

```bash
# Node labels
kubectl label nodes node1 disktype=ssd
kubectl label nodes node1 disktype-  # Remove
kubectl get nodes --show-labels
kubectl get nodes -l disktype=ssd

# Taints
kubectl taint nodes node1 key=value:NoSchedule
kubectl taint nodes node1 key=value:NoSchedule-
kubectl describe node node1 | grep Taints

# Cordon/drain
kubectl cordon node1   # Mark unschedulable
kubectl uncordon node1 # Mark schedulable
kubectl drain node1 --ignore-daemonsets --delete-emptydir-data

# Check scheduler decisions
kubectl describe pod <pod-name>  # Check Events section
kubectl get events --field-selector reason=FailedScheduling

# Priority classes
kubectl get priorityclasses
```

## Common Pitfalls

1. **Typos in labels**: Pods stay Pending with no matching nodes
2. **Conflicting affinity rules**: Required + anti-affinity can create impossible constraints
3. **Pod anti-affinity with replicas > nodes**: Some pods stay Pending
4. **Forgetting operator in toleration**: Default is `Equal`, not `Exists`
5. **NoExecute without tolerationSeconds**: Immediate eviction
6. **Priority preemption surprises**: Lower priority pods get killed unexpectedly
7. **Static pod naming**: kubelet appends node name (pod-name-node1)
8. **Required affinity on small clusters**: May cause scheduling failures
9. **Missing control-plane toleration**: DaemonSets won't run on masters
10. **topologyKey typos**: Pod affinity fails silently
