# Control Plane Troubleshooting

## Core Concepts

### Control Plane Components

| Component | Purpose | Location (kubeadm) |
|-----------|---------|-------------------|
| **kube-apiserver** | API gateway, all requests go through here | Static pod |
| **kube-scheduler** | Assigns pods to nodes | Static pod |
| **kube-controller-manager** | Runs controllers (deployments, replicasets, etc.) | Static pod |
| **etcd** | Cluster state database | Static pod |

### Static Pods Location

```bash
# kubeadm clusters
/etc/kubernetes/manifests/
├── etcd.yaml
├── kube-apiserver.yaml
├── kube-controller-manager.yaml
└── kube-scheduler.yaml

# kubelet watches this directory and manages these pods
```

### Component Status Check

```bash
# Check control plane pods
kubectl get pods -n kube-system

# Check component health (deprecated but may appear)
kubectl get componentstatuses

# Better: check individual pods
kubectl get pods -n kube-system | grep -E "kube-apiserver|kube-scheduler|kube-controller|etcd"

# Check logs
kubectl logs -n kube-system kube-apiserver-<node>
```

## API Server Issues

### Symptoms

- `kubectl` commands fail with connection errors
- Other components can't reach API server
- Pods not being scheduled or updated

### Diagnosis

```bash
# Check if API server pod is running
kubectl get pods -n kube-system -l component=kube-apiserver
# If kubectl doesn't work, you're on the control plane node

# Check static pod manifest
cat /etc/kubernetes/manifests/kube-apiserver.yaml

# Check container directly
sudo crictl ps | grep kube-apiserver
sudo crictl logs <container-id>

# Check API server process
ps aux | grep kube-apiserver

# Check if API server is listening
curl -k https://localhost:6443/healthz
netstat -tlnp | grep 6443
```

### Common API Server Issues

| Symptom | Cause | Solution |
|---------|-------|----------|
| Connection refused | Pod not running | Check manifest, crictl logs |
| Certificate errors | Expired certs | `kubeadm certs renew all` |
| Unauthorized | Wrong credentials | Check kubeconfig |
| etcd connection failed | etcd down | Fix etcd first |
| OOM killed | Memory limit too low | Increase limits |

### API Server Not Starting

```bash
# 1. Check kubelet is running
sudo systemctl status kubelet

# 2. Check kubelet logs for static pod errors
sudo journalctl -u kubelet | grep apiserver

# 3. Check container runtime
sudo crictl ps -a | grep apiserver
sudo crictl logs <container-id>

# 4. Check manifest syntax
cat /etc/kubernetes/manifests/kube-apiserver.yaml | kubectl apply --dry-run=client -f -

# 5. Common issues in manifest:
# - Wrong file paths for certs
# - Invalid flags
# - Missing volumes
```

### API Server Health Endpoints

```bash
# Health check (unauthenticated)
curl -k https://localhost:6443/healthz
curl -k https://localhost:6443/livez
curl -k https://localhost:6443/readyz

# Detailed health
curl -k https://localhost:6443/readyz?verbose
```

## Scheduler Issues

### Symptoms

- Pods stuck in `Pending` state
- No events showing scheduling attempts
- `kubectl describe pod` shows no events after creation

### Diagnosis

```bash
# Check scheduler pod
kubectl get pods -n kube-system -l component=kube-scheduler
kubectl logs -n kube-system kube-scheduler-<node>

# Check static pod manifest
cat /etc/kubernetes/manifests/kube-scheduler.yaml

# Check if scheduler is running
sudo crictl ps | grep scheduler
sudo crictl logs <container-id>

# Check scheduler leader election
kubectl get endpoints kube-scheduler -n kube-system -o yaml
```

### Common Scheduler Issues

| Symptom | Cause | Solution |
|---------|-------|----------|
| Pods not scheduling | Scheduler not running | Check pod, restart kubelet |
| All pods pending | No suitable nodes | Check node taints, resources |
| Wrong scheduler name | Pod specifies non-existent scheduler | Fix schedulerName in pod spec |
| Leader election stuck | Multiple schedulers conflicting | Check leader election endpoints |

### Verify Scheduler is Working

