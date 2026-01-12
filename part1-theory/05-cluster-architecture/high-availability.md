# High Availability

## Core Concepts

### Why HA?

Single control plane = single point of failure. HA provides:
- **Fault tolerance** - cluster survives node failures
- **No downtime** - maintenance without service interruption
- **Load distribution** - spread API server load

### HA Components

| Component | HA Requirement |
|-----------|----------------|
| **kube-apiserver** | Multiple instances behind load balancer |
| **etcd** | 3 or 5 member cluster (odd number for quorum) |
| **kube-scheduler** | Leader election (only one active) |
| **kube-controller-manager** | Leader election (only one active) |

## Topology Options

### Stacked etcd (Simpler)

```
┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│   Control Plane │  │   Control Plane │  │   Control Plane │
│     Node 1      │  │     Node 2      │  │     Node 3      │
│                 │  │                 │  │                 │
│ ┌─────────────┐ │  │ ┌─────────────┐ │  │ ┌─────────────┐ │
│ │ API Server  │ │  │ │ API Server  │ │  │ │ API Server  │ │
│ │ Controller  │ │  │ │ Controller  │ │  │ │ Controller  │ │
│ │ Scheduler   │ │  │ │ Scheduler   │ │  │ │ Scheduler   │ │
│ │ etcd        │ │  │ │ etcd        │ │  │ │ etcd        │ │
│ └─────────────┘ │  │ └─────────────┘ │  │ └─────────────┘ │
└────────┬────────┘  └────────┬────────┘  └────────┬────────┘
         │                    │                    │
         └────────────────────┼────────────────────┘
                              │
                    ┌─────────┴─────────┐
                    │   Load Balancer   │
                    └─────────┬─────────┘
                              │
                    kubectl, worker nodes
```

**Characteristics:**
- etcd runs on same nodes as control plane
- Fewer machines required (3 minimum)
- Simpler setup and management
- Risk: losing a node loses both control plane and etcd member

### External etcd (More Resilient)

```
Control Plane Nodes              etcd Cluster
┌───────────────┐               ┌───────────────┐
│ API Server    │               │    etcd 1     │
│ Controller    │◄─────────────►│               │
│ Scheduler     │               └───────────────┘
└───────────────┘
                                ┌───────────────┐
┌───────────────┐               │    etcd 2     │
│ API Server    │◄─────────────►│               │
│ Controller    │               └───────────────┘
│ Scheduler     │
└───────────────┘               ┌───────────────┐
                                │    etcd 3     │
┌───────────────┐◄─────────────►│               │
│ API Server    │               └───────────────┘
│ Controller    │
│ Scheduler     │
└───────────────┘

         │
         ▼
   Load Balancer
```

**Characteristics:**
- etcd runs on dedicated machines
- 6 machines minimum (3 control plane + 3 etcd)
- etcd can be scaled independently
- More resilient: control plane failure doesn't affect etcd
- More complex setup

### Comparison

| Aspect | Stacked etcd | External etcd |
|--------|--------------|---------------|
| Machines | 3 minimum | 6 minimum |
| Complexity | Simpler | More complex |
| Failure Impact | Higher (node = CP + etcd) | Lower (independent) |
| Resource Usage | Shared | Dedicated for etcd |
| Scaling | Coupled | Independent |
| Use Case | Smaller clusters | Production, large clusters |

## Load Balancer Requirements

The load balancer sits in front of API servers.

**Requirements:**
- TCP load balancing to port 6443 (API server)
- Health checks for backend availability
- Can be hardware LB, cloud LB, or software (HAProxy, nginx)

**Simple HAProxy config:**
```
frontend k8s-api
    bind *:6443
    mode tcp
    default_backend k8s-api-backend

backend k8s-api-backend
    mode tcp
    balance roundrobin
    option tcp-check
    server cp1 192.168.1.10:6443 check
    server cp2 192.168.1.11:6443 check
    server cp3 192.168.1.12:6443 check
```

**Cloud load balancers:**
- AWS: Network Load Balancer (NLB)
- GCP: Internal TCP/UDP Load Balancer
- Azure: Azure Load Balancer

## etcd Quorum

etcd requires a **majority (quorum)** of members to be available.

| Cluster Size | Quorum | Tolerated Failures |
|--------------|--------|-------------------|
| 1 | 1 | 0 |
| 2 | 2 | 0 (worse than 1!) |
| 3 | 2 | 1 |
| 5 | 3 | 2 |
| 7 | 4 | 3 |

**Why odd numbers?**
- 3 nodes: quorum = 2, tolerates 1 failure
- 4 nodes: quorum = 3, still tolerates only 1 failure
- Extra node adds cost without improving fault tolerance

## Leader Election

Controller manager and scheduler use leader election.

```bash
# Check current leaders
kubectl get endpoints -n kube-system kube-controller-manager -o yaml
kubectl get endpoints -n kube-system kube-scheduler -o yaml

# Or using leases (newer method)
kubectl get lease -n kube-system
```

