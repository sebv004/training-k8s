# Lab 20: Worker Node Complete Failure

## Support Ticket

**Priority:** CRITICAL - P1
**Reported:** 3:00 AM
**Reporter:** On-call SRE

### Description

"One of our worker nodes has completely disappeared! It was running fine earlier but now it's gone from the cluster. Pods that were on that node are stuck in a weird state - some show 'Unknown' status and won't terminate. We need to understand what happened and recover."

### Initial Observations

- `kubectl get nodes` shows worker node as NotReady or missing
- Pods on the affected node show Unknown or Terminating status
- Cannot SSH/exec into the node
- Other nodes are functioning normally

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-20
- Affected node: kind-worker
- Resources: deployment/web-app

## Your Task

1. Identify the failed worker node
2. Understand why it's completely unreachable
3. Investigate at the infrastructure level (outside Kubernetes)
4. Recover the node and verify it rejoins the cluster

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Check `kubectl get nodes` - what's the status of the worker node? NotReady? Unknown? Or completely missing?
</details>

<details>
<summary>Hint 2</summary>
In kind clusters, nodes are Docker containers. Check if the node container is running: `docker ps --filter name=kind`
</details>

<details>
<summary>Hint 3</summary>
If a Docker container is stopped, you can start it again: `docker start <container-name>`
</details>

<details>
<summary>Hint 4</summary>
After starting the container, the kubelet inside will automatically reconnect to the API server and the node will rejoin the cluster.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
