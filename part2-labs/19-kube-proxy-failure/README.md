# Lab 19: kube-proxy Failure (Service Routing Broken)

## Support Ticket

**Priority:** High
**Reported:** 4:30 PM
**Reporter:** Backend developer

### Description

"Our services are unreachable! We can ping between pods directly using IP addresses, but when we try to access services by their ClusterIP, it just times out. This started happening suddenly and is affecting all our internal service communication."

### Initial Observations

- Pod-to-pod communication by IP works fine
- Service ClusterIP access times out
- DNS resolution works (can resolve service names to ClusterIPs)
- The actual backend pods are running and healthy
- No recent application changes

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-19
- Resources: deployment/backend-app, service/backend-svc

## Your Task

1. Verify that direct pod-to-pod communication works
2. Confirm that service ClusterIP access is broken
3. Identify the component responsible for service routing
4. Find and fix the root cause

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Services route traffic using ClusterIPs, which are virtual IPs. These aren't directly routed by the network - something has to intercept and redirect traffic to the right pods.
</details>

<details>
<summary>Hint 2</summary>
Check what's running in kube-system namespace. Is anything missing? Try: `kubectl get pods -n kube-system`
</details>

<details>
<summary>Hint 3</summary>
kube-proxy runs as a DaemonSet and is responsible for implementing Services by managing iptables rules. Is it running?
</details>

<details>
<summary>Hint 4</summary>
If kube-proxy is missing, you need to restore it. The DaemonSet definition was backed up before deletion. Check the lab directory for a backup file.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
