# Networking Debug

## Core Concepts

### Network Troubleshooting Flow

```
Service not working
       ↓
Is Service created? → kubectl get svc
       ↓
Are Endpoints populated? → kubectl get endpoints
       ↓
Are pods running and ready? → kubectl get pods -l <selector>
       ↓
Is DNS resolving? → nslookup <service>
       ↓
Is NetworkPolicy blocking? → kubectl get netpol
       ↓
Is pod reaching service? → curl/wget from pod
```

### Key Components

| Component | Purpose | Debug Focus |
|-----------|---------|-------------|
| **Service** | Stable endpoint for pods | Labels, selectors, ports |
| **Endpoints** | Pod IPs backing a service | Must exist and have addresses |
| **CoreDNS** | Cluster DNS resolution | Pod running, resolve working |
| **NetworkPolicy** | Traffic filtering | Ingress/egress rules |
| **kube-proxy** | Service routing rules | iptables/ipvs rules |

## Service Not Reachable

### Diagnosis Steps

```bash
# Step 1: Check service exists
kubectl get svc <service-name> -n <namespace>

# Step 2: Check endpoints (CRITICAL)
kubectl get endpoints <service-name> -n <namespace>
# Should show pod IPs - empty means no pods match selector!

# Step 3: Check if pods are running with correct labels
kubectl get pods -l <selector> -n <namespace>

# Step 4: Verify selector matches
kubectl get svc <service-name> -o yaml | grep -A 5 selector
kubectl get pods --show-labels

# Step 5: Test from inside cluster
kubectl run test --image=busybox --rm -it --restart=Never -- wget -qO- http://<service>:<port>
```

### Common Issues

| Symptom | Check | Solution |
|---------|-------|----------|
| Service exists but no endpoints | `kubectl get ep` shows empty | Fix pod labels or service selector |
| Endpoints exist but connection refused | Pod not listening on port | Fix container port or service targetPort |
| Connection timeout | NetworkPolicy or firewall | Check NetworkPolicy, node firewall |
| DNS not resolving | CoreDNS issue | Check CoreDNS pods |

### Service Selector Mismatch

```bash
# Service selects app=nginx
kubectl get svc nginx -o yaml
# selector:
#   app: nginx

# But pods have app=web
kubectl get pods --show-labels
# NAME    LABELS
# web-1   app=web

# FIX: Either change service selector or pod labels
kubectl patch svc nginx -p '{"spec":{"selector":{"app":"web"}}}'
# OR
kubectl label pod web-1 app=nginx --overwrite
```

### Port Mismatch

```yaml
# Service definition
spec:
  ports:
  - port: 80          # Service port (what clients connect to)
    targetPort: 8080  # Container port (where app listens)

# Common mistake: container listens on 80, but targetPort says 8080
# Check container port:
kubectl get pod <pod> -o jsonpath='{.spec.containers[0].ports[*].containerPort}'
```

## DNS Failures

### Test DNS Resolution

```bash
# Quick test from busybox pod
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service-name>

# Test with full FQDN
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service>.<namespace>.svc.cluster.local

# Check resolv.conf in pod
kubectl exec <pod> -- cat /etc/resolv.conf
```

### DNS Name Formats

| Format | Example | Use Case |
|--------|---------|----------|
| Short name | `nginx` | Same namespace |
| With namespace | `nginx.default` | Cross-namespace |
| Full FQDN | `nginx.default.svc.cluster.local` | Complete resolution |

### CoreDNS Troubleshooting

```bash
# Check CoreDNS pods
kubectl get pods -n kube-system -l k8s-app=kube-dns

# Check CoreDNS logs
kubectl logs -n kube-system -l k8s-app=kube-dns

# Check CoreDNS configmap
kubectl get configmap coredns -n kube-system -o yaml

# Restart CoreDNS
kubectl rollout restart deployment coredns -n kube-system
```

### Common DNS Issues

