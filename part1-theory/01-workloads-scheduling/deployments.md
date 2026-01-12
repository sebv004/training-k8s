# Deployments

Deployments manage ReplicaSets and provide declarative updates for Pods. They're the primary workload resource for stateless applications.

## Core Concepts

### Deployment Hierarchy

```
Deployment
    └── ReplicaSet (current)
         └── Pod
         └── Pod
         └── Pod
    └── ReplicaSet (previous revision, scaled to 0)
```

Deployments create ReplicaSets, ReplicaSets create Pods. Never edit ReplicaSets directly when using Deployments.

### Basic Deployment

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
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
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "64Mi"
            cpu: "250m"
          limits:
            memory: "128Mi"
            cpu: "500m"
```

## Deployment Strategies

### RollingUpdate (Default)

Gradually replaces old pods with new ones.

```yaml
spec:
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 25%        # Max pods over desired count
      maxUnavailable: 25%  # Max pods that can be unavailable
```

| Parameter | Description | Default |
|-----------|-------------|---------|
| `maxSurge` | Extra pods allowed during update | 25% |
| `maxUnavailable` | Pods that can be down during update | 25% |

**Example scenarios (replicas: 4):**
- `maxSurge: 1, maxUnavailable: 0` → 4-5 pods always running (slow, safe)
- `maxSurge: 0, maxUnavailable: 1` → 3-4 pods always running (resource-efficient)
- `maxSurge: 2, maxUnavailable: 2` → 2-6 pods during update (fast)

### Recreate

Kills all old pods before creating new ones. Causes downtime.

```yaml
spec:
  strategy:
    type: Recreate
```

**Use cases**:
- Applications that can't run multiple versions simultaneously
- Stateful apps with exclusive resource access
- Development environments where downtime is acceptable

## Rollouts and Rollbacks

### Triggering a Rollout

```bash
# Update image (triggers rollout)
kubectl set image deployment/nginx nginx=nginx:1.22

# Edit deployment directly
kubectl edit deployment nginx

# Apply updated YAML
kubectl apply -f deployment.yaml
```

### Rollout Status

```bash
# Watch rollout progress
kubectl rollout status deployment/nginx

# Check rollout history
kubectl rollout history deployment/nginx
kubectl rollout history deployment/nginx --revision=2
```

### Rollbacks

```bash
# Rollback to previous revision
kubectl rollout undo deployment/nginx

# Rollback to specific revision
kubectl rollout undo deployment/nginx --to-revision=2
```

### Pausing Rollouts

```bash
# Pause to batch multiple changes
kubectl rollout pause deployment/nginx

# Make changes without triggering rollout
kubectl set image deployment/nginx nginx=nginx:1.22
kubectl set resources deployment/nginx -c=nginx --limits=cpu=200m,memory=256Mi

# Resume to apply all changes at once
kubectl rollout resume deployment/nginx
```

## Revision History

```yaml
spec:
  revisionHistoryLimit: 10  # Default, keep 10 old ReplicaSets
```

Setting to 0 disables rollbacks. Old ReplicaSets are kept scaled to 0 for rollback capability.

### Recording Changes

```bash
# Record command in revision annotation
kubectl set image deployment/nginx nginx=nginx:1.22 --record  # Deprecated

# Use annotation instead
kubectl annotate deployment/nginx kubernetes.io/change-cause="Update to nginx 1.22"
```

## Scaling

```bash
# Manual scaling
kubectl scale deployment/nginx --replicas=5

# Autoscaling (requires metrics-server)
kubectl autoscale deployment/nginx --min=2 --max=10 --cpu-percent=80
```

### Horizontal Pod Autoscaler (HPA)

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: nginx-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: nginx
  minReplicas: 2
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 80
```

## Progress Deadline

```yaml
spec:
  progressDeadlineSeconds: 600  # Default: 600 (10 minutes)
```

If rollout doesn't progress for this duration, it's marked as failed. Useful for catching stuck deployments.

## Interview Questions

**Q: What happens when you update a Deployment?**
> A new ReplicaSet is created. Pods are gradually shifted from old to new RS based on strategy. Old RS is kept (scaled to 0) for rollback.

**Q: How do you rollback if the last 3 deployments were all bad?**
> `kubectl rollout history deployment/name` to find good revision, then `kubectl rollout undo deployment/name --to-revision=N`

**Q: What's the difference between RollingUpdate and Recreate?**
> RollingUpdate gradually replaces pods (no downtime). Recreate kills all old pods first (causes downtime but ensures no version mixing).

**Q: When would maxSurge=0 be important?**
> When you have limited cluster resources and can't run extra pods, or when licensing limits total pod count.

**Q: What triggers a Deployment rollout?**
> Only changes to `.spec.template` (pod spec). Changes to replicas, labels on deployment, or other metadata don't trigger rollouts.

**Q: How do you update a Deployment without triggering a rollout?**
> Only changes to pod template trigger rollouts. Scaling, pausing, or annotation changes don't. Use `kubectl rollout pause` to batch template changes.

## Essential Commands

```bash
# Create deployment
kubectl create deployment nginx --image=nginx --replicas=3
kubectl create deployment nginx --image=nginx --dry-run=client -o yaml > deploy.yaml

# Update operations
kubectl set image deployment/nginx nginx=nginx:1.22
kubectl set resources deployment/nginx -c=nginx --limits=cpu=200m,memory=256Mi
kubectl set env deployment/nginx ENV_VAR=value

# Rollout operations
kubectl rollout status deployment/nginx
kubectl rollout history deployment/nginx
kubectl rollout undo deployment/nginx
kubectl rollout restart deployment/nginx  # Force rolling restart

# Scaling
kubectl scale deployment/nginx --replicas=5
kubectl autoscale deployment/nginx --min=2 --max=10 --cpu-percent=80

# Inspection
kubectl get deployments
kubectl describe deployment nginx
kubectl get rs  # See ReplicaSets
```

## Common Pitfalls

1. **Editing ReplicaSets directly**: Changes get overwritten by Deployment controller
2. **Forgetting readiness probes**: Without them, bad pods receive traffic immediately
3. **maxUnavailable: 0 with replicas: 1**: Deadlock - can't remove the only pod
4. **Missing resource limits**: Causes unpredictable scheduling and eviction
5. **revisionHistoryLimit: 0**: Disables rollback capability
6. **Selector immutability**: Can't change `spec.selector` after creation
7. **progressDeadlineSeconds too low**: Causes false failure on slow rollouts
8. **Not using --record or annotations**: Loses context for why changes were made
