# Solution: Lab 13 - Insufficient Resources

## Root Cause

The deployment is requesting 64Gi of memory, which exceeds the capacity of any node in the cluster. The Kubernetes scheduler cannot find a node that can satisfy this resource request, so the pod remains in Pending state indefinitely.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-13
```

Output shows pods in `Pending` state (not Running, not CrashLoopBackOff):
```
NAME                              READY   STATUS    RESTARTS   AGE
resource-hungry-xxxxx-yyyyy       0/1     Pending   0          5m
```

### 2. Describe the pod for scheduling details

```bash
kubectl describe pod -l app=resource-hungry -n lab-13
```

Look at the **Events** section at the bottom:
```
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  10s   default-scheduler  0/1 nodes are available: 1 Insufficient memory.
```

This is the key message - "Insufficient memory" tells us the pod is requesting more memory than available.

### 3. Check what resources the pod is requesting

```bash
kubectl get pod -l app=resource-hungry -n lab-13 -o yaml | grep -A5 resources:
```

Output shows:
```yaml
resources:
  requests:
    memory: "64Gi"
    cpu: "100m"
```

64Gi is an enormous amount of memory!

### 4. Check node capacity

```bash
kubectl describe node | grep -A10 "Allocatable:"
```

Or more specifically:
```bash
kubectl get nodes -o custom-columns=NAME:.metadata.name,MEMORY:.status.allocatable.memory
```

You'll see nodes typically have much less than 64Gi of allocatable memory.

### 5. Check current node resource usage

```bash
kubectl describe node | grep -A5 "Allocated resources:"
```

This shows how much of each node's capacity is already committed.

## Fix

Reduce the memory request to a reasonable value that nodes can satisfy.

### Option 1: Patch the deployment (quickest)

```bash
kubectl patch deployment resource-hungry -n lab-13 --type='json' -p='[
  {
    "op": "replace",
    "path": "/spec/template/spec/containers/0/resources/requests/memory",
    "value": "128Mi"
  }
]'
```

### Option 2: Edit the deployment directly

```bash
kubectl edit deployment resource-hungry -n lab-13
```

Change the resources section:
```yaml
resources:
  requests:
    memory: "128Mi"
    cpu: "100m"
```

### Option 3: Use kubectl set resources

```bash
kubectl set resources deployment/resource-hungry -n lab-13 --requests=memory=128Mi,cpu=100m
```

## Why This Happened

Common causes of insufficient resource scheduling failures:
- Copy/paste error with resource values (Gi vs Mi)
- Development values used in production or vice versa
- Not understanding cluster capacity before deploying
- Misunderstanding between requests and limits
- Resource requests set too high "just to be safe"

## Understanding Requests vs Capacity

- **Node Capacity**: Total resources a node has
- **Node Allocatable**: Capacity minus system reserved (what pods can use)
- **Requests**: What pods guarantee they need (used for scheduling)
- **Limits**: Maximum a pod can use (enforced at runtime)

The scheduler only looks at **requests** when deciding where to place pods. It sums up all requests on a node and ensures new pods won't exceed allocatable resources.

## Key Interview Points

1. **Pending pods** usually indicate a scheduling problem
2. **`kubectl describe pod`** shows why scheduling failed in Events
3. **`kubectl describe node`** shows node capacity and current allocations
4. Always check if resource requests are realistic for your cluster
5. Know the difference between requests (scheduling) and limits (enforcement)

## Verification

```bash
./verify.sh
```

Expected: Lab 13 PASSED!
