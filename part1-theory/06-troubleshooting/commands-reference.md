# Troubleshooting Commands Reference

Quick reference of all essential troubleshooting commands organized by use case.

## Pod Debugging

### Basic Pod Information

```bash
# List all pods
kubectl get pods -A                          # All namespaces
kubectl get pods -n <namespace>              # Specific namespace
kubectl get pods -o wide                     # Show node, IP

# Pod details with events
kubectl describe pod <pod-name> -n <namespace>

# Pod YAML (full spec)
kubectl get pod <pod-name> -o yaml

# Pod status only
kubectl get pod <pod-name> -o jsonpath='{.status.phase}'

# All pods with their status
kubectl get pods -A --field-selector status.phase!=Running
```

### Logs

```bash
# Current container logs
kubectl logs <pod-name>
kubectl logs <pod-name> -n <namespace>

# Previous container logs (after restart)
kubectl logs <pod-name> --previous

# Specific container in multi-container pod
kubectl logs <pod-name> -c <container-name>

# All containers
kubectl logs <pod-name> --all-containers=true

# Follow logs real-time
kubectl logs <pod-name> -f

# Last N lines
kubectl logs <pod-name> --tail=100

# Since time
kubectl logs <pod-name> --since=1h
kubectl logs <pod-name> --since=30m

# From pods with label
kubectl logs -l app=nginx --all-containers=true
```

### Execute Commands

```bash
# Run command in pod
kubectl exec <pod-name> -- <command>
kubectl exec <pod-name> -- ls -la /app
kubectl exec <pod-name> -- cat /etc/config/app.conf

# Interactive shell
kubectl exec -it <pod-name> -- /bin/bash
kubectl exec -it <pod-name> -- /bin/sh

# Specific container
kubectl exec -it <pod-name> -c <container> -- /bin/sh

# With namespace
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh
```

### Debug Containers

```bash
# Add ephemeral debug container
kubectl debug -it <pod-name> --image=busybox --target=<container>

# With netshoot (more tools)
kubectl debug -it <pod-name> --image=nicolaka/netshoot --target=<container>

# Copy pod and debug
kubectl debug <pod-name> -it --copy-to=debug-pod --container=debug --image=busybox

# Debug node
kubectl debug node/<node-name> -it --image=busybox
```

## Events

```bash
# All events in namespace (sorted by time)
kubectl get events -n <namespace> --sort-by='.lastTimestamp'

# Warning events only
kubectl get events --field-selector type=Warning

# Events for specific resource
kubectl get events --field-selector involvedObject.name=<pod-name>

# All events cluster-wide
kubectl get events -A --sort-by='.lastTimestamp'

# Watch events
kubectl get events -w
```

## Node Troubleshooting

### Node Status

```bash
# List nodes
kubectl get nodes
kubectl get nodes -o wide

# Node details
kubectl describe node <node-name>

# Node conditions only
kubectl get node <node-name> -o jsonpath='{.status.conditions[*].type}'

# Nodes with issues
kubectl get nodes | grep -v Ready

# Resource usage
kubectl top nodes                    # Requires metrics-server
```

### On the Node (SSH)

```bash
# kubelet status
sudo systemctl status kubelet
sudo systemctl start kubelet
sudo systemctl restart kubelet

# kubelet logs
sudo journalctl -u kubelet -n 100
sudo journalctl -u kubelet -f
sudo journalctl -u kubelet --since "10 minutes ago"

# Container runtime
sudo systemctl status containerd     # or docker
sudo crictl ps -a
sudo crictl logs <container-id>
sudo crictl info

# System resources
df -h                                # Disk space
free -h                              # Memory
ps aux | wc -l                       # Process count
top                                  # Real-time resources
```

### Node Maintenance

```bash
# Mark unschedulable
kubectl cordon <node-name>

# Evict pods and mark unschedulable
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data

# Mark schedulable again
kubectl uncordon <node-name>
```

## Service and Network

### Service Debugging

```bash
# List services
kubectl get svc -A
kubectl get svc -n <namespace>

# Service details
kubectl describe svc <service-name>

# Service and endpoints together
kubectl get svc,ep <service-name>

# Service selector
kubectl get svc <service-name> -o jsonpath='{.spec.selector}'
```

### Endpoints

```bash
# List endpoints
kubectl get endpoints <service-name>
kubectl get ep <service-name>

# Endpoint details
kubectl describe ep <service-name>

# EndpointSlices
kubectl get endpointslices -l kubernetes.io/service-name=<service>
```

### DNS Testing

```bash
# Quick DNS test
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service>

# Full FQDN test
kubectl run test --image=busybox --rm -it --restart=Never -- nslookup <service>.<namespace>.svc.cluster.local

# Check CoreDNS
kubectl get pods -n kube-system -l k8s-app=kube-dns
kubectl logs -n kube-system -l k8s-app=kube-dns
```

### Connectivity Testing

```bash
# HTTP test
kubectl run test --image=busybox --rm -it --restart=Never -- wget -qO- http://<service>:<port>

# TCP port test
kubectl run test --image=busybox --rm -it --restart=Never -- nc -zv <service> <port>

# With more tools
kubectl run test --image=nicolaka/netshoot --rm -it --restart=Never -- curl -v http://<service>:<port>
```

### NetworkPolicy

```bash
# List NetworkPolicies
kubectl get networkpolicy -A
kubectl get netpol -n <namespace>

# NetworkPolicy details
kubectl describe netpol <policy-name>
```

## Control Plane

### Component Status

