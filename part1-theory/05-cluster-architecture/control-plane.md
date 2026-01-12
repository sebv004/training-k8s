# Control Plane Components

## Core Concepts

### Architecture Overview

```
                    ┌─────────────────────────────────────────────┐
                    │              Control Plane Node              │
                    │                                              │
   kubectl ─────────┼──► kube-apiserver ◄──► etcd                 │
                    │         │                                    │
                    │         ├──► kube-scheduler                  │
                    │         │                                    │
                    │         └──► kube-controller-manager         │
                    │                                              │
                    │         (cloud-controller-manager - if cloud)│
                    └─────────────────────────────────────────────┘
                                       │
                    ┌──────────────────┴──────────────────┐
                    ▼                                      ▼
              Worker Node 1                          Worker Node 2
```

All components communicate **through** the API server. No direct component-to-component communication.

### kube-apiserver

The central hub of the Kubernetes control plane.

| Aspect | Details |
|--------|---------|
| **Role** | Frontend to the cluster, all components talk through it |
| **Authentication** | Validates user/service account identity |
| **Authorization** | RBAC, ABAC, Node, Webhook modes |
| **Admission Control** | Validates and mutates requests |
| **Storage** | Only component that talks to etcd |

**Key flags:**
```bash
--advertise-address=<IP>           # IP to advertise to cluster members
--allow-privileged=true            # Allow privileged containers
--authorization-mode=Node,RBAC     # Authorization modes
--enable-admission-plugins=...      # Enabled admission controllers
--etcd-servers=https://...         # etcd endpoints
--service-cluster-ip-range=...     # Service IP CIDR
```

**Static pod location:** `/etc/kubernetes/manifests/kube-apiserver.yaml`

### kube-scheduler

Assigns pods to nodes based on constraints and resource availability.

| Aspect | Details |
|--------|---------|
| **Role** | Watches for unscheduled pods, assigns them to nodes |
| **Filtering** | Eliminates nodes that don't meet requirements |
| **Scoring** | Ranks remaining nodes, selects highest score |
| **Constraints** | nodeSelector, affinity, taints/tolerations, resources |

**Scheduling flow:**
1. Pod created with `nodeName: ""` (unscheduled)
2. Scheduler watches API server for unscheduled pods
3. Filters nodes (resource requests, node selectors, taints)
4. Scores remaining nodes (spreading, affinity)
5. Binds pod to highest-scoring node

**Key flags:**
```bash
--leader-elect=true                # Enable leader election for HA
--kubeconfig=/etc/kubernetes/...   # Path to kubeconfig
```

**Static pod location:** `/etc/kubernetes/manifests/kube-scheduler.yaml`

### kube-controller-manager

Runs controllers that regulate cluster state.

| Controller | Responsibility |
|------------|----------------|
| **Node Controller** | Monitors node health, evicts pods from unhealthy nodes |
| **Replication Controller** | Maintains correct pod count for ReplicationControllers |
| **Deployment Controller** | Manages ReplicaSets for Deployments |
| **Endpoints Controller** | Populates Endpoints objects |
| **ServiceAccount Controller** | Creates default ServiceAccounts |
| **Namespace Controller** | Handles namespace lifecycle |

**Control loop pattern:**
```
Current State → Compare → Desired State
      ↑                        │
      └────── Take Action ─────┘
```

**Key flags:**
```bash
--leader-elect=true                      # Leader election for HA
--cluster-cidr=10.244.0.0/16            # Pod network CIDR
--service-cluster-ip-range=10.96.0.0/12 # Service CIDR
--node-monitor-period=5s                 # How often to check nodes
--node-monitor-grace-period=40s          # Time before marking node unhealthy
--pod-eviction-timeout=5m0s              # Time before evicting pods from unhealthy node
```

**Static pod location:** `/etc/kubernetes/manifests/kube-controller-manager.yaml`

### cloud-controller-manager

Runs cloud-specific control loops (AWS, GCP, Azure).

| Controller | Responsibility |
|------------|----------------|
| **Node Controller** | Checks cloud provider for node deletion |
| **Route Controller** | Sets up routes in cloud infrastructure |
| **Service Controller** | Creates/updates cloud load balancers |

**Only present in cloud deployments.** Separates cloud logic from core Kubernetes.

## Component Communication

```
                All components authenticate via TLS certificates

kubectl ────► API Server ────► etcd (reads/writes)
                  │
                  ├────► Controller Manager (watches + updates)
                  │
                  ├────► Scheduler (watches + binds)
                  │
                  └────► kubelet (on each node)
```

