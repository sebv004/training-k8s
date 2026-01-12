# Cluster Upgrades

## Core Concepts

### Version Skew Policy

Kubernetes components must stay within supported version differences.

| Component | Allowed Skew from kube-apiserver |
|-----------|----------------------------------|
| **kube-controller-manager** | Same minor version (N) |
| **kube-scheduler** | Same minor version (N) |
| **kubelet** | N-1 to N (one minor version behind allowed) |
| **kube-proxy** | Same as kubelet (N-1 to N) |
| **kubectl** | N-1 to N+1 (can be one ahead or behind) |

**Example:** If API server is 1.29:
- Controller manager/scheduler: must be 1.29
- kubelet/kube-proxy: can be 1.28 or 1.29
- kubectl: can be 1.28, 1.29, or 1.30

### Upgrade Order

**Always upgrade in this order:**

```
1. Control Plane (first)
   └── kube-apiserver
   └── kube-controller-manager
   └── kube-scheduler
   └── etcd (if upgrading)

2. Worker Nodes (after control plane)
   └── kubelet
   └── kube-proxy
```

**Why this order?**
- API server must be newest (kubelet can be older)
- Control plane components must all match
- Worker nodes can lag by one minor version

### Upgrade Strategy

**One minor version at a time:**
- 1.27 → 1.28 → 1.29 ✓
- 1.27 → 1.29 ✗ (skip not allowed)

## kubeadm Upgrade Process

### Pre-flight Checks

```bash
# Check current version
kubectl version
kubeadm version
kubelet --version

# Check available versions
apt update
apt-cache madison kubeadm    # Debian/Ubuntu
yum list --showduplicates kubeadm  # RHEL/CentOS

# Review upgrade plan
kubeadm upgrade plan
```

### Control Plane Upgrade

```bash
# Step 1: Upgrade kubeadm
apt-mark unhold kubeadm
apt-get update && apt-get install -y kubeadm=1.29.0-1.1
apt-mark hold kubeadm

# Step 2: Verify kubeadm version
kubeadm version

# Step 3: Review upgrade plan
kubeadm upgrade plan

# Step 4: Apply upgrade (first control plane node)
kubeadm upgrade apply v1.29.0

# For additional control plane nodes:
kubeadm upgrade node

# Step 5: Drain the control plane node
kubectl drain <cp-node> --ignore-daemonsets

# Step 6: Upgrade kubelet and kubectl
apt-mark unhold kubelet kubectl
apt-get update && apt-get install -y kubelet=1.29.0-1.1 kubectl=1.29.0-1.1
apt-mark hold kubelet kubectl

# Step 7: Restart kubelet
systemctl daemon-reload
systemctl restart kubelet

# Step 8: Uncordon the node
kubectl uncordon <cp-node>
```

### Worker Node Upgrade

```bash
# Step 1: Upgrade kubeadm on worker
apt-mark unhold kubeadm
apt-get update && apt-get install -y kubeadm=1.29.0-1.1
apt-mark hold kubeadm

# Step 2: Upgrade node configuration
kubeadm upgrade node

# Step 3: Drain the worker (run from control plane)
kubectl drain <worker-node> --ignore-daemonsets --delete-emptydir-data

# Step 4: Upgrade kubelet and kubectl
apt-mark unhold kubelet kubectl
apt-get update && apt-get install -y kubelet=1.29.0-1.1 kubectl=1.29.0-1.1
apt-mark hold kubelet kubectl

# Step 5: Restart kubelet
systemctl daemon-reload
systemctl restart kubelet

# Step 6: Uncordon the node (run from control plane)
kubectl uncordon <worker-node>
```

### Upgrade Order for Multi-Node Clusters

```
1. First control plane node:
   - kubeadm upgrade apply
   - kubelet + kubectl upgrade

2. Additional control plane nodes:
   - kubeadm upgrade node
   - kubelet + kubectl upgrade

3. Worker nodes (one at a time):
   - kubeadm upgrade node
   - kubelet + kubectl upgrade
```

## Draining Nodes

```bash
# Basic drain
kubectl drain <node> --ignore-daemonsets

# With force (deletes pods not managed by controllers)
kubectl drain <node> --ignore-daemonsets --force

# Delete emptyDir data
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data

# Full drain command
kubectl drain <node> \
  --ignore-daemonsets \
  --delete-emptydir-data \
  --force \
  --grace-period=30
```

**What drain does:**
1. Marks node as unschedulable (cordon)
2. Evicts all pods (respecting PodDisruptionBudgets)
3. Waits for pods to terminate

**What drain doesn't evict:**
- DaemonSet pods (use `--ignore-daemonsets`)
- Pods with local storage (use `--delete-emptydir-data`)
- Pods without controllers (use `--force`)

## Essential Commands

