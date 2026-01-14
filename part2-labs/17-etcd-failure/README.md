# Lab 17: etcd Static Pod Failure

## Support Ticket

**Priority:** CRITICAL - P1
**Reported:** 6:45 AM
**Reporter:** On-call engineer

### Description

"The entire cluster is down! kubectl commands either hang or return connection errors. We can't deploy, can't scale, can't do anything. All applications are still running but we've lost control of the cluster. Please help immediately!"

### Initial Observations

- `kubectl get nodes` hangs or returns connection refused
- Existing pods continue running (no immediate application impact)
- Unable to make any changes to cluster state
- No recent intentional changes to the cluster

## Environment

- Cluster: kind (k8s-training)
- Affected: Entire control plane
- This is a severe failure scenario

## Your Task

1. Access the cluster without using kubectl
2. Identify which control plane component is failing
3. Find and fix the root cause
4. Restore cluster API functionality

## Setup

```bash
./setup.sh
```

**Note:** After setup, kubectl commands will fail. This is expected - the lab teaches you how to troubleshoot when the API is unavailable.

## Hints

<details>
<summary>Hint 1</summary>
When kubectl fails, you can still access the nodes directly. For kind clusters: `docker exec -it kind-control-plane bash`
</details>

<details>
<summary>Hint 2</summary>
Inside the node, use `crictl ps -a` to see all containers, including failed ones. Look for control plane components.
</details>

<details>
<summary>Hint 3</summary>
etcd is the cluster database. The API server depends on it. If etcd is down, the API server can't read or write cluster state.
</details>

<details>
<summary>Hint 4</summary>
Check the etcd static pod manifest at `/etc/kubernetes/manifests/etcd.yaml`. Look for configuration that might be wrong (paths, arguments, etc.).
</details>

<details>
<summary>Hint 5</summary>
Use `crictl logs <container-id>` to see container logs. Look for the etcd container (even if it's not running, you can see why it failed).
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
