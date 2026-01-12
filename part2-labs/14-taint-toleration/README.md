# Lab 14: Taint Without Toleration

## Support Ticket

**Priority:** High
**Reported:** 10:45 AM
**Reporter:** DevOps engineer

### Description

"We did some node maintenance this morning and now none of our new pods will schedule. The existing pods are still running fine, but anything new we try to deploy just sits in Pending. We didn't change any of the deployment configs. Did something happen to the cluster?"

### Initial Observations

- New deployments create pods that stay in Pending
- Existing workloads continue to run normally
- No changes to deployment manifests
- Node maintenance was performed earlier today
- `kubectl get nodes` shows all nodes are Ready

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-14
- Resources: deployment/new-app

## Your Task

1. Investigate why new pods won't schedule
2. Identify what changed on the node
3. Fix the scheduling problem
4. Verify the application starts running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
If pods are Pending and nodes are Ready, the scheduler might be rejecting the nodes for some reason. Check `kubectl describe pod` for clues.
</details>

<details>
<summary>Hint 2</summary>
Nodes can have "taints" that repel pods unless the pods have matching "tolerations". Check if any nodes have taints: `kubectl describe node | grep Taints`
</details>

<details>
<summary>Hint 3</summary>
Compare the node's taints with the pod's tolerations. The pod needs a matching toleration to schedule on a tainted node.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
