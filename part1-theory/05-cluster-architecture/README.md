# Cluster Architecture Domain

## Overview

The Cluster Architecture, Installation & Configuration domain covers **25% of the CKA exam**. This is the largest weighted domain and encompasses control plane components, etcd operations, worker nodes, cluster upgrades, high availability, and Custom Resource Definitions.

## Topics

| Topic | Key Focus |
|-------|-----------|
| [Control Plane](control-plane.md) | kube-apiserver, kube-scheduler, kube-controller-manager |
| [etcd](etcd.md) | Backup, restore, snapshots, cluster health |
| [Worker Nodes](worker-nodes.md) | kubelet, kube-proxy, container runtime, node conditions |
| [Cluster Upgrades](cluster-upgrades.md) | kubeadm upgrade process, version skew, draining nodes |
| [kubeadm](kubeadm.md) | Cluster init, node join, tokens, reset, configuration |
| [High Availability](high-availability.md) | Stacked vs external etcd, multi-master setup |
| [CRDs](crds.md) | Custom Resource Definitions, custom controllers |

## Exam Relevance

- **etcd backup/restore is critical** - expect hands-on questions
- Control plane component architecture is frequently tested
- Cluster upgrade process and version skew policy appear regularly
- Understanding node components helps with troubleshooting questions

## Study Tips

1. **Master etcd operations first** - backup and restore commands must be memorized
2. Know which components run on control plane vs worker nodes
3. Understand the version skew policy for upgrades (N-1 for kubelet, N-2 for kubectl)
4. Practice kubeadm upgrade workflow on a test cluster
5. Know the static pod manifest locations (`/etc/kubernetes/manifests/`)
6. Understand stacked vs external etcd topologies for HA
7. Know kubeadm init/join commands and token management for cluster bootstrap

## Quick Reference Commands

```bash
# Check component status
kubectl get componentstatuses            # Deprecated but may still appear
kubectl get nodes
kubectl get pods -n kube-system

# etcd backup (critical)
ETCDCTL_API=3 etcdctl snapshot save /backup/etcd-snapshot.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Cluster upgrade check
kubeadm upgrade plan
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data

# kubeadm operations
kubeadm token create --print-join-command   # Get join command
kubeadm config images pull                  # Pre-pull images
kubeadm certs check-expiration              # Check cert expiry

# Node status
kubectl describe node <node-name>
kubectl get nodes -o wide
```

## Common Interview Topics

- How does kube-apiserver communicate with other components?
- What happens if etcd is unavailable?
- Explain the kubelet's role on worker nodes
- Walk through a cluster upgrade process
- What's the difference between stacked and external etcd?
- When would you create a Custom Resource Definition?