**How it works:**
1. Components compete for a lock (endpoint or lease)
2. Winner becomes leader and performs work
3. Leader renews lock periodically
4. If leader fails, another takes over

**Key flags:**
```bash
--leader-elect=true                    # Enable leader election
--leader-elect-lease-duration=15s      # Lock duration
--leader-elect-renew-deadline=10s      # Renew before expiry
--leader-elect-retry-period=2s         # Retry interval
```

## Multi-Master Setup with kubeadm

### Initialize First Control Plane

```bash
kubeadm init \
  --control-plane-endpoint "LOAD_BALANCER_DNS:6443" \
  --upload-certs \
  --pod-network-cidr=10.244.0.0/16
```

**`--control-plane-endpoint`** is critical - all nodes use this address.

### Join Additional Control Plane Nodes

```bash
kubeadm join LOAD_BALANCER_DNS:6443 \
  --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash> \
  --control-plane \
  --certificate-key <key>
```

### Join Worker Nodes

```bash
kubeadm join LOAD_BALANCER_DNS:6443 \
  --token <token> \
  --discovery-token-ca-cert-hash sha256:<hash>
```

## Essential Commands

```bash
# Check control plane pods
kubectl get pods -n kube-system | grep -E "apiserver|controller|scheduler|etcd"

# Check etcd cluster health
ETCDCTL_API=3 etcdctl member list \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Check leader election
kubectl get lease -n kube-system

# Verify HA setup
kubectl get nodes
kubectl get endpoints kubernetes    # Should list all API servers

# Check etcd endpoints
kubectl get endpoints -n kube-system etcd
```

## Interview Questions

**Q: What's the difference between stacked and external etcd topologies?**
> Stacked etcd runs etcd on the same nodes as control plane components (3 nodes minimum). External etcd runs etcd on dedicated nodes (6 nodes minimum). External is more resilient because control plane and etcd failures are independent.

**Q: Why should etcd clusters have an odd number of members?**
> etcd requires a quorum (majority) to function. With 3 nodes, quorum is 2, tolerating 1 failure. With 4 nodes, quorum is 3, still tolerating only 1 failure. Odd numbers maximize fault tolerance per node.

**Q: What happens if the API server load balancer fails?**
> External clients (kubectl, workers) can't reach the cluster. If workers have cached API server endpoints, they may continue for a while. The cluster itself keeps running, but it's not accessible.

**Q: How do controller-manager and scheduler achieve HA?**
> They use leader election. Multiple instances run, but only one (the leader) performs work. If the leader fails, another instance acquires the lock and becomes leader.

**Q: What is the control-plane-endpoint in kubeadm?**
> It's the stable address (usually load balancer) that all nodes use to reach the API server. This must be set during `kubeadm init` for HA clusters and cannot be easily changed later.

**Q: How many control plane nodes are recommended for production?**
> Minimum 3 for HA. This provides quorum for etcd (in stacked mode) and redundancy for API server, scheduler, and controller manager.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Even number of etcd members | Always use odd numbers (3, 5, 7) |
| No load balancer for HA | Required for API server HA |
| Using node IP as control-plane-endpoint | Use load balancer DNS/IP for HA |
| Forgetting --upload-certs | Required for joining additional control planes |
| Not configuring health checks on LB | LB should only route to healthy API servers |
| Mixing stacked and external etcd | Choose one topology |
| Trying to add HA to existing single-node | Complex; better to rebuild |

## HA Architecture Checklist

```
Load Balancer:
[ ] TCP load balancing on port 6443
[ ] Health checks configured
[ ] All API server IPs registered
[ ] DNS name points to load balancer

Control Plane Nodes (3+):
[ ] Each has API server, controller, scheduler
[ ] etcd running (stacked) or connected (external)
[ ] Same Kubernetes version
[ ] Connected to same network

etcd:
[ ] Odd number of members (3 or 5)
[ ] Quorum can be maintained with 1 failure
[ ] Backups configured
[ ] Health monitoring in place

Certificates:
[ ] Shared CA across all nodes
[ ] API server certs include load balancer IP/DNS
[ ] etcd peer communication secured
```

## Troubleshooting HA

### API Server Unreachable

```bash
# Check load balancer
curl -k https://LOAD_BALANCER:6443/healthz

# Check individual API servers
curl -k https://CP1:6443/healthz
curl -k https://CP2:6443/healthz
curl -k https://CP3:6443/healthz

# Verify LB backend health
# (depends on LB type)
```

### etcd Cluster Issues

```bash
# Check member status
etcdctl member list
etcdctl endpoint health
etcdctl endpoint status

# Check for quorum
# If less than majority responding, cluster is unavailable
```

### Leader Election Issues

```bash
# Check leases
kubectl get lease -n kube-system -o wide

# Check controller-manager logs
kubectl logs -n kube-system kube-controller-manager-<node>

# Look for leader election messages
kubectl logs -n kube-system kube-controller-manager-<node> | grep leader
```
