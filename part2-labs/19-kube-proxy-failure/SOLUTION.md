# Solution: Lab 19 - kube-proxy Failure (Service Routing Broken)

## Root Cause

The kube-proxy DaemonSet was deleted from the cluster. Without kube-proxy running, iptables rules for Services are not maintained, causing ClusterIP-based service routing to fail.

## Why This Matters

**kube-proxy** is the component that implements Kubernetes Services:

- Runs as a DaemonSet (one pod per node)
- Watches the API server for Service and Endpoint changes
- Programs iptables (or IPVS) rules on each node
- These rules redirect traffic from Service ClusterIPs to actual pod IPs

When kube-proxy is gone:
- Existing iptables rules remain (temporarily)
- No new rules are created for new Services
- Rules become stale as pods are rescheduled
- Eventually, ClusterIP routing breaks completely

## Diagnosis Steps

### 1. Test service connectivity

```bash
# Get service ClusterIP
kubectl get svc backend-svc -n lab-19

# Test from debug pod
kubectl exec debug-pod -n lab-19 -- curl --connect-timeout 5 http://<ClusterIP>
```

Output: Connection times out.

### 2. Verify pod-to-pod connectivity works

```bash
# Get a backend pod IP
kubectl get pods -n lab-19 -l app=backend -o wide

# Curl the pod directly (should work)
kubectl exec debug-pod -n lab-19 -- curl --connect-timeout 5 http://<POD-IP>
```

This works! So networking is fine; the problem is service routing specifically.

### 3. Check kube-system pods

```bash
kubectl get pods -n kube-system
```

Notice that kube-proxy pods are missing:
```
NAME                                         READY   STATUS    RESTARTS   AGE
coredns-...                                  1/1     Running   0          1h
etcd-kind-control-plane                      1/1     Running   0          1h
kindnet-...                                  1/1     Running   0          1h
kube-apiserver-kind-control-plane            1/1     Running   0          1h
kube-controller-manager-kind-control-plane   1/1     Running   0          1h
kube-scheduler-kind-control-plane            1/1     Running   0          1h
```

**No kube-proxy!**

### 4. Check DaemonSets

```bash
kubectl get daemonsets -n kube-system
```

Output:
```
NAME      DESIRED   CURRENT   READY   UP-TO-DATE   AVAILABLE   NODE SELECTOR   AGE
kindnet   2         2         2       2            2           <none>          1h
```

**kube-proxy DaemonSet is missing!**

### 5. Check iptables rules (optional deep dive)

```bash
docker exec kind-worker iptables -t nat -L KUBE-SERVICES 2>/dev/null | head -20
```

You may still see some rules, but they're stale and not being updated.

## Fix

### Restore kube-proxy DaemonSet

The setup script created a backup file. Apply it:

```bash
kubectl apply -f /home/sebv/work/training-k8s/part2-labs/19-kube-proxy-failure/kube-proxy-backup.yaml
```

### Verify kube-proxy is running

```bash
kubectl get pods -n kube-system -l k8s-app=kube-proxy
```

Should show pods running on each node:
```
NAME               READY   STATUS    RESTARTS   AGE
kube-proxy-xxxxx   1/1     Running   0          30s
kube-proxy-yyyyy   1/1     Running   0          30s
```

### Wait for iptables rules to be created

```bash
# Wait a few seconds, then test
kubectl exec debug-pod -n lab-19 -- curl --connect-timeout 5 http://<ClusterIP>
```

Now it works!

## Key Concepts

### How Services Work

1. **Service created** -> API server stores the Service object
2. **kube-proxy watches** -> detects new Service
3. **kube-proxy programs iptables** -> creates NAT rules on each node
4. **Traffic arrives at ClusterIP** -> iptables DNAT to pod IP
5. **Response returns** -> iptables SNAT back to original source

### Service Types

| Type | Description | kube-proxy involvement |
|------|-------------|----------------------|
| ClusterIP | Internal cluster IP | iptables NAT rules |
| NodePort | External port on each node | ClusterIP + nodePort rules |
| LoadBalancer | External load balancer | NodePort + cloud integration |

### kube-proxy Modes

kube-proxy can operate in different modes:

1. **iptables mode** (default): Uses iptables NAT rules
   - Efficient for small/medium clusters
   - Rules per service/endpoint

2. **IPVS mode**: Uses Linux IPVS for load balancing
   - Better performance for large clusters (1000+ services)
   - More load balancing algorithms

3. **userspace mode** (legacy): Routes through kube-proxy process
   - Slow, not recommended

### Debugging iptables Rules

```bash
# View service NAT rules
docker exec kind-worker iptables -t nat -L KUBE-SERVICES -n

# View specific service chain
docker exec kind-worker iptables -t nat -L KUBE-SVC-XXXXX -n

# Count rules
docker exec kind-worker iptables -t nat -L -n | wc -l
```

### DaemonSet Management

```bash
# List DaemonSets
kubectl get daemonsets -n kube-system

# Describe DaemonSet
kubectl describe daemonset kube-proxy -n kube-system

# View DaemonSet YAML
kubectl get daemonset kube-proxy -n kube-system -o yaml

# Delete DaemonSet (careful!)
kubectl delete daemonset kube-proxy -n kube-system

# Recreate from YAML
kubectl apply -f kube-proxy.yaml
```

## Key Interview Points

1. **kube-proxy** implements Services by programming iptables/IPVS rules
2. **DaemonSets** ensure one pod runs on each node (like kube-proxy)
3. **ClusterIP** is a virtual IP - no actual interface has this IP
4. **Pod-to-pod works without kube-proxy** - it only handles Service routing
5. **DNS still resolves** to ClusterIP even without kube-proxy
6. **iptables rules persist** after kube-proxy deletion (but become stale)
7. In production, **monitor kube-proxy** health - it's critical for service discovery

## Alternative Fixes

### If backup file is lost

For kind clusters, you can reinstall kube-proxy:

```bash
# Export from a working kind cluster
kubectl get daemonset kube-proxy -n kube-system -o yaml > kube-proxy.yaml

# Or use kubeadm (if available inside the node)
docker exec kind-control-plane kubeadm init phase addon kube-proxy --kubeconfig /etc/kubernetes/admin.conf
```

### For kubeadm clusters

```bash
# Reinstall kube-proxy addon
kubeadm init phase addon kube-proxy --kubeconfig /etc/kubernetes/admin.conf
```

## Production Considerations

- **Never delete kube-proxy** without a plan to restore it
- **Back up DaemonSet definitions** before making changes
- **Monitor kube-proxy** pods and their logs
- **Use IPVS mode** for large clusters (better performance)
- **Consider CNI alternatives** - some CNIs (like Cilium) can replace kube-proxy entirely

## Verification

```bash
./verify.sh
```

Expected: Lab 19 PASSED!
