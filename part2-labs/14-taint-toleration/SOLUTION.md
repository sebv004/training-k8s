# Solution: Lab 14 - Taint Without Toleration

## Root Cause

The node has a taint (`dedicated=special:NoSchedule`) that was added during maintenance. The deployment's pods don't have a matching toleration, so the scheduler refuses to place them on the tainted node.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-14
```

Output shows pods in `Pending` state:
```
NAME                       READY   STATUS    RESTARTS   AGE
new-app-xxxxx-yyyyy        0/1     Pending   0          2m
```

### 2. Describe the pod for scheduling details

```bash
kubectl describe pod -l app=new-app -n lab-14
```

Look at the **Events** section:
```
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  10s   default-scheduler  0/1 nodes are available: 1 node(s) had taint {dedicated: special}, that the pod didn't tolerate.
```

This clearly shows the taint is blocking scheduling.

### 3. Check node taints

```bash
kubectl describe node | grep -A2 Taints
```

Output shows:
```
Taints:             dedicated=special:NoSchedule
```

Or use:
```bash
kubectl get nodes -o custom-columns=NAME:.metadata.name,TAINTS:.spec.taints
```

### 4. Check pod tolerations

```bash
kubectl get pod -l app=new-app -n lab-14 -o yaml | grep -A10 tolerations
```

The pod has no tolerations defined, so it cannot tolerate the node's taint.

## Fix

There are two ways to fix this:

### Option 1: Remove the taint from the node (if it was a mistake)

If the taint shouldn't be there:
```bash
# Get the node name
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')

# Remove the taint (note the minus sign at the end!)
kubectl taint nodes ${NODE_NAME} dedicated=special:NoSchedule-
```

After removing the taint, the pod will schedule automatically.

### Option 2: Add a toleration to the deployment (if taint is intentional)

If the taint should remain and this workload should run on the node:

```bash
kubectl patch deployment new-app -n lab-14 --type='json' -p='[
  {
    "op": "add",
    "path": "/spec/template/spec/tolerations",
    "value": [
      {
        "key": "dedicated",
        "operator": "Equal",
        "value": "special",
        "effect": "NoSchedule"
      }
    ]
  }
]'
```

Or edit the deployment directly:
```bash
kubectl edit deployment new-app -n lab-14
```

Add under `spec.template.spec`:
```yaml
tolerations:
- key: "dedicated"
  operator: "Equal"
  value: "special"
  effect: "NoSchedule"
```

## Understanding Taints and Tolerations

**Taints** are applied to nodes and have three parts:
- **key**: The taint identifier (e.g., `dedicated`)
- **value**: The taint value (e.g., `special`)
- **effect**: What happens to pods without toleration
  - `NoSchedule`: Don't schedule new pods
  - `PreferNoSchedule`: Try not to schedule, but allow if necessary
  - `NoExecute`: Don't schedule AND evict existing pods

**Tolerations** are applied to pods and must match the taint:
- `operator: Equal`: Key, value, and effect must all match
- `operator: Exists`: Only key and effect must match (any value)

## Common Taint Scenarios

1. **Node maintenance**: Taint node to prevent new pods while draining
2. **Dedicated nodes**: Reserve nodes for specific workloads (GPU, high-memory)
3. **Control plane isolation**: Keep user workloads off control plane nodes

## Why Existing Pods Keep Running

With `NoSchedule` effect, only **new pods** are blocked. Existing pods continue running because they were scheduled before the taint was added.

If you want to evict existing pods too, use `NoExecute` effect instead.

## Key Interview Points

1. **Taints repel pods**, tolerations allow pods to "tolerate" taints
2. **NoSchedule** only affects new pods, not running ones
3. Taints are on **nodes**, tolerations are on **pods**
4. Use `kubectl taint` with a minus sign (`-`) to remove taints
5. System pods often have tolerations for built-in taints (like control-plane taints)

## Verification

```bash
./verify.sh
```

Expected: Lab 14 PASSED!