```bash
# Version checks
kubectl version --short
kubeadm version
kubelet --version

# Upgrade planning
kubeadm upgrade plan

# Control plane upgrade
kubeadm upgrade apply v1.29.0          # First CP node
kubeadm upgrade node                    # Additional nodes

# Node maintenance
kubectl cordon <node>                   # Mark unschedulable
kubectl uncordon <node>                 # Mark schedulable
kubectl drain <node> --ignore-daemonsets

# Package management (Debian/Ubuntu)
apt-mark hold kubeadm kubelet kubectl   # Prevent auto-upgrade
apt-mark unhold kubeadm kubelet kubectl # Allow upgrade
apt-cache madison kubeadm               # List versions

# Service management
systemctl daemon-reload
systemctl restart kubelet
systemctl status kubelet

# Verification
kubectl get nodes
kubectl get pods -n kube-system
```

## Interview Questions

**Q: What is the correct order for upgrading a Kubernetes cluster?**
> Upgrade control plane components first (API server, controller manager, scheduler), then upgrade worker nodes. For multi-control-plane clusters, upgrade one control plane node at a time, starting with the primary.

**Q: What is the version skew policy?**
> Components must stay within supported version ranges relative to kube-apiserver. kubelet can be one minor version behind (N-1), while controller-manager and scheduler must match the API server version. kubectl can be N-1 to N+1.

**Q: Can you skip minor versions during upgrade?**
> No. You must upgrade one minor version at a time (1.27→1.28→1.29). Skipping versions is not supported.

**Q: What does `kubectl drain` do?**
> Drain marks the node as unschedulable (cordon) and evicts all pods from the node. It respects PodDisruptionBudgets. DaemonSet pods, pods with local storage, and pods without controllers need special flags.

**Q: What's the difference between `kubeadm upgrade apply` and `kubeadm upgrade node`?**
> `kubeadm upgrade apply` is used on the first control plane node and upgrades the control plane components. `kubeadm upgrade node` is used on additional control plane nodes and worker nodes.

**Q: How do you prevent packages from auto-upgrading?**
> Use `apt-mark hold` on Debian/Ubuntu or equivalent package manager commands. This prevents kubeadm, kubelet, and kubectl from being upgraded automatically.

**Q: What should you do before upgrading a cluster?**
> 1) Back up etcd, 2) Review release notes for breaking changes, 3) Run `kubeadm upgrade plan` to see the upgrade path, 4) Ensure you have enough cluster capacity to handle drained nodes.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Skipping minor versions | Always upgrade one minor version at a time |
| Upgrading workers before control plane | Control plane must be upgraded first |
| Forgetting `--ignore-daemonsets` on drain | DaemonSet pods can't be evicted normally |
| Not running `systemctl daemon-reload` | Required after upgrading kubelet package |
| Upgrading all nodes at once | Upgrade one node at a time for availability |
| Forgetting to uncordon after upgrade | Node stays unschedulable until uncordoned |
| Not checking version after upgrade | Verify with `kubectl get nodes` |
| Ignoring PodDisruptionBudgets | Drain respects PDBs; may block if not enough replicas |

## Upgrade Verification

```bash
# Check all nodes are upgraded
kubectl get nodes -o wide

# Verify control plane components
kubectl get pods -n kube-system | grep -E "apiserver|controller|scheduler|etcd"

# Check component versions
kubectl version
kubeadm version
kubelet --version

# Verify cluster is healthy
kubectl get cs                          # Component status (deprecated)
kubectl get pods --all-namespaces       # All pods running
kubectl cluster-info
```

## Rollback Considerations

**kubeadm does not support downgrade.** If upgrade fails:

1. **Restore from etcd backup** (if control plane is broken)
2. **Restore node from backup** (if available)
3. **Rebuild nodes** with previous version

**Prevention is key:**
- Always test upgrades in non-production first
- Back up etcd before every upgrade
- Upgrade one node at a time
- Keep the previous version packages available

## Upgrade Checklist

```
Pre-upgrade:
[ ] Back up etcd
[ ] Review release notes
[ ] Run kubeadm upgrade plan
[ ] Check cluster has spare capacity
[ ] Notify stakeholders

Control Plane (each node):
[ ] Upgrade kubeadm
[ ] kubeadm upgrade apply/node
[ ] Drain node
[ ] Upgrade kubelet and kubectl
[ ] Restart kubelet
[ ] Uncordon node
[ ] Verify node is Ready

Worker Nodes (each node):
[ ] Upgrade kubeadm
[ ] kubeadm upgrade node
[ ] Drain node
[ ] Upgrade kubelet and kubectl
[ ] Restart kubelet
[ ] Uncordon node
[ ] Verify node is Ready

Post-upgrade:
[ ] Verify all nodes are Ready
[ ] Check all pods are running
[ ] Run application tests
[ ] Monitor for issues
```

## YAML Reference

### PodDisruptionBudget (Protects During Drain)

```yaml
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: my-app-pdb
spec:
  minAvailable: 2          # OR maxUnavailable: 1
  selector:
    matchLabels:
      app: my-app
```

**PDB considerations during upgrade:**
- Drain respects PDBs and won't evict if it would violate the budget
- May need to temporarily adjust PDB for maintenance
- Use `--disable-eviction` to bypass (not recommended)