```bash
# Create test pod
kubectl run test --image=nginx

# Check if scheduled
kubectl get pod test -o jsonpath='{.spec.nodeName}'

# Check events
kubectl get events --field-selector involvedObject.name=test

# Clean up
kubectl delete pod test
```

## Controller Manager Issues

### Symptoms

- Deployments not creating ReplicaSets
- ReplicaSets not creating Pods
- Node controller not marking nodes NotReady
- Jobs/CronJobs not running

### Diagnosis

```bash
# Check controller-manager pod
kubectl get pods -n kube-system -l component=kube-controller-manager
kubectl logs -n kube-system kube-controller-manager-<node>

# Check static pod manifest
cat /etc/kubernetes/manifests/kube-controller-manager.yaml

# Check if running
sudo crictl ps | grep controller-manager
sudo crictl logs <container-id>

# Check leader election
kubectl get endpoints kube-controller-manager -n kube-system -o yaml
```

### Common Controller Manager Issues

| Symptom | Cause | Solution |
|---------|-------|----------|
| Deployments not scaling | Controller not running | Check pod, restart kubelet |
| Node status not updating | Node controller failing | Check controller-manager logs |
| Garbage collection not working | GC controller issue | Check --enable-garbage-collector flag |
| ServiceAccount tokens not created | Token controller issue | Check --service-account-private-key-file |

### Test Controller Manager

```bash
# Test deployment controller
kubectl create deployment test --image=nginx --replicas=2
kubectl get deploy,rs,pod | grep test
# Should see: deployment → replicaset → pods

# Test job controller
kubectl create job test-job --image=busybox -- echo "hello"
kubectl get job,pod | grep test-job

# Clean up
kubectl delete deployment test
kubectl delete job test-job
```

## Checking Component Logs

### Using kubectl

```bash
# API Server logs
kubectl logs -n kube-system kube-apiserver-<node-name>

# Scheduler logs
kubectl logs -n kube-system kube-scheduler-<node-name>

# Controller Manager logs
kubectl logs -n kube-system kube-controller-manager-<node-name>

# etcd logs
kubectl logs -n kube-system etcd-<node-name>

# Follow logs
kubectl logs -n kube-system kube-apiserver-<node> -f

# Last 100 lines
kubectl logs -n kube-system kube-apiserver-<node> --tail=100
```

### Using crictl (When kubectl Fails)

```bash
# List containers
sudo crictl ps | grep -E "apiserver|scheduler|controller|etcd"

# Get container ID
CONTAINER_ID=$(sudo crictl ps | grep kube-apiserver | awk '{print $1}')

# View logs
sudo crictl logs $CONTAINER_ID
sudo crictl logs $CONTAINER_ID --tail=100
sudo crictl logs $CONTAINER_ID -f
```

### Using journalctl

```bash
# kubelet logs (manages static pods)
sudo journalctl -u kubelet -n 100

# Filter for specific component
sudo journalctl -u kubelet | grep apiserver

# Since specific time
sudo journalctl -u kubelet --since "10 minutes ago"
```

### Log Files on Disk

```bash
# Container logs location (containerd)
/var/log/containers/

# Specific component
ls /var/log/containers/ | grep kube-apiserver
cat /var/log/containers/kube-apiserver-<node>_kube-system_*.log
```

## Static Pod Manifest Troubleshooting

### Common Manifest Issues

```bash
# Validate manifest syntax
cat /etc/kubernetes/manifests/kube-apiserver.yaml | kubectl apply --dry-run=client -f -

# Check for YAML errors
python3 -c "import yaml; yaml.safe_load(open('/etc/kubernetes/manifests/kube-apiserver.yaml'))"

# Compare with known good config
diff /etc/kubernetes/manifests/kube-apiserver.yaml /backup/kube-apiserver.yaml
```

### Editing Static Pod Manifests

```bash
# Edit manifest
sudo vim /etc/kubernetes/manifests/kube-apiserver.yaml

# kubelet automatically restarts pod when manifest changes
# Watch for pod to restart
watch kubectl get pods -n kube-system | grep apiserver

# If pod doesn't restart, check kubelet logs
sudo journalctl -u kubelet -f
```

### Key Manifest Sections

