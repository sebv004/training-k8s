# Lab 18: Worker Node NotReady (Kubelet Issue)

## Support Ticket

**Priority:** High
**Reported:** 2:15 PM
**Reporter:** Application team lead

### Description

"One of our worker nodes is showing as NotReady in the cluster. Pods on that node are being evicted and rescheduled to other nodes. We need to figure out what's wrong with the worker and get it back online."

### Initial Observations

- `kubectl get nodes` shows one worker as NotReady
- Pods previously running on that node are being terminated
- New pods won't schedule to the NotReady node
- Control plane appears healthy

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-18
- Affected node: kind-worker
- Resources: deployment/test-app

## Your Task

1. Identify the NotReady worker node
2. Investigate why the node is reporting NotReady status
3. Access the node and find the root cause
4. Fix the issue and restore the node to Ready status

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Use `kubectl describe node kind-worker` to see the node's conditions. The Ready condition shows the node's health status and depends on kubelet heartbeats.
</details>

<details>
<summary>Hint 2</summary>
Access the worker node using `docker exec -it kind-worker bash`. Once inside, you can investigate node-level services.
</details>

<details>
<summary>Hint 3</summary>
The kubelet is the agent that runs on each node and reports node health to the API server. Check if it's running: `systemctl status kubelet`
</details>

<details>
<summary>Hint 4</summary>
Use `journalctl -u kubelet` to view kubelet logs. This can help identify why it stopped.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
