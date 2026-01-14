# kubeadm Operations

## Core Concepts

kubeadm is the official Kubernetes cluster lifecycle tool. It handles cluster initialization, node joining, and configuration management.

```
                        kubeadm Responsibilities
    ┌─────────────────────────────────────────────────────────────┐
    │                                                             │
    │  ✓ Bootstrap cluster          ✗ Provision infrastructure   │
    │  ✓ Generate certificates      ✗ Install CNI plugins        │
    │  ✓ Configure components       ✗ Manage etcd backup         │
    │  ✓ Join nodes to cluster      ✗ Upgrade OS packages        │
    │  ✓ Manage bootstrap tokens    ✗ Handle storage             │
    │                                                             │
    └─────────────────────────────────────────────────────────────┘
```

**Key distinction:** kubeadm bootstraps the cluster but doesn't handle infrastructure, networking plugins, or add-ons. Those are your responsibility.

## Cluster Initialization (kubeadm init)

### Basic Init

```bash
# Initialize control plane with basic settings
kubeadm init

# With common options
kubeadm init \
  --pod-network-cidr=10.244.0.0/16 \
  --apiserver-advertise-address=192.168.1.10 \
  --control-plane-endpoint=k8s-api.example.com:6443
```

### Key Init Flags

| Flag | Purpose | Example |
|------|---------|---------|
| `--pod-network-cidr` | CIDR for pod network (required by some CNIs) | `10.244.0.0/16` (Flannel) |
| `--apiserver-advertise-address` | IP the API server advertises | Node's primary IP |
| `--control-plane-endpoint` | Stable endpoint for HA clusters | Load balancer IP/DNS |
| `--upload-certs` | Upload control plane certs to cluster | For HA setup |
| `--node-name` | Override node name | Custom hostname |
| `--dry-run` | Show what would be done | Testing config |

### Configuration File Approach

For complex setups, use a config file:

```yaml
# kubeadm-config.yaml
apiVersion: kubeadm.k8s.io/v1beta3
kind: ClusterConfiguration
kubernetesVersion: v1.29.0
controlPlaneEndpoint: "k8s-api.example.com:6443"
networking:
  podSubnet: "10.244.0.0/16"
  serviceSubnet: "10.96.0.0/12"
apiServer:
  certSANs:
  - "k8s-api.example.com"
  - "192.168.1.10"
  extraArgs:
    audit-log-path: "/var/log/kubernetes/audit.log"
---
apiVersion: kubeadm.k8s.io/v1beta3
kind: InitConfiguration
localAPIEndpoint:
  advertiseAddress: "192.168.1.10"
nodeRegistration:
  criSocket: unix:///var/run/containerd/containerd.sock
  name: "control-plane-1"
```

```bash
# Init with config file
kubeadm init --config kubeadm-config.yaml
```

### Post-Init Steps

After `kubeadm init` completes, you must:

```bash
# 1. Set up kubeconfig for regular user
mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

# 2. Install a CNI plugin (cluster won't work without it!)
# Example: Calico
kubectl apply -f https://docs.projectcalico.org/manifests/calico.yaml

# Example: Flannel
kubectl apply -f https://raw.githubusercontent.com/flannel-io/flannel/master/Documentation/kube-flannel.yml

# 3. Verify control plane is running
kubectl get pods -n kube-system
kubectl get nodes
```

### Init Output (Important!)

```
kubeadm join 192.168.1.10:6443 --token abcdef.0123456789abcdef \
  --discovery-token-ca-cert-hash sha256:abc123...

# Save this output! You need it to join worker nodes.
# Token expires in 24 hours by default.
```

## Node Joining (kubeadm join)

### Worker Node Join

```bash
# Basic worker join (from kubeadm init output)
kubeadm join 192.168.1.10:6443 \
  --token abcdef.0123456789abcdef \
  --discovery-token-ca-cert-hash sha256:abc123...
```

### Control Plane Node Join (HA)

