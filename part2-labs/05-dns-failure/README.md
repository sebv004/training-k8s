# Lab 05: DNS Resolution Failure - NetworkPolicy Blocks DNS

## Support Ticket

**Priority:** Critical
**Reported:** 2:45 PM
**Reporter:** Application team

### Description

"Our app suddenly can't connect to the database. We're getting 'hostname not found' errors. The database service is definitely running - we can see it in kubectl. We recently applied some security policies that the security team requested, and it stopped working after that."

### Initial Observations

- Application pods are Running
- Database service is up and reachable from other namespaces
- Error messages mention DNS or name resolution
- NetworkPolicy was recently applied

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-05
- Resources: deployment/webapp, networkpolicy/strict-egress

## Your Task

1. Investigate why DNS resolution is failing
2. Identify what's blocking DNS
3. Fix the network policy to allow DNS
4. Verify the application can resolve hostnames

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
DNS in Kubernetes uses UDP port 53. NetworkPolicies can block this.
</details>

<details>
<summary>Hint 2</summary>
Try running nslookup or dig from inside the pod. Does it work?
</details>

<details>
<summary>Hint 3</summary>
CoreDNS runs in the kube-system namespace. Egress policies need to allow traffic to it.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
