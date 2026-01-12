# Node Issues

## Core Concepts

### Node Status Overview

```bash
kubectl get nodes
NAME     STATUS     ROLES           AGE   VERSION
node1    Ready      control-plane   10d   v1.28.0
node2    Ready      <none>          10d   v1.28.0
node3    NotReady   <none>          10d   v1.28.0   # Problem!
```

### Node Conditions

| Condition | True Means | Normal Value |
|-----------|------------|--------------|
| **Ready** | kubelet healthy, can accept pods | True |
| **MemoryPressure** | Node running low on memory | False |
| **DiskPressure** | Node running low on disk | False |
| **PIDPressure** | Too many processes on node | False |
| **NetworkUnavailable** | Network not configured correctly | False |

**Important:** A node is `Ready` only when Ready=True AND all pressure conditions are False.

## Node NotReady

### Symptoms

```bash
kubectl get nodes
NAME     STATUS     ROLES    AGE   VERSION
node1    NotReady   <none>   10d   v1.28.0

# Pods may show:
NAME    READY   STATUS        RESTARTS   AGE
nginx   1/1     Terminating   0          1h    # Stuck terminating
app     0/1     Unknown       0          1h    # Status unknown
```

### Diagnosis Steps

```bash
# Step 1: Check node conditions
kubectl describe node <node-name>

# Look for:
# - Conditions section: which condition is False/Unknown?
# - Events section: what happened?

# Step 2: SSH to the node
ssh <node-ip>

# Step 3: Check kubelet status
sudo systemctl status kubelet
sudo journalctl -u kubelet -n 100 --no-pager

# Step 4: Check container runtime
sudo systemctl status containerd  # or docker
sudo crictl ps

# Step 5: Check node resources
df -h                # Disk space
free -h              # Memory
ps aux | wc -l       # Process count
```

### Common Causes and Solutions

| Cause | Symptoms | Solution |
|-------|----------|----------|
| **kubelet stopped** | `systemctl status kubelet` shows inactive | `systemctl start kubelet` |
| **kubelet crashloop** | kubelet keeps restarting | Check `journalctl -u kubelet` for errors |
| **Container runtime down** | containerd/docker not running | `systemctl start containerd` |
| **Certificate expired** | kubelet logs show cert errors | Renew certificates |
| **Node unreachable** | Network connectivity lost | Check network, firewall |
| **Disk pressure** | DiskPressure=True | Free disk space |
| **Memory pressure** | MemoryPressure=True | Free memory, add resources |

## kubelet Troubleshooting

### kubelet Status and Logs

```bash
# Check kubelet status
sudo systemctl status kubelet

# View kubelet logs
sudo journalctl -u kubelet -f              # Follow live
sudo journalctl -u kubelet -n 100          # Last 100 lines
sudo journalctl -u kubelet --since "10m ago"

# Check kubelet configuration
sudo cat /var/lib/kubelet/config.yaml
sudo cat /etc/kubernetes/kubelet.conf

# kubelet binary location
which kubelet
kubelet --version
```

### Common kubelet Issues

| Error in Logs | Cause | Solution |
|---------------|-------|----------|
| `connection refused` to API server | API server down or network issue | Check API server, network |
| `certificate has expired` | Expired certificates | Run `kubeadm certs renew` |
| `failed to run Kubelet: unable to load bootstrap kubeconfig` | Missing/corrupt kubeconfig | Regenerate with kubeadm |
| `Error while dialing dial tcp: lookup xxx: no such host` | DNS resolution failure | Check `/etc/resolv.conf` |
| `container runtime is not running` | containerd/docker down | Start container runtime |

### Restart kubelet

```bash
# Restart kubelet
sudo systemctl restart kubelet

# Enable kubelet to start on boot
sudo systemctl enable kubelet

# If kubelet won't start, check config
sudo kubelet --config=/var/lib/kubelet/config.yaml --kubeconfig=/etc/kubernetes/kubelet.conf
```

## Container Runtime Issues

### Check Runtime Status

```bash
# For containerd
sudo systemctl status containerd
sudo crictl info
sudo crictl ps -a

# For docker
sudo systemctl status docker
sudo docker info
sudo docker ps -a

# Check socket
ls -la /var/run/containerd/containerd.sock
ls -la /var/run/docker.sock
```

### Common Runtime Issues

```bash
# containerd not running
sudo systemctl start containerd
sudo systemctl enable containerd

# Check containerd logs
sudo journalctl -u containerd -n 50

# Verify crictl config
cat /etc/crictl.yaml
# Should have:
# runtime-endpoint: unix:///var/run/containerd/containerd.sock
```

## Disk Pressure

### Symptoms

```bash
kubectl describe node <node>
# Shows: DiskPressure   True
```

### Diagnosis

```bash
# On the node:
df -h                    # Check all filesystems
du -sh /var/lib/docker/* 2>/dev/null | sort -h   # Docker disk usage
du -sh /var/lib/containerd/* 2>/dev/null | sort -h
du -sh /var/log/*        # Log sizes

# Container images
sudo crictl images
sudo crictl rmi <image-id>      # Remove unused images

# Clean up
sudo crictl rmp $(sudo crictl pods -q)  # Remove all pods (careful!)
sudo crictl rm $(sudo crictl ps -aq)     # Remove all containers
```

### Common Disk Hogs