```bash
# Control plane pods
kubectl get pods -n kube-system | grep -E "apiserver|scheduler|controller|etcd"

# Component health (deprecated)
kubectl get componentstatuses

# API server health
curl -k https://localhost:6443/healthz
curl -k https://localhost:6443/readyz?verbose
```

### Component Logs

```bash
# Using kubectl
kubectl logs -n kube-system kube-apiserver-<node>
kubectl logs -n kube-system kube-scheduler-<node>
kubectl logs -n kube-system kube-controller-manager-<node>
kubectl logs -n kube-system etcd-<node>

# Using crictl (when kubectl fails)
sudo crictl ps | grep <component>
sudo crictl logs <container-id>

# Static pod manifests
cat /etc/kubernetes/manifests/kube-apiserver.yaml
cat /etc/kubernetes/manifests/kube-scheduler.yaml
cat /etc/kubernetes/manifests/kube-controller-manager.yaml
cat /etc/kubernetes/manifests/etcd.yaml
```

### Certificates

```bash
# Check expiration
kubeadm certs check-expiration

# Manual check
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -dates

# Renew all
sudo kubeadm certs renew all
```

## etcd Operations

```bash
# Set API version
export ETCDCTL_API=3

# Backup
etcdctl snapshot save /backup/etcd-snapshot.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Verify backup
etcdctl snapshot status /backup/etcd-snapshot.db --write-out=table

# Restore
etcdctl snapshot restore /backup/etcd-snapshot.db \
  --data-dir=/var/lib/etcd-new

# Health check
etcdctl endpoint health \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Member list
etcdctl member list --write-out=table
```

## Resource Usage

```bash
# Node resource usage
kubectl top nodes

# Pod resource usage
kubectl top pods -A
kubectl top pods -n <namespace>

# Container resource usage
kubectl top pod <pod-name> --containers
```

## Quick Diagnosis Commands

### "Pod Not Starting" Checklist

```bash
kubectl describe pod <pod-name>              # Status + events
kubectl logs <pod-name>                       # Current logs
kubectl logs <pod-name> --previous            # Previous logs
kubectl get events --sort-by='.lastTimestamp' # Recent events
```

### "Service Not Working" Checklist

```bash
kubectl get svc,ep <service-name>            # Service + endpoints
kubectl get pods -l <selector>                # Matching pods
kubectl run test --image=busybox --rm -it -- nslookup <service>  # DNS
kubectl run test --image=busybox --rm -it -- wget -qO- http://<service>  # Connect
```

### "Node Not Ready" Checklist

```bash
kubectl describe node <node-name>            # Conditions + events
# On node:
sudo systemctl status kubelet
sudo journalctl -u kubelet -n 50
sudo systemctl status containerd
df -h && free -h
```

### "Control Plane Issue" Checklist

```bash
kubectl get pods -n kube-system              # Component pods
kubectl logs -n kube-system <component-pod>  # Component logs
curl -k https://localhost:6443/healthz       # API server health
kubeadm certs check-expiration               # Certificate status
```

## Output Formatting

```bash
# JSON output
kubectl get pod <pod-name> -o json

# YAML output
kubectl get pod <pod-name> -o yaml

# JSONPath queries
kubectl get pod <pod-name> -o jsonpath='{.status.phase}'
kubectl get pod <pod-name> -o jsonpath='{.spec.containers[*].name}'
kubectl get nodes -o jsonpath='{.items[*].status.conditions[?(@.type=="Ready")].status}'

# Custom columns
kubectl get pods -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,NODE:.spec.nodeName

# Wide output
kubectl get pods -o wide
kubectl get nodes -o wide
```

## Filtering

```bash
# By label
kubectl get pods -l app=nginx
kubectl get pods -l 'app in (nginx,web)'

# By field
kubectl get pods --field-selector status.phase=Running
kubectl get pods --field-selector status.phase!=Running
kubectl get events --field-selector type=Warning

# By namespace
kubectl get pods -n kube-system
kubectl get pods -A                          # All namespaces
```

## Cleanup Commands

```bash
# Delete pod
kubectl delete pod <pod-name>

# Force delete stuck pod
kubectl delete pod <pod-name> --force --grace-period=0

# Delete all pods in namespace
kubectl delete pods --all -n <namespace>

# Clean up completed pods
kubectl delete pods --field-selector=status.phase=Succeeded

# Clean up failed pods
kubectl delete pods --field-selector=status.phase=Failed
```


From outside the node
1. Using kubectl (easiest)


kubectl get --raw='/healthz'
kubectl get --raw='/readyz'
kubectl get --raw='/readyz?verbose'
2. Via the cluster endpoint


# Using your kubeconfig's server address
curl -k https://<cluster-api-server>:6443/healthz

# Or with proper auth
curl --cacert /path/to/ca.crt \
     --cert /path/to/client.crt \
     --key /path/to/client.key \
     https://<api-server>:6443/healthz
3. Using kubectl proxy


# Start proxy in background
kubectl proxy &

# Then access without auth
curl http://localhost:8001/healthz
curl http://localhost:8001/readyz?verbose
When you need to be on the node
You typically only need direct node access (curl -k https://localhost:6443/...) when:

The API server is completely down and kubectl doesn't work
You're troubleshooting network/certificate issues
You're debugging during cluster bootstrap
Quick health check
The simplest test is just:


kubectl cluster-info
kubectl get nodes

kubectl get --raw='/healthz/controller-manager'
kubectl -n kube-system exec -it etcd-<node> -- etcdctl endpoint health
