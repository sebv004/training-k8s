# Part 2: Hands-On Support Cases

Real-world troubleshooting scenarios that simulate Kubernetes support cases and interview challenges. Each lab presents a broken or misconfigured environment for you to diagnose and fix.

## Getting Started

Before diving into the troubleshooting labs, run the **sanity check** to verify your environment is working:

```bash
cd 00-sanity-check
./setup.sh
# Follow the instructions in the README
./teardown.sh
```

## Running Labs

### Prerequisites

1. Ensure Docker is running
2. Install kind: `go install sigs.k8s.io/kind@latest` or via package manager
3. Have kubectl configured

### Lab Workflow

1. Each lab includes a setup script to create a broken cluster
2. Read the scenario description (what the "customer" is experiencing)
3. Diagnose the issue using kubectl and other tools
4. Apply your fix
5. Verify the solution matches expected behavior
6. Compare with the provided solution

### Tips

- Treat each lab as a real support case
- Document your troubleshooting steps
- Time yourself to simulate interview pressure
- Review solutions even if you solve the problem (alternative approaches)

---

## Lab Index

### Pod Failures (Labs 01-03)

| Lab | Name | Description |
|-----|------|-------------|
| [01](01-crashloop-config/) | CrashLoopBackOff - Config Error | Pod keeps restarting due to missing or invalid configuration |
| [02](02-crashloop-oom/) | CrashLoopBackOff - OOMKilled | Pod crashes after running briefly due to memory limit exceeded |
| [03](03-imagepull-auth/) | ImagePullBackOff - Registry Auth | Pod won't start because it cannot pull image from private registry |

### Networking Issues (Labs 04-07)

| Lab | Name | Description |
|-----|------|-------------|
| [04](04-service-selector/) | Service Selector Mismatch | Service has no endpoints due to label mismatch with pods |
| [05](05-dns-failure/) | DNS Resolution Failure | NetworkPolicy blocks egress to CoreDNS, breaking name resolution |
| [06](06-networkpolicy-block/) | NetworkPolicy Blocking Traffic | Frontend cannot reach backend due to ingress policy restrictions |
| [07](07-port-mismatch/) | Service Port Mismatch | Service targetPort doesn't match container's listening port |

### Storage Problems (Labs 08-10)

| Lab | Name | Description |
|-----|------|-------------|
| [08](08-pvc-no-pv/) | PVC Pending - No Matching PV | PVC cannot bind because no PersistentVolume satisfies the claim |
| [09](09-pvc-storageclass/) | PVC Pending - Wrong StorageClass | PVC requests a StorageClass that doesn't exist in the cluster |
| [10](10-volume-mount/) | Volume Mount Failure | ConfigMap mount fails due to subPath mismatch with key name |

### RBAC/Security (Labs 11-12)

| Lab | Name | Description |
|-----|------|-------------|
| [11](11-rbac-denied/) | RBAC Permission Denied | ServiceAccount lacks Role and RoleBinding to access Kubernetes API |
| [12](12-wrong-sa/) | Wrong ServiceAccount | Pod uses default ServiceAccount instead of the one with permissions |

### Scheduling Failures (Labs 13-15)

| Lab | Name | Description |
|-----|------|-------------|
| [13](13-insufficient-resources/) | Insufficient Resources | Pod pending because resource requests exceed node capacity |
| [14](14-taint-toleration/) | Taint Without Toleration | Pod cannot schedule on tainted nodes without matching toleration |
| [15](15-node-affinity/) | Node Affinity Mismatch | Pod requires node labels that don't exist in the cluster |

### Control Plane Issues (Labs 16-17)

| Lab | Name | Description |
|-----|------|-------------|
| [16](16-apiserver-down/) | API Server Unavailable | Scheduler static pod manifest error prevents scheduling |
| [17](17-etcd-issue/) | etcd Cluster Failure | etcd static pod failure causes cluster data unavailability |

### Node & Infrastructure (Labs 18-20)

| Lab | Name | Description |
|-----|------|-------------|
| [18](18-kubelet-issue/) | Worker Node NotReady | Kubelet stopped, causing node to go NotReady |
| [19](19-kube-proxy-failure/) | Service Routing Broken | kube-proxy failure breaks ClusterIP service connectivity |
| [20](20-node-failure/) | Worker Node Failure | Complete node failure simulation with docker stop |

---

## Utility

| Lab | Name | Description |
|-----|------|-------------|
| [00](00-sanity-check/) | Sanity Check | Verify your environment is working correctly |