```yaml
# kube-apiserver.yaml key flags
spec:
  containers:
  - command:
    - kube-apiserver
    - --advertise-address=<control-plane-ip>
    - --etcd-servers=https://127.0.0.1:2379
    - --etcd-cafile=/etc/kubernetes/pki/etcd/ca.crt
    - --etcd-certfile=/etc/kubernetes/pki/apiserver-etcd-client.crt
    - --etcd-keyfile=/etc/kubernetes/pki/apiserver-etcd-client.key
    - --service-cluster-ip-range=10.96.0.0/12
    # ... more flags
```

## Certificate Issues

### Check Certificate Expiry

```bash
# Using kubeadm
kubeadm certs check-expiration

# Manual check
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -dates
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -text | grep -A 2 Validity
```

### Renew Certificates

```bash
# Renew all certificates
sudo kubeadm certs renew all

# Renew specific certificate
sudo kubeadm certs renew apiserver
sudo kubeadm certs renew apiserver-kubelet-client

# After renewal, restart control plane pods
# (move manifests and move back, or restart kubelet)
```

### Certificate Locations

```
/etc/kubernetes/pki/
├── apiserver.crt              # API server certificate
├── apiserver.key
├── apiserver-kubelet-client.crt
├── apiserver-kubelet-client.key
├── ca.crt                     # Cluster CA
├── ca.key
├── etcd/
│   ├── ca.crt                 # etcd CA
│   ├── server.crt
│   └── server.key
├── front-proxy-ca.crt
└── sa.key                     # ServiceAccount signing key
```

## Interview Questions

**Q: The API server isn't responding. How do you troubleshoot?**
> 1. Check if API server pod is running: `sudo crictl ps | grep apiserver`. 2. Check container logs: `sudo crictl logs <id>`. 3. Check manifest: `cat /etc/kubernetes/manifests/kube-apiserver.yaml`. 4. Check certificates aren't expired: `kubeadm certs check-expiration`. 5. Verify etcd is healthy since API server depends on it.

**Q: Pods are stuck in Pending with no scheduling events. What's wrong?**
> The scheduler isn't running. Check: `kubectl get pods -n kube-system | grep scheduler`. If not running, check the static pod manifest at `/etc/kubernetes/manifests/kube-scheduler.yaml` and kubelet logs: `journalctl -u kubelet`.

**Q: A deployment isn't creating pods. Where do you look?**
> Check controller-manager: `kubectl logs -n kube-system kube-controller-manager-<node>`. If controller-manager isn't running, deployments can't create replicasets and replicasets can't create pods. Check manifest and kubelet logs.

**Q: How do you check control plane component health?**
> 1. `kubectl get pods -n kube-system` for component pods. 2. `curl -k https://localhost:6443/healthz` for API server. 3. Check individual logs: `kubectl logs -n kube-system <component-pod>`. 4. If kubectl fails, use `crictl` on the control plane node.

**Q: How do you restart a control plane component?**
> For static pods managed by kubelet: edit or touch the manifest file in `/etc/kubernetes/manifests/`, or delete the file and recreate it. Kubelet watches this directory and restarts pods when manifests change. Alternative: `systemctl restart kubelet` but this restarts all static pods.

**Q: Control plane certificates expired. How do you fix it?**
> Run `kubeadm certs renew all` to renew all certificates. Then restart the control plane pods by restarting kubelet or by moving the static pod manifests out and back into `/etc/kubernetes/manifests/`.

## Quick Reference

```bash
# Check component pods
kubectl get pods -n kube-system | grep -E "apiserver|scheduler|controller|etcd"

# Component logs
kubectl logs -n kube-system kube-apiserver-<node>
kubectl logs -n kube-system kube-scheduler-<node>
kubectl logs -n kube-system kube-controller-manager-<node>
kubectl logs -n kube-system etcd-<node>

# When kubectl fails (on control plane node)
sudo crictl ps | grep <component>
sudo crictl logs <container-id>

# Static pod manifests
ls /etc/kubernetes/manifests/
cat /etc/kubernetes/manifests/kube-apiserver.yaml

# Health checks
curl -k https://localhost:6443/healthz
curl -k https://localhost:6443/readyz?verbose

# Certificates
kubeadm certs check-expiration
kubeadm certs renew all

# Restart control plane (restart kubelet)
sudo systemctl restart kubelet
```