```bash
# Join additional control plane node
kubeadm join 192.168.1.10:6443 \
  --token abcdef.0123456789abcdef \
  --discovery-token-ca-cert-hash sha256:abc123... \
  --control-plane \
  --certificate-key <key-from-upload-certs>
```

### Discovery Methods

| Method | Flag | Use Case |
|--------|------|----------|
| Token + CA hash | `--discovery-token-ca-cert-hash` | Standard secure join |
| Token + skip verify | `--discovery-token-unsafe-skip-ca-verification` | Testing only (insecure!) |
| Kubeconfig file | `--discovery-file` | Air-gapped environments |

### If You Lost the Join Command

```bash
# On control plane: generate new token and print join command
kubeadm token create --print-join-command

# Output includes full join command with new token
```

## Bootstrap Tokens (kubeadm token)

Bootstrap tokens authenticate nodes during the join process.

### Token Operations

```bash
# List existing tokens
kubeadm token list

# Create new token (default: 24h TTL)
kubeadm token create

# Create token with custom TTL
kubeadm token create --ttl 2h

# Create and print full join command
kubeadm token create --print-join-command

# Delete a token
kubeadm token delete abcdef.0123456789abcdef
```

### Token Format

```
abcdef.0123456789abcdef
└──┬──┘ └──────┬───────┘
   │           │
  ID        Secret
(6 chars)  (16 chars)
```

### Discovery Token CA Cert Hash

The hash verifies the cluster's CA certificate:

```bash
# Generate CA cert hash on control plane
openssl x509 -pubkey -in /etc/kubernetes/pki/ca.crt | \
  openssl rsa -pubin -outform der 2>/dev/null | \
  openssl dgst -sha256 -hex | sed 's/^.* //'

# Format: sha256:<hex-string>
```

## Cluster Reset (kubeadm reset)

Removes all kubeadm-installed components from a node.

```bash
# Reset the node
kubeadm reset

# What it removes:
# - Control plane components (if control plane node)
# - kubelet configuration
# - Cluster certificates
# - etcd data (if local)
# - /etc/kubernetes/ contents
```

### Manual Cleanup After Reset

kubeadm reset doesn't clean everything:

```bash
# Remove CNI configuration
rm -rf /etc/cni/net.d

# Remove iptables rules
iptables -F && iptables -t nat -F && iptables -t mangle -F && iptables -X

# Remove IPVS rules (if using IPVS mode)
ipvsadm -C

# Clean up network interfaces (if using Flannel/Weave)
ip link delete cni0
ip link delete flannel.1

# Remove remaining kubernetes directories
rm -rf /var/lib/kubelet
rm -rf /var/lib/etcd
rm -rf ~/.kube
```

## Configuration Management (kubeadm config)

### View and Print Configurations

```bash
# Print default init config
kubeadm config print init-defaults

# Print default join config
kubeadm config print join-defaults

# Print default kubelet config
kubeadm config print kubelet-defaults
```

### Image Management

```bash
# List required images
kubeadm config images list

# Pre-pull images (useful before init on slow networks)
kubeadm config images pull

# Pull specific version
kubeadm config images pull --kubernetes-version v1.29.0
```

### Config Migration

```bash
# Migrate old config format to current API version
kubeadm config migrate --old-config kubeadm-v1beta2.yaml \
  --new-config kubeadm-v1beta3.yaml
```

## Kubeconfig File Management

kubeadm generates several kubeconfig files during init:

```
/etc/kubernetes/
├── admin.conf           # Cluster admin (full access)
├── kubelet.conf         # kubelet authentication
├── controller-manager.conf
├── scheduler.conf
└── pki/                 # Certificates
```

### Using Different Kubeconfigs

```bash
# Use admin.conf for kubectl
export KUBECONFIG=/etc/kubernetes/admin.conf

# Or specify per-command
kubectl --kubeconfig=/etc/kubernetes/admin.conf get nodes

# Copy to user directory (standard setup)
mkdir -p ~/.kube
cp /etc/kubernetes/admin.conf ~/.kube/config
```

