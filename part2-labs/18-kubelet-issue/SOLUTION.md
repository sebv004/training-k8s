# Solution: Lab 18 - Worker Node NotReady (Kubelet Issue)

## Root Cause

The kubelet service on the worker node was stopped. Without kubelet running, the node cannot send heartbeats to the API server, causing it to transition to NotReady status.

## Why This Matters

The **kubelet** is the primary node agent that runs on each Kubernetes node. Its responsibilities include:

- Registering the node with the API server
- Sending heartbeats to report node health
- Starting and managing pods assigned to the node
- Reporting pod status back to the API server
- Managing container lifecycle through the container runtime

When kubelet stops:
- Node transitions from Ready to NotReady (after ~40 seconds)
- Pods on the node eventually get evicted
- No new pods can be scheduled to the node
- Existing containers continue running but become "orphaned"

## Diagnosis Steps

### 1. Check node status

```bash
kubectl get nodes
```

Output shows:
```
NAME                 STATUS     ROLES           AGE   VERSION
kind-control-plane   Ready      control-plane   10m   v1.31.0
kind-worker          NotReady   <none>          10m   v1.31.0
```

### 2. Describe the NotReady node

```bash
kubectl describe node kind-worker
```

Look at the **Conditions** section:
```
Conditions:
  Type             Status  ...  Reason                       Message
  ----             ------  ...  ------                       -------
  Ready            False        KubeletNotReady              container runtime status check may not have completed yet
```

Or you might see:
```
  Ready            Unknown      NodeStatusUnknown            Kubelet stopped posting node status
```

The `Ready=False` or `Ready=Unknown` indicates the kubelet is not responding.

### 3. Access the worker node

```bash
docker exec -it kind-worker bash
```

### 4. Check kubelet status

Inside the node:

```bash
systemctl status kubelet
```

Output shows kubelet is stopped:
```
● kubelet.service - kubelet: The Kubernetes Node Agent
     Loaded: loaded (/etc/systemd/system/kubelet.service; enabled; ...)
     Active: inactive (dead) since ...
```

### 5. Check kubelet logs (optional)

```bash
journalctl -u kubelet --no-pager | tail -50
```

This shows kubelet's recent logs before it stopped.

## Fix

### Start kubelet

Inside the worker node:

```bash
systemctl start kubelet
```

### Verify kubelet is running

```bash
systemctl status kubelet
```

Should show:
```
● kubelet.service - kubelet: The Kubernetes Node Agent
     Loaded: loaded (/etc/systemd/system/kubelet.service; enabled; ...)
     Active: active (running) since ...
```

### Exit the node

```bash
exit
```

### Verify node is Ready

```bash
kubectl get nodes
```

The node should transition back to Ready within 10-30 seconds:
```
NAME                 STATUS   ROLES           AGE   VERSION
kind-control-plane   Ready    control-plane   15m   v1.31.0
kind-worker          Ready    <none>          15m   v1.31.0
```

## Key Concepts

### Node Health Reporting

Kubernetes nodes report their health through the **node status**:

1. **kubelet** sends heartbeats to the API server
2. **Node controller** monitors these heartbeats
3. If heartbeats stop, node transitions: Ready -> NotReady -> Unknown
4. Default timeout is 40 seconds (`node-monitor-grace-period`)

### Node Conditions

```bash
kubectl get node kind-worker -o jsonpath='{.status.conditions}' | jq
```

Key conditions:
- **Ready**: kubelet is healthy and ready to accept pods
- **MemoryPressure**: node is running low on memory
- **DiskPressure**: node is running low on disk space
- **PIDPressure**: too many processes running
- **NetworkUnavailable**: network is not configured correctly

### Common Kubelet Issues

| Symptom | Possible Cause | Diagnostic Command |
|---------|---------------|-------------------|
| kubelet stopped | Service crashed or stopped | `systemctl status kubelet` |
| kubelet crash loop | Configuration error | `journalctl -u kubelet` |
| kubelet can't start | Missing dependencies | `journalctl -u kubelet -f` |
| Node NotReady | Container runtime down | `systemctl status containerd` |

### systemctl Commands Reference

```bash
# Check service status
systemctl status kubelet

# Start a service
systemctl start kubelet

# Stop a service
systemctl stop kubelet

# Restart a service
systemctl restart kubelet

# Check if service is enabled at boot
systemctl is-enabled kubelet

# Enable service at boot
systemctl enable kubelet
```

### journalctl Commands Reference

```bash
# View kubelet logs
journalctl -u kubelet

# Follow logs in real-time
journalctl -u kubelet -f

# Show last 50 lines
journalctl -u kubelet --no-pager | tail -50

# Show logs since a time
journalctl -u kubelet --since "5 minutes ago"

# Show logs with priority (error and above)
journalctl -u kubelet -p err
```

## Key Interview Points

1. **kubelet** is the primary node agent running on every node
2. **Node health** depends on kubelet heartbeats to the API server
3. **NotReady nodes** cannot accept new pods and existing pods get evicted
4. Use **docker exec** or **ssh** to access nodes when debugging infrastructure
5. Use **systemctl** to manage system services like kubelet
6. Use **journalctl** to view service logs for troubleshooting
7. In production, kubelet issues often indicate:
   - Resource exhaustion (memory, disk)
   - Network connectivity problems
   - Container runtime failures
   - Kernel or OS-level issues

## Production Considerations

In production environments:

- **Monitor kubelet** health with metrics (kubelet_running_pods, etc.)
- **Set up alerts** for nodes going NotReady
- **Investigate quickly** - NotReady nodes can trigger pod eviction storms
- **Check for patterns** - if multiple nodes go NotReady, look for common causes
- **Kubelet configuration** lives in `/var/lib/kubelet/config.yaml`
- **Restart carefully** - kubelet restart causes brief pod disruption

## Verification

```bash
./verify.sh
```

Expected: Lab 18 PASSED!
