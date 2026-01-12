# DNS (CoreDNS)

Kubernetes uses DNS for service discovery. CoreDNS is the default DNS server since K8s 1.13.

## How DNS Works

1. Pod makes DNS query (e.g., `my-service`)
2. Query goes to CoreDNS (usually at `10.96.0.10`)
3. CoreDNS resolves using cluster state
4. Pod receives IP address

## DNS Names

### Service DNS

```
<service-name>.<namespace>.svc.cluster.local
```

Examples:
- `my-service` (same namespace)
- `my-service.default` (explicit namespace)
- `my-service.default.svc.cluster.local` (FQDN)

### Pod DNS

```
<pod-ip-with-dashes>.<namespace>.pod.cluster.local
```

Example: Pod with IP `10.244.1.5` in `default` namespace:
```
10-244-1-5.default.pod.cluster.local
```

### Headless Service DNS

For `clusterIP: None` services, DNS returns all pod IPs:
```
<service-name>.<namespace>.svc.cluster.local → [pod-ip-1, pod-ip-2, ...]
```

### StatefulSet Pod DNS

StatefulSet pods get stable DNS names:
```
<pod-name>.<service-name>.<namespace>.svc.cluster.local
```

Example: StatefulSet `web` with headless service `web-svc`:
```
web-0.web-svc.default.svc.cluster.local
web-1.web-svc.default.svc.cluster.local
```

## CoreDNS Configuration

CoreDNS config lives in a ConfigMap:

```bash
kubectl get configmap coredns -n kube-system -o yaml
```

Default Corefile:
```
.:53 {
    errors
    health {
       lameduck 5s
    }
    ready
    kubernetes cluster.local in-addr.arpa ip6.arpa {
       pods insecure
       fallthrough in-addr.arpa ip6.arpa
       ttl 30
    }
    prometheus :9153
    forward . /etc/resolv.conf {
       max_concurrent 1000
    }
    cache 30
    loop
    reload
    loadbalance
}
```

Key directives:
- `kubernetes`: Enables cluster DNS resolution
- `forward`: Forwards external queries to upstream DNS
- `cache`: Caches responses (default 30s)

## Pod DNS Configuration

### dnsPolicy Options

```yaml
spec:
  dnsPolicy: ClusterFirst  # Default - use cluster DNS
```

| Policy | Behavior |
|--------|----------|
| `ClusterFirst` | Use cluster DNS, fall back to node DNS |
| `Default` | Use node's DNS settings |
| `ClusterFirstWithHostNet` | For hostNetwork pods, still use cluster DNS |
| `None` | Custom DNS via dnsConfig |

### Custom DNS Config

```yaml
spec:
  dnsPolicy: None
  dnsConfig:
    nameservers:
      - 8.8.8.8
    searches:
      - custom.local
    options:
      - name: ndots
        value: "5"
```

## Debugging DNS Issues

### Quick DNS Test

```bash
# Run a test pod with DNS tools
kubectl run dnstest --image=busybox --rm -it --restart=Never -- nslookup kubernetes

# More detailed with dig
kubectl run dnstest --image=tutum/dnsutils --rm -it --restart=Never -- dig my-service.default.svc.cluster.local
```

### Check CoreDNS Status

```bash
# CoreDNS pods running?
kubectl get pods -n kube-system -l k8s-app=kube-dns

# CoreDNS logs
kubectl logs -n kube-system -l k8s-app=kube-dns

# CoreDNS service (should be 10.96.0.10 or similar)
kubectl get svc -n kube-system kube-dns
```

### Check Pod DNS Config

```bash
# What DNS settings does pod have?
kubectl exec <pod> -- cat /etc/resolv.conf
```

Expected output:
```
nameserver 10.96.0.10
search default.svc.cluster.local svc.cluster.local cluster.local
options ndots:5
```

### Common DNS Issues

| Symptom | Possible Cause | Fix |
|---------|---------------|-----|
| All DNS fails | CoreDNS not running | Check pods in kube-system |
| Service DNS fails, external works | Service/Endpoints missing | Check `kubectl get svc,ep` |
| Intermittent failures | CoreDNS overwhelmed | Scale CoreDNS, check resources |
| Slow resolution | High `ndots` value | Consider custom dnsConfig |
| Cross-namespace fails | Wrong DNS name | Use `svc.namespace` format |

## ndots Explained

The `ndots:5` option controls when to use search domains.

- If query has fewer than 5 dots → append search domains first
- If query has 5+ dots → try as FQDN first

Example with `ndots:5`:
1. Query: `my-service`
2. Tries: `my-service.default.svc.cluster.local` (has 0 dots < 5)
3. If fails, tries other search domains

For external domains like `api.example.com` (2 dots < 5):
1. First tries: `api.example.com.default.svc.cluster.local`
2. Then tries other search domains
3. Finally tries: `api.example.com`

This can slow external DNS. Solutions:
- Use FQDN with trailing dot: `api.example.com.`
- Lower ndots in dnsConfig

## Interview Questions

**Q: How do you resolve a service in another namespace?**
- `<service-name>.<namespace>` or full FQDN

**Q: What's the default DNS server IP in Kubernetes?**
- Usually `10.96.0.10` (the kube-dns service ClusterIP)

**Q: How do StatefulSet pods get DNS names?**
- Through headless service: `<pod-name>.<headless-svc>.<namespace>.svc.cluster.local`

**Q: Why might external DNS resolution be slow?**
- High `ndots` value causes cluster search domain lookups first

**Q: How do you debug DNS resolution issues?**
1. Check CoreDNS pods are running
2. Check kube-dns service exists
3. Test with `nslookup` from a pod
4. Check pod's `/etc/resolv.conf`
5. Review CoreDNS logs

**Q: What does a headless service DNS query return?**
- All pod IPs (A records for each ready pod)

## Common Mistakes

1. **Missing namespace**: `my-service` works in same namespace only
2. **Headless confusion**: Headless services return pod IPs, not ClusterIP
3. **CoreDNS not ready**: Pods can't resolve anything until CoreDNS is up
4. **Wrong dnsPolicy**: `hostNetwork: true` pods need `ClusterFirstWithHostNet`
5. **Stale DNS cache**: CoreDNS caches 30s by default

## Quick Reference

```bash
# Test DNS resolution
kubectl run tmp --image=busybox --rm -it --restart=Never -- nslookup <service>

# Check CoreDNS
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns

# Check DNS service
kubectl get svc -n kube-system kube-dns

# View pod DNS config
kubectl exec <pod> -- cat /etc/resolv.conf

# View CoreDNS config
kubectl get cm coredns -n kube-system -o yaml

# Restart CoreDNS (if needed)
kubectl rollout restart deployment coredns -n kube-system
```