## Essential Commands

```bash
# Initialization
kubeadm init --config config.yaml          # Init with config file
kubeadm init --pod-network-cidr=10.244.0.0/16  # Init with pod CIDR

# Node joining
kubeadm join <endpoint> --token <token> --discovery-token-ca-cert-hash <hash>
kubeadm token create --print-join-command  # Get fresh join command

# Token management
kubeadm token list                          # List tokens
kubeadm token create --ttl 4h               # Create token with TTL
kubeadm token delete <token>                # Delete token

# Reset
kubeadm reset                               # Remove kubeadm installation
kubeadm reset --force                       # Force reset without prompts

# Configuration
kubeadm config print init-defaults          # Show default init config
kubeadm config images list                  # List required images
kubeadm config images pull                  # Pre-pull images

# Certificates (see 06-troubleshooting/control-plane.md for details)
kubeadm certs check-expiration              # Check cert expiry
kubeadm certs renew all                     # Renew all certs
```

## Interview Questions

**Q: What is the purpose of kubeadm?**
> kubeadm is the official tool for bootstrapping Kubernetes clusters. It handles cluster initialization, generating certificates, configuring components, and joining nodes. It doesn't provision infrastructure or install networking plugins—those are separate responsibilities.

**Q: What happens during `kubeadm init`?**
> 1) Pre-flight checks (ports, permissions, dependencies), 2) Generates PKI certificates, 3) Generates kubeconfig files, 4) Generates static pod manifests for control plane components, 5) Starts kubelet which starts control plane pods, 6) Applies essential addons (CoreDNS, kube-proxy), 7) Generates bootstrap token for joining nodes.

**Q: How do you add a worker node to an existing cluster?**
> Run `kubeadm join <control-plane-endpoint> --token <token> --discovery-token-ca-cert-hash sha256:<hash>`. If the original token expired, generate a new one with `kubeadm token create --print-join-command` on the control plane.

**Q: What is a bootstrap token and how long does it last?**
> A bootstrap token authenticates nodes during the join process. By default, tokens expire after 24 hours. Create new tokens with `kubeadm token create`. The token format is `[a-z0-9]{6}.[a-z0-9]{16}`.

**Q: Why do you need the `--discovery-token-ca-cert-hash` during join?**
> The hash verifies the cluster's CA certificate, preventing man-in-the-middle attacks. Without it, a joining node could connect to a malicious cluster presenting fake certificates.

