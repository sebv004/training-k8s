# Lab 15: Node Affinity Mismatch

## Support Ticket

**Priority:** High
**Reported:** 3:00 PM
**Reporter:** ML team lead

### Description

"We're trying to deploy our GPU workload but the pods won't schedule. The deployment manifest is from our production cluster where it works fine. We need to run some tests but the pods just sit in Pending. Did someone remove the GPU nodes?"

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods stuck in Pending
- The manifest works in production
- Team believes the pod needs GPU nodes
- All nodes show as Ready

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-15
- Resources: deployment/gpu-app

## Your Task

1. Investigate why the pod won't schedule
2. Understand what the pod is looking for
3. Fix the scheduling constraint
4. Verify the application starts running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Check `kubectl describe pod` for scheduling failure reasons. The Events section will show what the scheduler is looking for.
</details>

<details>
<summary>Hint 2</summary>
Pods can have "node affinity" rules that require specific node labels. Check the pod spec for affinity settings.
</details>

<details>
<summary>Hint 3</summary>
Compare the required node labels in the pod's affinity with the actual labels on nodes: `kubectl get nodes --show-labels`
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
