# Lab 16: Scheduler Static Pod Manifest Error

## Support Ticket

**Priority:** Critical
**Reported:** 10:30 AM
**Reporter:** Platform engineer

### Description

"All new pods are stuck in Pending state forever. Existing pods are running fine, but any new deployments just sit there waiting. We haven't made any changes to our applications. Something is wrong with the cluster."

### Initial Observations

- New pods show `Pending` status indefinitely
- `kubectl describe pod` shows no scheduling events
- Existing workloads continue running normally
- No recent application changes

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-16
- Resources: deployment/test-app (stuck pending)

## Your Task

1. Investigate why new pods won't schedule
2. Identify the control plane component responsible for scheduling
3. Find and fix the root cause
4. Verify new pods can be scheduled

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
The scheduler is responsible for placing pods on nodes. Check if it's running: `kubectl get pods -n kube-system | grep scheduler`
</details>

<details>
<summary>Hint 2</summary>
The kube-scheduler is a static pod. Static pods are managed by kubelet directly from manifest files. Where are these manifests stored?
</details>

<details>
<summary>Hint 3</summary>
Use `docker exec -it kind-control-plane bash` to access the control plane node. Static pod manifests live in `/etc/kubernetes/manifests/`.
</details>

<details>
<summary>Hint 4</summary>
Inside the node, use `crictl` (not docker) to inspect containers. Try `crictl ps -a | grep scheduler` to see scheduler container status.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