**Q: What must you do after `kubeadm init` before the cluster is usable?**
> 1) Set up kubeconfig for kubectl access (`cp /etc/kubernetes/admin.conf ~/.kube/config`), 2) Install a CNI network plugin (the cluster won't schedule pods without it). Optionally, join additional nodes.

**Q: How do you generate a new join command if you lost the original?**
> Run `kubeadm token create --print-join-command` on a control plane node. This creates a new token and outputs the complete join command with the CA cert hash.

**Q: What does `kubeadm reset` do and what doesn't it clean up?**
> Reset removes kubeadm-installed files: manifests, certs, etcd data, kubeconfigs. It doesn't clean up: CNI config (`/etc/cni/net.d`), iptables rules, network interfaces (cni0, flannel.1), or `/var/lib/kubelet`. Manual cleanup is required.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Running init without pod network CIDR | Some CNIs (Flannel, Calico) require `--pod-network-cidr` |
| Forgetting to install CNI after init | Cluster won't work without CNI; pods stay Pending |
| Losing the join command | Use `kubeadm token create --print-join-command` |
| Using expired token for join | Tokens expire in 24h; create new one with `kubeadm token create` |
| Skipping CA hash verification | Always use `--discovery-token-ca-cert-hash` for security |
| Not cleaning up after reset | Manual cleanup of CNI, iptables, network interfaces needed |
| Wrong kubeconfig file | Use `/etc/kubernetes/admin.conf` for full access |
| Pre-pulling images without version | Specify `--kubernetes-version` for consistency |

## Troubleshooting

### Init Fails: Pre-flight Errors

```bash
# Common pre-flight failures and fixes

# Port in use
[ERROR Port-6443]: Port 6443 is in use
# Fix: Check what's using it
sudo lsof -i :6443
# Usually means kubeadm init was run before; run reset first

# Swap enabled
[ERROR Swap]: running with swap on is not supported
# Fix: Disable swap
sudo swapoff -a
sudo sed -i '/ swap / s/^/#/' /etc/fstab

# Container runtime not running
[ERROR CRI]: container runtime is not running
# Fix: Start containerd/docker
sudo systemctl start containerd
```

### Join Fails: Token Issues

```bash
# Token expired
[discovery] Failed to request cluster-info: unauthorized
# Fix: Create new token on control plane
kubeadm token create --print-join-command

# Can't reach control plane
[preflight] Some fatal errors occurred: connection refused
# Fix: Check network connectivity and firewall rules
nc -zv <control-plane-ip> 6443
```

### Join Fails: CA Hash Mismatch

```bash
# Hash doesn't match
cluster CA found in cluster-info configmap is invalid
# Fix: Regenerate the hash on control plane
openssl x509 -pubkey -in /etc/kubernetes/pki/ca.crt | \
  openssl rsa -pubin -outform der 2>/dev/null | \
  openssl dgst -sha256 -hex | sed 's/^.* //'
```

### Control Plane Components Not Starting

```bash
# Check kubelet status
systemctl status kubelet
journalctl -xeu kubelet

# Check static pod manifests
ls -la /etc/kubernetes/manifests/
cat /etc/kubernetes/manifests/kube-apiserver.yaml

# Check container runtime
crictl ps -a
crictl logs <container-id>
```

### Nodes Not Ready After Join

```bash
# Usually missing CNI
kubectl describe node <node>
# Look for "runtime network not ready: NetworkReady=false"

# Fix: Install CNI plugin
kubectl apply -f <cni-manifest.yaml>
```

## Configuration File Reference

### Complete Init Configuration

```yaml
apiVersion: kubeadm.k8s.io/v1beta3
kind: InitConfiguration
localAPIEndpoint:
  advertiseAddress: "192.168.1.10"
  bindPort: 6443
nodeRegistration:
  name: control-plane-1
  criSocket: unix:///var/run/containerd/containerd.sock
  taints:
  - key: "node-role.kubernetes.io/control-plane"
    effect: "NoSchedule"
---
apiVersion: kubeadm.k8s.io/v1beta3
kind: ClusterConfiguration
kubernetesVersion: v1.29.0
clusterName: my-cluster
controlPlaneEndpoint: "k8s-api.example.com:6443"
certificatesDir: /etc/kubernetes/pki
networking:
  dnsDomain: cluster.local
  podSubnet: "10.244.0.0/16"
  serviceSubnet: "10.96.0.0/12"
apiServer:
  certSANs:
  - "k8s-api.example.com"
  - "192.168.1.10"
  - "192.168.1.11"
  - "192.168.1.12"
controllerManager: {}
scheduler: {}
etcd:
  local:
    dataDir: /var/lib/etcd
---
apiVersion: kubelet.config.k8s.io/v1beta1
kind: KubeletConfiguration
cgroupDriver: systemd
```

### Join Configuration

```yaml
apiVersion: kubeadm.k8s.io/v1beta3
kind: JoinConfiguration
discovery:
  bootstrapToken:
    apiServerEndpoint: "192.168.1.10:6443"
    token: "abcdef.0123456789abcdef"
    caCertHashes:
    - "sha256:abc123..."
nodeRegistration:
  name: worker-1
  criSocket: unix:///var/run/containerd/containerd.sock
```

---

*See [cluster-upgrades.md](cluster-upgrades.md) for kubeadm upgrade procedures*
*See [../06-troubleshooting/control-plane.md](../06-troubleshooting/control-plane.md) for certificate renewal details*