| Location | Contains | Cleanup |
|----------|----------|---------|
| `/var/lib/docker` | Docker images, containers | `docker system prune -a` |
| `/var/lib/containerd` | containerd data | Manual cleanup |
| `/var/log` | System and pod logs | Log rotation, delete old logs |
| `/var/lib/kubelet` | Pod volumes, plugins | Remove unused pods |

### Disk Cleanup Commands

```bash
# Remove unused images
sudo crictl rmi --prune

# Clean Docker system
sudo docker system prune -a -f

# Clean old logs
sudo journalctl --vacuum-time=2d
sudo find /var/log -name "*.gz" -delete

# Check kubelet garbage collection settings
cat /var/lib/kubelet/config.yaml | grep -A 5 eviction
```

## Memory Pressure

### Symptoms

```bash
kubectl describe node <node>
# Shows: MemoryPressure   True
```

### Diagnosis

```bash
# On the node:
free -h
top -o %MEM           # Sort by memory usage
ps aux --sort=-%mem | head -20

# Check what's using memory
sudo smem -t -k -c "pid user command swap uss pss rss"
```

### Resolution

```bash
# Find memory-hungry processes
ps aux --sort=-%mem | head -10

# Check container memory usage
sudo crictl stats

# Evict pods (done automatically by kubelet)
# Or manually cordon and drain:
kubectl cordon <node>
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data
```

## PID Pressure

### Symptoms

```bash
kubectl describe node <node>
# Shows: PIDPressure   True
```

### Diagnosis

```bash
# Check current PID count
ps aux | wc -l
cat /proc/sys/kernel/pid_max      # Max PIDs allowed

# Find processes by count
ps aux | awk '{print $1}' | sort | uniq -c | sort -rn | head

# Check container PID usage
for id in $(sudo crictl ps -q); do
  echo "Container $id: $(sudo crictl inspect $id | jq '.info.pid')"
done
```

### Resolution

```bash
# Find containers spawning many processes
sudo crictl stats

# Increase PID limit if needed
echo 65536 > /proc/sys/kernel/pid_max

# Or in sysctl.conf for persistence
echo "kernel.pid_max = 65536" >> /etc/sysctl.conf
sysctl -p
```

## Node Drain and Cordon

### When to Use

```bash
# Cordon: Mark node unschedulable (no new pods)
kubectl cordon <node-name>

# Drain: Evict all pods from node
kubectl drain <node-name> --ignore-daemonsets --delete-emptydir-data

# Uncordon: Mark node schedulable again
kubectl uncordon <node-name>
```

### Drain Options

```bash
# Basic drain (may fail due to DaemonSets, local storage)
kubectl drain <node>

# Ignore DaemonSets
kubectl drain <node> --ignore-daemonsets

# Delete emptyDir volumes
kubectl drain <node> --delete-emptydir-data

# Force delete pods (not managed by controller)
kubectl drain <node> --force

# Typical production drain
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data --force

# With timeout
kubectl drain <node> --timeout=60s
```

## Interview Questions

**Q: A node shows NotReady status. How do you troubleshoot?**
> 1. `kubectl describe node` to check conditions and events. 2. SSH to the node. 3. Check kubelet: `systemctl status kubelet`, `journalctl -u kubelet`. 4. Check container runtime: `systemctl status containerd`. 5. Check system resources: disk, memory, PIDs.

**Q: What are the node conditions and what do they mean?**
> Ready (kubelet healthy), MemoryPressure, DiskPressure, PIDPressure, NetworkUnavailable. A node is Ready when Ready=True and all pressure conditions are False. When pressure conditions become True, the node starts evicting pods.

**Q: The kubelet isn't starting. How do you debug it?**
> 1. `systemctl status kubelet` to see if it's running. 2. `journalctl -u kubelet` to see error logs. 3. Common causes: expired certificates, missing config, container runtime down, wrong API server address. 4. Try running kubelet manually to see errors: `kubelet --config=/var/lib/kubelet/config.yaml`.

**Q: How do you safely remove a node for maintenance?**
> 1. `kubectl cordon <node>` to prevent new pods. 2. `kubectl drain <node> --ignore-daemonsets --delete-emptydir-data` to evict existing pods. 3. Perform maintenance. 4. `kubectl uncordon <node>` when ready.

**Q: What causes DiskPressure and how do you fix it?**
> DiskPressure occurs when node disk usage exceeds threshold (typically 85%). Causes: too many images, logs, or container data. Fix: clean unused images (`crictl rmi --prune`), clean logs, remove unused containers. Check `/var/lib/docker`, `/var/lib/containerd`, and `/var/log`.

**Q: A node keeps going NotReady intermittently. What could cause this?**
> Network issues between node and control plane, kubelet crashes, resource exhaustion causing kubelet to be slow responding. Check kubelet logs for patterns, check node resources, check network connectivity to API server.

## Quick Reference

```bash
# Node status
kubectl get nodes -o wide
kubectl describe node <node>
kubectl top node <node>

# On the node
sudo systemctl status kubelet
sudo systemctl status containerd
sudo journalctl -u kubelet -n 100

# Check resources
df -h                    # Disk
free -h                  # Memory
ps aux | wc -l           # PIDs

# Container runtime
sudo crictl ps -a
sudo crictl info
sudo crictl images

# Node maintenance
kubectl cordon <node>
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data
kubectl uncordon <node>

# Cleanup
sudo crictl rmi --prune
sudo docker system prune -a
sudo journalctl --vacuum-time=2d
```