**Key points:**
- API server is the **only** component that talks to etcd
- Components use **kubeconfig** files for API server auth
- Control plane components can run as static pods or systemd services

## Essential Commands

```bash
# View control plane pods
kubectl get pods -n kube-system

# Check component health
kubectl get componentstatuses    # Deprecated but still works

# View static pod manifests
ls /etc/kubernetes/manifests/

# Check API server logs
kubectl logs kube-apiserver-<node> -n kube-system
# Or via crictl/journalctl if API server is down
crictl logs <container-id>
journalctl -u kubelet | grep apiserver

# View component configurations
kubectl describe pod kube-apiserver-<node> -n kube-system

# API server health endpoints
curl -k https://localhost:6443/healthz
curl -k https://localhost:6443/livez
curl -k https://localhost:6443/readyz
```

## Interview Questions

**Q: What is the role of kube-apiserver?**
> The API server is the central management point for the cluster. It exposes the Kubernetes API, handles authentication/authorization, validates requests, and is the only component that communicates directly with etcd.

**Q: How does the scheduler decide which node to place a pod on?**
> The scheduler uses a two-phase approach: filtering (eliminates nodes that don't meet requirements like resources, taints, node selectors) and scoring (ranks remaining nodes based on factors like resource balance and affinity rules). The pod is bound to the highest-scoring node.

**Q: What happens if kube-scheduler is down?**
> New pods remain in Pending state with `nodeName: ""`. Existing pods continue running. The cluster is degraded but not down.

**Q: What does the controller manager do?**
> It runs controller loops that watch cluster state through the API server and make changes to move current state toward desired state. Examples: ensuring ReplicaSets have correct pod count, handling node failures, managing endpoints.

**Q: Where are control plane component configurations stored?**
> For kubeadm clusters, control plane components run as static pods with manifests in `/etc/kubernetes/manifests/`. The kubelet watches this directory and runs any pod manifests found there.

**Q: How do control plane components communicate?**
> All components communicate through the API server using TLS certificates for authentication. No component talks directly to another (except API server to etcd).

**Q: What's the difference between static pods and regular pods?**
> Static pods are managed directly by the kubelet from manifest files (not the API server). They're used for control plane components. The kubelet creates a mirror pod in the API server for visibility, but deleting the mirror doesn't delete the static pod.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Editing API server config in wrong location | Edit `/etc/kubernetes/manifests/kube-apiserver.yaml`, not the running pod |
| Expecting scheduler to reschedule running pods | Scheduler only handles unscheduled pods; use `kubectl delete` to trigger rescheduling |
| Forgetting static pods restart automatically | Kubelet restarts static pods if they crash or manifest changes |
| Looking for cloud-controller-manager on bare metal | Only exists in cloud provider deployments |
| Confusing control plane with master node | Control plane = components; master node = where they run |

## Troubleshooting

### API Server Not Starting
```bash
# Check kubelet logs (kubelet manages static pods)
journalctl -u kubelet -f

# Check manifest syntax
cat /etc/kubernetes/manifests/kube-apiserver.yaml | kubectl apply --dry-run=client -f -

# Verify certificates
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -text -noout
```

### Scheduler Issues
```bash
# Check if scheduler is running
kubectl get pods -n kube-system | grep scheduler

# View scheduler logs
kubectl logs -n kube-system kube-scheduler-<node>

# Check for pending pods
kubectl get pods --all-namespaces --field-selector=status.phase=Pending
```

### Controller Manager Issues
```bash
# Check controller manager logs
kubectl logs -n kube-system kube-controller-manager-<node>

# Verify leader election (in HA setup)
kubectl get endpoints -n kube-system kube-controller-manager -o yaml
```

## YAML Reference

### Static Pod Manifest Structure
```yaml
# /etc/kubernetes/manifests/kube-apiserver.yaml (simplified)
apiVersion: v1
kind: Pod
metadata:
  name: kube-apiserver
  namespace: kube-system
spec:
  containers:
  - name: kube-apiserver
    image: registry.k8s.io/kube-apiserver:v1.29.0
    command:
    - kube-apiserver
    - --advertise-address=192.168.1.10
    - --etcd-servers=https://127.0.0.1:2379
    - --authorization-mode=Node,RBAC
    # ... more flags
    volumeMounts:
    - mountPath: /etc/kubernetes/pki
      name: k8s-certs
      readOnly: true
  hostNetwork: true  # Uses host networking
  volumes:
  - hostPath:
      path: /etc/kubernetes/pki
    name: k8s-certs
```
