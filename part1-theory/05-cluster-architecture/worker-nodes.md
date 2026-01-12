# Worker Nodes

## Core Concepts

### Worker Node Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        Worker Node                          │
│                                                             │
│  ┌─────────────┐   ┌─────────────┐   ┌──────────────────┐  │
│  │   kubelet   │   │ kube-proxy  │   │ Container Runtime │  │
│  │             │   │             │   │   (containerd)    │  │
│  └──────┬──────┘   └──────┬──────┘   └────────┬─────────┘  │
│         │                 │                    │            │
│         └─────────────────┼────────────────────┘            │
│                           │                                 │
│                    ┌──────┴──────┐                         │
│                    │    Pods     │                         │
│                    └─────────────┘                         │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
                    Control Plane (API Server)
```

### kubelet

The primary node agent that runs on every node.

| Aspect | Details |
|--------|---------|
| **Role** | Manages pods and containers on the node |
| **Communication** | Talks to API server, receives PodSpecs |
| **Health Checks** | Runs liveness and readiness probes |
| **Reporting** | Reports node and pod status to API server |
| **Static Pods** | Manages pods from local manifest files |

**kubelet responsibilities:**
1. Register node with API server
2. Watch for pods scheduled to this node
3. Start containers via container runtime (CRI)
4. Execute probes (liveness, readiness, startup)
5. Report node conditions and pod status
6. Mount volumes
7. Run static pods from `/etc/kubernetes/manifests/`

**Configuration:**
```bash
# View kubelet config
cat /var/lib/kubelet/config.yaml

# kubelet service
systemctl status kubelet
journalctl -u kubelet -f

# Key flags
--kubeconfig=/etc/kubernetes/kubelet.conf
--config=/var/lib/kubelet/config.yaml
--container-runtime-endpoint=unix:///run/containerd/containerd.sock
--pod-manifest-path=/etc/kubernetes/manifests
```

### kube-proxy

Maintains network rules for pod-to-service communication.

| Aspect | Details |
|--------|---------|
| **Role** | Implements Services by managing network rules |
| **Modes** | iptables (default), IPVS, userspace (deprecated) |
| **Deployment** | Runs as DaemonSet on all nodes |
| **Watches** | Endpoints and Services via API server |

**How kube-proxy works:**
1. Watches Services and Endpoints from API server
2. Creates iptables/IPVS rules for each Service
3. Routes traffic from Service ClusterIP to pod IPs
4. Handles load balancing across pods

**iptables vs IPVS:**

| Feature | iptables | IPVS |
|---------|----------|------|
| Performance | O(n) rule matching | O(1) hash lookup |
| Scale | ~5000 services max | 10000+ services |
| Load Balancing | Random | Round-robin, weighted, etc. |
| Use Case | Default, most clusters | Large-scale clusters |

**View kube-proxy configuration:**
```bash
# kube-proxy runs as DaemonSet
kubectl get ds kube-proxy -n kube-system
kubectl get cm kube-proxy -n kube-system -o yaml

# Check iptables rules created by kube-proxy
iptables -t nat -L KUBE-SERVICES -n
```

### Container Runtime

Responsible for pulling images and running containers.

| Runtime | Interface | Notes |
|---------|-----------|-------|
| **containerd** | CRI | Default for kubeadm, most common |
| **CRI-O** | CRI | Kubernetes-focused, used by OpenShift |
| **Docker** | dockershim (removed) | Deprecated in 1.24, use containerd |

**Container Runtime Interface (CRI):**
```
kubelet ──► CRI ──► containerd/CRI-O ──► runc ──► Container
```

**containerd commands (crictl):**
```bash
# List containers
crictl ps

# List pods
crictl pods

# View container logs
crictl logs <container-id>

# Inspect container
crictl inspect <container-id>

# Pull image
crictl pull nginx:latest

# View images
crictl images
```

## Node Registration

When a node joins the cluster:

1. kubelet starts with `--kubeconfig` pointing to API server
2. kubelet authenticates using bootstrap token or certificate
3. kubelet registers node with API server
4. Node object created with:
   - Capacity (CPU, memory, pods)
   - Allocatable (capacity minus reserved)
   - Conditions (Ready, MemoryPressure, etc.)
   - Node info (OS, architecture, runtime)

**Node registration command (kubeadm):**
```bash
kubeadm join <control-plane>:6443 --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

## Node Conditions

| Condition | Meaning |
|-----------|---------|
| **Ready** | Node is healthy and accepting pods |
| **MemoryPressure** | Node memory is low |
| **DiskPressure** | Node disk capacity is low |
| **PIDPressure** | Too many processes on node |
| **NetworkUnavailable** | Node network is not configured correctly |

**Check node conditions:**
```bash
kubectl describe node <node-name> | grep -A5 "Conditions:"

# JSON output
kubectl get node <node-name> -o jsonpath='{.status.conditions}' | jq
```

**What happens when Ready=False:**
1. Node controller marks node as unhealthy
2. After `--pod-eviction-timeout` (default 5m), pods are evicted
3. New pods are not scheduled to this node
4. Existing pods may be rescheduled elsewhere

## Essential Commands