| Symptom | Cause | Solution |
|---------|-------|----------|
| `NXDOMAIN` | Service doesn't exist | Verify service name and namespace |
| `SERVFAIL` | CoreDNS not working | Check CoreDNS pods and logs |
| Timeout | Network issue to CoreDNS | Check kube-dns service, NetworkPolicy |
| Wrong namespace | Using short name wrong | Use FQDN or check namespace |

### Debug DNS Step-by-Step

```bash
# 1. Check CoreDNS is running
kubectl get pods -n kube-system -l k8s-app=kube-dns
# Should be Running with all containers ready

# 2. Check kube-dns service
kubectl get svc kube-dns -n kube-system
# Should exist with ClusterIP

# 3. Test from debug pod
kubectl run dns-test --image=busybox --rm -it --restart=Never -- sh
# Inside pod:
nslookup kubernetes.default
nslookup <your-service>.<namespace>
cat /etc/resolv.conf

# 4. Check if pod can reach CoreDNS
kubectl run test --image=busybox --rm -it --restart=Never -- nc -zv <coredns-ip> 53
```

## NetworkPolicy Blocking

### Check Existing NetworkPolicies

```bash
# List all NetworkPolicies
kubectl get networkpolicy -A

# Describe specific policy
kubectl describe networkpolicy <policy-name> -n <namespace>

# Check if namespace has any policies
kubectl get netpol -n <namespace>
```

### NetworkPolicy Debug

```bash
# Test with NetworkPolicy temporarily
# Default deny all ingress:
kubectl apply -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all
  namespace: default
spec:
  podSelector: {}
  policyTypes:
  - Ingress
EOF

# Test connectivity (should fail if policy works)
kubectl run test --image=busybox --rm -it --restart=Never -- wget -qO- --timeout=5 http://nginx

# Delete test policy
kubectl delete netpol deny-all
```

### Common NetworkPolicy Issues

| Issue | Symptom | Check |
|-------|---------|-------|
| Default deny blocking all | No traffic at all | Look for empty `podSelector: {}` with no ingress rules |
| Wrong podSelector | Policy doesn't apply | Verify labels match |
| Missing egress rules | Can't reach external | Check `policyTypes` includes Egress if needed |
| Namespace isolation | Cross-namespace failing | Check `namespaceSelector` in ingress rules |

### Debug NetworkPolicy

```yaml
# Policy that blocks traffic:
spec:
  podSelector:
    matchLabels:
      app: web
  policyTypes:
  - Ingress
  ingress: []          # Empty = deny all ingress

# Policy that allows traffic from specific pods:
spec:
  podSelector:
    matchLabels:
      app: web
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend    # Only frontend pods can connect
    ports:
    - port: 80
```

## Endpoint Debugging

### Understanding Endpoints

```bash
# Endpoints show which pod IPs back a service
kubectl get endpoints <service-name>
# NAME    ENDPOINTS                      AGE
# nginx   10.244.1.5:80,10.244.2.6:80   1h

# No endpoints = no pods matching selector
# Endpoints show <none> = pods not ready
```

### Endpoint Issues

```bash
# Check endpoints
kubectl get ep <service>
kubectl describe ep <service>

# Compare service selector to pod labels
kubectl get svc <service> -o yaml | grep -A 3 selector
kubectl get pods --show-labels | grep <label>

# Check pod readiness
kubectl get pods -o wide
# Pods must be Ready to appear in endpoints

# Check readinessProbe
kubectl describe pod <pod> | grep -A 10 Readiness
```

### EndpointSlices (Newer)

```bash
# EndpointSlices are the newer API
kubectl get endpointslices -l kubernetes.io/service-name=<service>

# Describe for details
kubectl describe endpointslice <name>
```

## Testing Connectivity

### From Inside Cluster

```bash
# Create test pod
kubectl run test --image=nicolaka/netshoot --rm -it --restart=Never -- bash

# Inside test pod:
# DNS test
nslookup nginx
nslookup nginx.default.svc.cluster.local

# HTTP test
curl http://nginx:80
wget -qO- http://nginx:80

# TCP test
nc -zv nginx 80
nc -zv 10.96.0.1 443    # API server

# Traceroute
traceroute nginx
```

