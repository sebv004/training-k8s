# ReplicaSets, DaemonSets, and StatefulSets

Controllers that manage pod replicas with different guarantees and behaviors.

## ReplicaSets

Ensures a specified number of pod replicas are running at any time.

### When to Use ReplicaSets Directly

**Almost never.** Use Deployments instead. Deployments provide:
- Rollout management
- Rollback capability
- Declarative updates

Direct ReplicaSet use cases:
- Custom rollout orchestration
- Never needing updates (rare)

### ReplicaSet Spec

```yaml
apiVersion: apps/v1
kind: ReplicaSet
metadata:
  name: nginx-rs
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.21
```

### How ReplicaSets Work

1. Controller watches for pods matching its selector
2. Creates/deletes pods to match desired replica count
3. Adopts existing pods that match selector (be careful!)
4. Uses pod template only for creating new pods

**Important**: Changing the template doesn't update existing pods. Only new pods use the updated template.

## DaemonSets

Ensures a pod runs on all (or selected) nodes. One pod per node.

### Use Cases

- Log collection (fluentd, filebeat)
- Node monitoring (node-exporter, datadog-agent)
- Storage daemons (ceph, glusterd)
- Network plugins (calico, weave)
- Node-level security (falco)

### DaemonSet Spec

```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: node-exporter
spec:
  selector:
    matchLabels:
      name: node-exporter
  template:
    metadata:
      labels:
        name: node-exporter
    spec:
      tolerations:
      - key: node-role.kubernetes.io/control-plane
        operator: Exists
        effect: NoSchedule
      containers:
      - name: node-exporter
        image: prom/node-exporter
        ports:
        - containerPort: 9100
          hostPort: 9100
```

### DaemonSet Scheduling

DaemonSets bypass the normal scheduler and are handled by the DaemonSet controller.

**Run on all nodes:**
```yaml
spec:
  template:
    spec:
      tolerations:
      - operator: Exists  # Tolerate all taints
```

**Run on specific nodes:**
```yaml
spec:
  template:
    spec:
      nodeSelector:
        node-type: worker
      # Or use affinity for more complex selection
```

### DaemonSet Updates

```yaml
spec:
  updateStrategy:
    type: RollingUpdate  # Default
    rollingUpdate:
      maxUnavailable: 1  # Or percentage
    # type: OnDelete  # Manual update control
```

```bash
# Check update status
kubectl rollout status daemonset/node-exporter

# Force update with OnDelete strategy
kubectl delete pod -l name=node-exporter
```

## StatefulSets

For stateful applications requiring stable identity and persistent storage.

### StatefulSet Guarantees

| Feature | Description |
|---------|-------------|
| **Stable Network Identity** | Pods get predictable names: `name-0`, `name-1`, `name-2` |
| **Ordered Deployment** | Pods created in order (0, 1, 2...) |
| **Ordered Termination** | Pods deleted in reverse order (...2, 1, 0) |
| **Stable Storage** | PVCs persist across pod rescheduling |

### StatefulSet Spec

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: mysql
spec:
  serviceName: mysql  # Required: headless service name
  replicas: 3
  selector:
    matchLabels:
      app: mysql
  template:
    metadata:
      labels:
        app: mysql
    spec:
      containers:
      - name: mysql
        image: mysql:8.0
        ports:
        - containerPort: 3306
        volumeMounts:
        - name: data
          mountPath: /var/lib/mysql
  volumeClaimTemplates:  # Creates PVC per pod
  - metadata:
      name: data
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 10Gi
```

### Headless Service

Required for StatefulSets to provide stable network identities.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: mysql  # Must match serviceName in StatefulSet
spec:
  clusterIP: None  # Headless
  selector:
    app: mysql
  ports:
  - port: 3306
```

**DNS names created:**
- `mysql-0.mysql.namespace.svc.cluster.local`
- `mysql-1.mysql.namespace.svc.cluster.local`
- `mysql-2.mysql.namespace.svc.cluster.local`

### Pod Management Policies

```yaml
spec:
  podManagementPolicy: OrderedReady  # Default
  # podManagementPolicy: Parallel  # All pods start simultaneously
```

- **OrderedReady**: Sequential creation, wait for Ready before next
- **Parallel**: All pods created simultaneously (for apps that don't need ordering)

### Update Strategies

```yaml
spec:
  updateStrategy:
    type: RollingUpdate
    rollingUpdate:
      partition: 2  # Only pods >= 2 get updated
    # type: OnDelete  # Manual control
```

**Partition updates** enable canary deployments: set partition to replica count, decrease gradually.

## Comparison

| Feature | ReplicaSet | DaemonSet | StatefulSet |
|---------|------------|-----------|-------------|
| **Replicas** | Defined count | One per node | Defined count |
| **Pod Names** | Random suffix | Random suffix | Ordered (0, 1, 2) |
| **Pod Identity** | Interchangeable | Interchangeable | Unique, stable |
| **Storage** | Shared or none | Typically hostPath | Dedicated PVC per pod |
| **Ordering** | None | None | Ordered create/delete |
| **Use Case** | Stateless apps | Node-level services | Databases, stateful apps |

## Interview Questions

**Q: Why use a Deployment instead of a ReplicaSet?**
> Deployments provide rollout management, rollback history, and declarative updates. ReplicaSets only maintain replica count.

**Q: How do you run a DaemonSet on control plane nodes?**
> Add tolerations for control plane taints: `node-role.kubernetes.io/control-plane:NoSchedule`

**Q: What's the difference between StatefulSet and Deployment for a database?**
> StatefulSet provides stable network identity (predictable pod names/DNS), ordered deployment/scaling, and per-pod persistent storage. Deployment pods are interchangeable.

**Q: How does a DaemonSet ensure one pod per node?**
> The DaemonSet controller handles scheduling directly, creating exactly one pod per eligible node regardless of resource constraints.

**Q: What happens to PVCs when a StatefulSet is deleted?**
> PVCs are NOT deleted automatically. They're preserved for data safety. Must be manually deleted if no longer needed.

**Q: How do you update a DaemonSet with OnDelete strategy?**
> Manually delete pods. New pods are created with the updated spec.

## Essential Commands

```bash
# ReplicaSets
kubectl get rs
kubectl describe rs nginx-rs
kubectl scale rs nginx-rs --replicas=5

# DaemonSets
kubectl get ds --all-namespaces
kubectl describe ds node-exporter
kubectl rollout status ds/node-exporter

# StatefulSets
kubectl get statefulset
kubectl describe statefulset mysql
kubectl scale statefulset mysql --replicas=5
kubectl rollout status statefulset/mysql

# Partition update (StatefulSet)
kubectl patch statefulset mysql -p '{"spec":{"updateStrategy":{"rollingUpdate":{"partition":2}}}}'
```

## Common Pitfalls

1. **ReplicaSet label selector overlap**: Multiple RS with same selector fight over pods
2. **DaemonSet on cordoned nodes**: Pods still run (cordon only affects new scheduling)
3. **StatefulSet without headless service**: Pods won't get stable DNS names
4. **Deleting StatefulSet PVCs**: Must be done manually, data loss risk
5. **Assuming DaemonSet pods are scheduled**: Check tolerations for tainted nodes
6. **Scaling StatefulSet down then up**: Same PVC reattached, but check data state
7. **StatefulSet parallel policy with databases**: Usually wrong - databases often need ordered startup
8. **DaemonSet hostPort conflicts**: Only one pod per node can use a hostPort
