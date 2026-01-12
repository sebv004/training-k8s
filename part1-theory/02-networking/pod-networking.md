# Pod Networking

Understanding how pods communicate is fundamental to Kubernetes networking. The CNI (Container Network Interface) model defines how this works.

## Kubernetes Network Model

Kubernetes requires:

1. **Every pod gets its own IP address**
2. **Pods can communicate with all other pods without NAT**
3. **Agents on a node can communicate with all pods on that node**

This is the "flat network" model - all pods exist in a single, routable network space.

## CNI (Container Network Interface)

CNI is the standard for configuring network interfaces in Linux containers.

### How It Works

1. Kubelet creates a pod
2. Kubelet calls CNI plugin with pod network namespace
3. CNI plugin:
   - Creates virtual ethernet (veth) pair
   - Attaches one end to pod, one to host
   - Assigns IP address
   - Sets up routing
4. Pod is now network-ready

### Common CNI Plugins

| Plugin | Key Features |
|--------|--------------|
| **Calico** | NetworkPolicy support, BGP routing, high performance |
| **Cilium** | eBPF-based, advanced NetworkPolicy, observability |
| **Flannel** | Simple overlay, no NetworkPolicy support |
| **Weave** | Encryption, NetworkPolicy, mesh networking |
| **Canal** | Flannel + Calico NetworkPolicy |

**Interview tip**: Know that Flannel doesn't support NetworkPolicy. This is a common gotcha.

## Pod-to-Pod Communication

### Same Node

```
Pod A (10.244.1.2) → veth → bridge → veth → Pod B (10.244.1.3)
```

1. Pod A sends packet to Pod B's IP
2. Packet goes through veth pair to node's bridge
3. Bridge forwards to Pod B's veth
4. Pod B receives packet

### Different Nodes

```
Pod A (Node 1) → veth → bridge → Node network → bridge → veth → Pod B (Node 2)
```

Varies by CNI:
- **Overlay** (Flannel, Weave): Encapsulates packets (VXLAN)
- **Underlay/BGP** (Calico): Uses routing protocols
- **Direct routing**: Routes packets directly (requires compatible network)

## Pod IP Allocation

### CIDR Ranges

```bash
# Node pod CIDR
kubectl get node -o jsonpath='{.items[*].spec.podCIDR}'

# Cluster CIDR (from kube-controller-manager)
kubectl get cm -n kube-system kubeadm-config -o yaml | grep -i cidr
```

Typical ranges:
- Pod CIDR: `10.244.0.0/16` (per-node /24 subnets)
- Service CIDR: `10.96.0.0/12`

### Per-Node Allocation

Each node gets a subnet from the cluster CIDR:
- Node 1: `10.244.0.0/24` (pods get 10.244.0.2 - 10.244.0.254)
- Node 2: `10.244.1.0/24` (pods get 10.244.1.2 - 10.244.1.254)

## Network Namespaces

Each pod has its own network namespace with:
- Own network interfaces
- Own IP address
- Own routing table
- Own iptables rules (within namespace)

Containers in the same pod share the network namespace (same IP, same ports).

```bash
# View network namespaces on a node
ip netns list

# Execute in a pod's network namespace
ip netns exec <ns-id> ip addr
```

## Service Networking

Services use a different mechanism than pod networking:

1. Service gets ClusterIP from service CIDR
2. kube-proxy programs iptables/IPVS rules
3. Traffic to ClusterIP is redirected to pod IPs

```bash
# View iptables rules for a service
iptables -t nat -L KUBE-SERVICES -n | grep <service-name>
```

### kube-proxy Modes

| Mode | How It Works |
|------|--------------|
| iptables | NAT rules for each service/endpoint (default) |
| IPVS | Linux kernel load balancer, better performance |
| userspace | Legacy, slow, rarely used |

```bash
# Check kube-proxy mode
kubectl get cm -n kube-system kube-proxy -o yaml | grep mode
```

## Host Networking

Pods can use the host's network namespace:

```yaml
spec:
  hostNetwork: true
```

Use cases:
- Ingress controllers needing port 80/443
- Monitoring agents
- CNI plugins themselves

Tradeoffs:
- Pod uses host's IP (no pod IP)
- Port conflicts possible
- Bypasses pod network isolation

## Network Troubleshooting

### Check Pod Network

```bash
# Pod IP and network status
kubectl get pod <pod> -o wide

# Network interfaces inside pod
kubectl exec <pod> -- ip addr

# Routing table
kubectl exec <pod> -- ip route

# DNS config
kubectl exec <pod> -- cat /etc/resolv.conf
```

### Check Node Network

```bash
# Node interfaces (on the node)
ip addr

# Bridge interfaces
bridge link

# Routing table
ip route

# iptables NAT rules
iptables -t nat -L -n -v
```

### Connectivity Tests

```bash
# Pod to pod
kubectl exec <pod-a> -- ping <pod-b-ip>
kubectl exec <pod-a> -- curl <pod-b-ip>:<port>

# Pod to service
kubectl exec <pod> -- curl <service-name>:<port>

# Pod to external
kubectl exec <pod> -- curl example.com
```

## Interview Questions

**Q: What are the Kubernetes networking requirements?**
1. Every pod gets a unique IP
2. Pods can communicate with all other pods without NAT
3. Agents on a node can communicate with all pods on that node

**Q: What is CNI?**
- Container Network Interface - a standard for configuring network interfaces in Linux containers. Kubernetes uses CNI plugins to implement pod networking.

**Q: How do pods on different nodes communicate?**
- Depends on CNI: overlay networks (VXLAN), BGP routing, or direct routing. The CNI plugin handles routing between nodes.

**Q: What's the difference between pod network and service network?**
- Pod network: Actual pod IPs, implemented by CNI
- Service network: Virtual IPs, implemented by kube-proxy (iptables/IPVS)

**Q: What does `hostNetwork: true` do?**
- Pod uses the node's network namespace instead of getting its own. Pod shares the node's IP and can bind to host ports.

**Q: Which CNI supports NetworkPolicy?**
- Calico, Cilium, Weave. Flannel does not.

## Common Mistakes

1. **Assuming Flannel supports NetworkPolicy**: It doesn't
2. **Port conflicts with hostNetwork**: Multiple pods can't use same host port
3. **Forgetting pods share network namespace**: Containers in same pod share IP/ports
4. **CNI misconfiguration**: Pods stuck in ContainerCreating often indicates CNI issues
5. **Service CIDR overlap**: Service and pod CIDRs must not overlap

## Quick Reference

```bash
# Check CNI plugin
ls /etc/cni/net.d/

# View pod CIDRs
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.podCIDR}{"\n"}{end}'

# Check kube-proxy mode
kubectl get cm kube-proxy -n kube-system -o yaml | grep mode

# Network debug pod
kubectl run netdebug --image=nicolaka/netshoot --rm -it --restart=Never

# Inside netshoot pod
ip addr
ip route
iptables -L -n
tcpdump -i any port 80
```

## kind-Specific Notes

kind uses kindnetd (based on ptp CNI plugin):
- Simple point-to-point networking
- Supports NetworkPolicy via kindnetd
- Each node is a Docker container with its own network namespace
- Pods communicate via Docker network between "nodes"

```bash
# Check kindnetd pods
kubectl get pods -n kube-system -l app=kindnet
```