```bash
# Node management
kubectl get nodes
kubectl get nodes -o wide                    # More details
kubectl describe node <node>
kubectl cordon <node>                        # Mark unschedulable
kubectl uncordon <node>                      # Mark schedulable
kubectl drain <node> --ignore-daemonsets     # Evict pods
kubectl taint nodes <node> key=value:NoSchedule

# kubelet
systemctl status kubelet
systemctl restart kubelet
journalctl -u kubelet -f
cat /var/lib/kubelet/config.yaml

# kube-proxy
kubectl get ds kube-proxy -n kube-system
kubectl logs -n kube-system -l k8s-app=kube-proxy

# Container runtime (containerd)
crictl ps
crictl pods
crictl logs <container-id>
systemctl status containerd

# Node resources
kubectl top nodes                            # Requires metrics-server
kubectl describe node <node> | grep -A5 "Allocated resources"
```

## Interview Questions

**Q: What are the three main components on a worker node?**
> kubelet (manages pods), kube-proxy (manages network rules for Services), and container runtime (runs containers, typically containerd).

**Q: What does the kubelet do?**
> The kubelet is the primary node agent. It registers the node with the cluster, watches for pods scheduled to its node, starts containers via the container runtime, runs health probes, and reports status back to the API server.

**Q: What happens if kubelet stops on a node?**
> Existing containers keep running, but no new pods can be started, health checks stop, and the node status is not updated. After node-monitor-grace-period (40s), the node is marked NotReady. After pod-eviction-timeout (5m), pods are evicted to other nodes.

**Q: How does kube-proxy implement Services?**
> kube-proxy watches Services and Endpoints from the API server and creates iptables (or IPVS) rules to route traffic from Service ClusterIPs to the actual pod IPs. It handles load balancing across pods.

**Q: What's the difference between iptables and IPVS mode?**
> iptables uses linear rule matching (O(n)) and is suitable for clusters with up to ~5000 services. IPVS uses hash-based lookups (O(1)), scales to 10000+ services, and offers more load balancing algorithms.

**Q: What are node conditions?**
> Node conditions report the health status of a node: Ready (healthy), MemoryPressure, DiskPressure, PIDPressure, and NetworkUnavailable. When Ready is False, pods may be evicted after the eviction timeout.

**Q: What container runtime does Kubernetes use?**
> Kubernetes uses any CRI-compatible runtime. containerd is the default for kubeadm clusters. Docker (via dockershim) was deprecated in 1.20 and removed in 1.24.

**Q: What are static pods?**
> Pods managed directly by the kubelet from manifest files in `/etc/kubernetes/manifests/` (or configured path). They're not managed by the API server. Used for control plane components in kubeadm clusters.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Confusing kubelet restart with node restart | `systemctl restart kubelet` only restarts the agent, not the node |
| Using docker commands on modern clusters | Use `crictl` for containerd-based clusters |
| Forgetting --ignore-daemonsets on drain | DaemonSet pods can't be evicted, add this flag |
| Not checking kubelet logs for issues | `journalctl -u kubelet -f` is essential for debugging |
| Expecting kube-proxy pod on control plane | kube-proxy DaemonSet runs on all nodes including control plane |
| Editing kube-proxy ConfigMap without restart | Pods need restart to pick up changes |

## Troubleshooting

### Node Not Ready

```bash
# Check kubelet status
systemctl status kubelet
journalctl -u kubelet -f

# Check container runtime
systemctl status containerd
crictl ps

# Check node conditions
kubectl describe node <node> | grep -A10 Conditions

# Check for certificate issues
ls -la /etc/kubernetes/kubelet.conf
openssl x509 -in /var/lib/kubelet/pki/kubelet-client-current.pem -text -noout
```

### Pod Not Starting

```bash
# Check kubelet logs
journalctl -u kubelet | grep <pod-name>

# Check container runtime
crictl ps -a | grep <pod-name>
crictl logs <container-id>

# Check events
kubectl describe pod <pod> -n <namespace>
```

### Network Issues

```bash
# Check kube-proxy
kubectl get pods -n kube-system -l k8s-app=kube-proxy
kubectl logs -n kube-system -l k8s-app=kube-proxy

# Check iptables rules
iptables -t nat -L KUBE-SERVICES -n
iptables -t nat -L KUBE-SVC-* -n

# Check CNI
ls /etc/cni/net.d/
cat /etc/cni/net.d/*.conf
```

## Node Configuration Files

```bash
# kubelet configuration
/var/lib/kubelet/config.yaml          # kubelet config
/etc/kubernetes/kubelet.conf          # kubeconfig for API server auth
/var/lib/kubelet/kubeadm-flags.env    # Additional kubelet flags

# Container runtime
/etc/containerd/config.toml           # containerd config
/run/containerd/containerd.sock       # containerd socket

# Static pod manifests (control plane only)
/etc/kubernetes/manifests/

# CNI configuration
/etc/cni/net.d/                       # CNI plugin configs
/opt/cni/bin/                         # CNI binaries
```

## Node Maintenance Workflow

```bash
# 1. Cordon node (prevent new scheduling)
kubectl cordon <node>

# 2. Drain existing pods
kubectl drain <node> \
  --ignore-daemonsets \
  --delete-emptydir-data \
  --force                              # For pods without controllers

# 3. Perform maintenance
# ... (upgrade, reboot, etc.)

# 4. Uncordon node
kubectl uncordon <node>

# Verify
kubectl get nodes
kubectl get pods -o wide | grep <node>
```
