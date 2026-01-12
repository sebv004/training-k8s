# Solution: Lab 15 - Node Affinity Mismatch

## Root Cause

The deployment has a `requiredDuringSchedulingIgnoredDuringExecution` node affinity that requires nodes to have the label `gpu=true`. No nodes in this cluster have that label, so the scheduler cannot find any eligible nodes for the pod.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-15
```

Output shows pods in `Pending` state:
```
NAME                       READY   STATUS    RESTARTS   AGE
gpu-app-xxxxx-yyyyy        0/1     Pending   0          2m
```

### 2. Describe the pod for scheduling details

```bash
kubectl describe pod -l app=gpu-app -n lab-15
```

Look at the **Events** section:
```
Events:
  Type     Reason            Age   From               Message
  ----     ------            ----  ----               -------
  Warning  FailedScheduling  10s   default-scheduler  0/1 nodes are available: 1 node(s) didn't match Pod's node affinity/selector.
```

This tells us the node affinity rules don't match any nodes.

### 3. Check the pod's affinity requirements

```bash
kubectl get pod -l app=gpu-app -n lab-15 -o yaml | grep -A15 affinity
```

Output shows:
```yaml
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
      - matchExpressions:
        - key: gpu
          operator: In
          values:
          - "true"
```

The pod **requires** a node with label `gpu=true`.

### 4. Check what labels nodes actually have

```bash
kubectl get nodes --show-labels
```

Or specifically look for the gpu label:
```bash
kubectl get nodes -o custom-columns=NAME:.metadata.name,GPU:.metadata.labels.gpu
```

Output shows `<none>` for GPU - no nodes have this label.

## Fix

There are multiple ways to fix this:

### Option 1: Label a node (simulating a GPU node)

If you want to "pretend" a node has GPU capabilities:
```bash
# Get the node name
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')

# Add the label
kubectl label nodes ${NODE_NAME} gpu=true
```

The pod will automatically schedule once a matching node exists.

### Option 2: Remove the node affinity requirement

If the pod doesn't actually need a GPU node:
```bash
kubectl patch deployment gpu-app -n lab-15 --type='json' -p='[
  {
    "op": "remove",
    "path": "/spec/template/spec/affinity"
  }
]'
```

### Option 3: Change from required to preferred affinity

If GPU is nice-to-have but not required:
```bash
kubectl edit deployment gpu-app -n lab-15
```

Change from:
```yaml
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      ...
```

To:
```yaml
affinity:
  nodeAffinity:
    preferredDuringSchedulingIgnoredDuringExecution:
    - weight: 100
      preference:
        matchExpressions:
        - key: gpu
          operator: In
          values:
          - "true"
```

With `preferred`, the scheduler will try to find GPU nodes but will schedule on non-GPU nodes if none are available.

## Understanding Node Affinity

**Node Affinity** is a more expressive way to constrain pods to nodes (compared to simple nodeSelector).

Two types:
1. **requiredDuringSchedulingIgnoredDuringExecution**: Hard requirement - pod won't schedule if no matching node
2. **preferredDuringSchedulingIgnoredDuringExecution**: Soft preference - scheduler prefers matching nodes but can use others

Match expressions support operators:
- `In`: Label value must be in the list
- `NotIn`: Label value must not be in the list
- `Exists`: Label key must exist (any value)
- `DoesNotExist`: Label key must not exist
- `Gt`, `Lt`: Greater than, less than (for numeric values)

## Node Labels Best Practices

Common node labels for scheduling:
- `node.kubernetes.io/instance-type`: Cloud instance type
- `topology.kubernetes.io/zone`: Availability zone
- `kubernetes.io/arch`: CPU architecture (amd64, arm64)
- Custom labels like `gpu=true`, `disk=ssd`, `tier=high-memory`

List a node's labels:
```bash
kubectl get node <node-name> -o jsonpath='{.metadata.labels}' | jq
```

## Key Interview Points

1. **Node affinity** is like nodeSelector but more powerful
2. **Required** affinity blocks scheduling entirely if not matched
3. **Preferred** affinity influences but doesn't block scheduling
4. Use `kubectl get nodes --show-labels` to see available labels
5. Node affinity is evaluated at scheduling time only ("IgnoredDuringExecution")

## Verification

```bash
./verify.sh
```

Expected: Lab 15 PASSED!
