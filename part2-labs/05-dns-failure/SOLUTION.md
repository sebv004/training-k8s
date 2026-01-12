# Solution: Lab 05 - DNS Resolution Failure

## Root Cause

The NetworkPolicy blocks ALL egress traffic, including DNS queries to CoreDNS in kube-system. This prevents pods from resolving any service names.

## Diagnosis Steps

1. **Check if pods are running:**
   ```bash
   kubectl get pods -n lab-05
   ```
   Pods are Running - container itself is healthy.

2. **Test DNS resolution from inside the pod:**
   ```bash
   kubectl exec -n lab-05 deploy/webapp -- nslookup kubernetes.default
   ```
   Output: `nslookup: can't resolve 'kubernetes.default'` - DNS is broken!

3. **Check /etc/resolv.conf:**
   ```bash
   kubectl exec -n lab-05 deploy/webapp -- cat /etc/resolv.conf
   ```
   Shows the DNS server IP (CoreDNS service IP).

4. **Check for NetworkPolicies:**
   ```bash
   kubectl get networkpolicy -n lab-05
   ```
   Found: `strict-egress`

5. **Examine the NetworkPolicy:**
   ```bash
   kubectl describe networkpolicy strict-egress -n lab-05
   ```
   Shows egress is set but no rules - meaning ALL egress is blocked!

## Fix

Edit the NetworkPolicy to allow DNS traffic to kube-dns:

```bash
kubectl edit networkpolicy strict-egress -n lab-05
```

Add an egress rule for DNS:
```yaml
spec:
  podSelector:
    matchLabels:
      app: webapp
  policyTypes:
  - Egress
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: kube-system
    ports:
    - protocol: UDP
      port: 53
    - protocol: TCP
      port: 53
```

Or apply a fixed policy:
```bash
kubectl apply -n lab-05 -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: strict-egress
spec:
  podSelector:
    matchLabels:
      app: webapp
  policyTypes:
  - Egress
  egress:
  # Allow DNS
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: kube-system
    ports:
    - protocol: UDP
      port: 53
    - protocol: TCP
      port: 53
EOF
```

## Explanation

### How Kubernetes DNS Works

1. Pods use CoreDNS (running in kube-system) for DNS resolution
2. /etc/resolv.conf in pods points to the kube-dns service IP
3. Service names like `myservice.mynamespace.svc.cluster.local` are resolved by CoreDNS

### NetworkPolicy and DNS

When you create a NetworkPolicy with `policyTypes: [Egress]` but no egress rules, it blocks ALL outbound traffic - including DNS queries.

This is a common mistake when implementing "zero trust" networking. You need to explicitly allow DNS traffic.

### Key Points

- DNS uses UDP port 53 (and sometimes TCP 53)
- CoreDNS is in kube-system namespace
- The namespace label `kubernetes.io/metadata.name: kube-system` is automatically applied
- Always test DNS after applying egress NetworkPolicies

### Debugging DNS Issues

```bash
# Check DNS from pod
kubectl exec <pod> -- nslookup kubernetes.default

# Check resolv.conf
kubectl exec <pod> -- cat /etc/resolv.conf

# Test direct IP connectivity to rule out NetworkPolicy
kubectl exec <pod> -- wget -qO- --timeout=2 <service-ip>
```

## Verification

```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 showing that DNS resolution works.