### Common Test Commands

```bash
# Quick connectivity test
kubectl run test --image=busybox --rm -it --restart=Never -- wget -qO- --timeout=5 http://<service>:<port>

# DNS test
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service>

# TCP port test
kubectl run test --image=busybox --rm -it --restart=Never -- nc -zv <service> <port>

# With more tools (netshoot)
kubectl run test --image=nicolaka/netshoot --rm -it --restart=Never -- curl -v http://<service>:<port>
```

## kube-proxy Issues

### Check kube-proxy Status

```bash
# kube-proxy pods
kubectl get pods -n kube-system -l k8s-app=kube-proxy

# kube-proxy logs
kubectl logs -n kube-system -l k8s-app=kube-proxy

# kube-proxy mode (iptables or ipvs)
kubectl logs -n kube-system -l k8s-app=kube-proxy | grep "Using"

# On node: check iptables rules for a service
sudo iptables -t nat -L KUBE-SERVICES | grep <service-name>
```

### kube-proxy Modes

| Mode | How It Works | Debug |
|------|--------------|-------|
| **iptables** | Creates iptables rules | `iptables -t nat -L` |
| **ipvs** | Uses IPVS kernel module | `ipvsadm -L` |

## Interview Questions

**Q: A service is not reachable. Walk through your debugging process.**
> 1. Check service exists: `kubectl get svc`. 2. Check endpoints: `kubectl get ep` - empty means no matching pods. 3. Verify pod labels match service selector. 4. Check pod is running and ready. 5. Test DNS: `nslookup <service>`. 6. Check NetworkPolicies. 7. Test from inside cluster with curl/wget.

**Q: Endpoints show empty for a service. What's wrong?**
> Either no pods exist with matching labels, or pods exist but aren't Ready. Check: 1. Service selector labels match pod labels. 2. Pods are in Running state. 3. Pods pass readinessProbe (if defined).

**Q: How do you troubleshoot DNS issues in Kubernetes?**
> 1. Check CoreDNS pods are running in kube-system. 2. Check CoreDNS logs for errors. 3. Test resolution with `nslookup <service>` from a pod. 4. Check pod's `/etc/resolv.conf` points to kube-dns service IP. 5. Test with FQDN: `<service>.<namespace>.svc.cluster.local`.

**Q: A pod can't reach an external service. What do you check?**
> 1. Check if NetworkPolicy allows egress. 2. Verify DNS resolves external hostname. 3. Check if node can reach external service. 4. Verify no firewall blocking outbound traffic. 5. Check if pod uses correct DNS (external vs internal).

**Q: How do NetworkPolicies affect traffic?**
> NetworkPolicies are additive - if no policies exist, all traffic allowed. Once a policy selects a pod, only explicitly allowed traffic passes. Check both ingress and egress rules. An empty ingress rule `[]` denies all ingress.

**Q: What's the difference between port and targetPort in a Service?**
> `port` is what clients connect to (service port). `targetPort` is where the container listens. Example: Service port 80 maps to targetPort 8080 means clients connect to service:80, which forwards to container:8080.

## Quick Reference

```bash
# Service and endpoints
kubectl get svc,ep <service-name>
kubectl describe svc <service-name>

# DNS test
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service>

# Connectivity test
kubectl run test --image=busybox --rm -it --restart=Never -- wget -qO- http://<service>:<port>

# CoreDNS
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns

# NetworkPolicy
kubectl get netpol -A
kubectl describe netpol <name> -n <namespace>

# Debug from inside cluster
kubectl run debug --image=nicolaka/netshoot --rm -it -- bash
# Then: curl, nc, dig, tcpdump, etc.

# kube-proxy
kubectl get pods -n kube-system -l k8s-app=kube-proxy
kubectl logs -n kube-system -l k8s-app=kube-proxy
```
