# Solution: Lab 20 - Worker Node Complete Failure

## Root Cause

The worker node's underlying infrastructure (Docker container in kind) was stopped, simulating a complete hardware or VM failure. This is different from a kubelet issue - the entire machine is down.

## Why This Is Different from Lab 18

| Lab 18 (Kubelet Issue) | Lab 20 (Node Failure) |
|----------------------|----------------------|
| kubelet stopped | Entire node stopped |
| Can `docker exec` into node | Cannot `docker exec` |
| Node shows NotReady | Node shows NotReady/Unknown |
| Fix inside the node | Fix at infrastructure level |
| `systemctl start kubelet` | `docker start kind-worker` |

## What Happens During Node Failure

1. **T+0s**: Node stops (VM crash, power failure, etc.)
2. **T+10s**: API server stops receiving heartbeats from kubelet
3. **T+40s**: Node controller marks node as NotReady
4. **T+60s**: Node status changes to Unknown
5. **T+5m** (default): Pod eviction begins for pods on the failed node
6. **Later**: Pods rescheduled to healthy nodes (if Deployment/ReplicaSet)

Note: kind clusters have shorter timeouts for faster lab completion.

## Diagnosis Steps

### 1. Check node status

```bash
kubectl get nodes
```

Output shows:
```
NAME                 STATUS     ROLES           AGE   VERSION
kind-control-plane   Ready      control-plane   1h    v1.31.0
kind-worker          NotReady   <none>          1h    v1.31.0
```

Or later:
```
NAME                 STATUS     ROLES           AGE   VERSION
kind-control-plane   Ready      control-plane   1h    v1.31.0
kind-worker          Unknown    <none>          1h    v1.31.0
```

### 2. Describe the node

```bash
kubectl describe node kind-worker
```

Look at conditions:
```
Conditions:
  Type             Status    LastHeartbeatTime                 ...
  Ready            Unknown   2024-01-15T10:30:00Z              Kubelet stopped posting node status
```

### 3. Try to access the node

```bash
docker exec -it kind-worker bash
```

**This fails!** The container isn't running.

### 4. Check Docker containers

```bash
docker ps --filter "name=kind"
```

Output shows only control-plane:
```
CONTAINER ID   IMAGE          NAMES
abc123...      kindest/node   kind-control-plane
```

The worker is missing from running containers!

### 5. Check all containers (including stopped)

```bash
docker ps -a --filter "name=kind"
```

Now you see:
```
CONTAINER ID   IMAGE          STATUS                     NAMES
abc123...      kindest/node   Up 1 hour                  kind-control-plane
def456...      kindest/node   Exited (137) 5 min ago     kind-worker
```

The worker container has exited!

### 6. Check pod status

```bash
kubectl get pods -n lab-20 -o wide
```

You may see pods in Unknown or Terminating state:
```
NAME                       READY   STATUS      RESTARTS   AGE   NODE
web-app-xxxxx-yyyyy        1/1     Unknown     0          10m   kind-worker
web-app-xxxxx-zzzzz        1/1     Running     0          10m   kind-control-plane
```

## Fix

### Start the node container

```bash
docker start kind-worker
```

### Verify container is running

```bash
docker ps --filter "name=kind-worker"
```

### Wait for node to rejoin cluster

The kubelet inside the container will automatically:
1. Start up
2. Reconnect to the API server
3. Report node status
4. Node transitions back to Ready

```bash
# Watch node status
kubectl get nodes -w
```

After 30-60 seconds:
```
NAME                 STATUS   ROLES           AGE   VERSION
kind-control-plane   Ready    control-plane   1h    v1.31.0
kind-worker          Ready    <none>          1h    v1.31.0
```

## Key Concepts

### Node Failure Detection

Kubernetes detects node failures through:

1. **kubelet heartbeats**: kubelet sends node status updates every 10s (default)
2. **Node controller**: watches for missing heartbeats
3. **Grace period**: 40s before marking node NotReady
4. **Unknown transition**: If no updates for longer, status becomes Unknown

### Pod Eviction After Node Failure

When a node fails:

1. **Immediately**: Pods become unreachable but status not updated
2. **After grace period**: Node marked NotReady/Unknown
3. **After eviction timeout**: Pods marked for deletion (default 5 minutes)
4. **Rescheduling**: Controller creates replacement pods on healthy nodes

### Checking Infrastructure

For kind clusters:
```bash
# List all kind containers
docker ps -a --filter "name=kind"

# Check container logs
docker logs kind-worker

# Start stopped container
docker start kind-worker

# Stop container (simulate failure)
docker stop kind-worker
```

For production VMs:
```bash
# Check VM status (cloud-specific)
aws ec2 describe-instances --instance-ids i-xxx
gcloud compute instances describe vm-name
az vm show --name vm-name

# Start VM
aws ec2 start-instances --instance-ids i-xxx
gcloud compute instances start vm-name
az vm start --name vm-name
```

### Understanding Node Status Conditions

```bash
kubectl get node kind-worker -o jsonpath='{.status.conditions}' | jq
```

Key conditions:
- **Ready**: Overall node health
- **MemoryPressure**: Low memory
- **DiskPressure**: Low disk
- **PIDPressure**: Too many processes
- **NetworkUnavailable**: Network issues

### Forced Pod Deletion

If pods are stuck in Terminating after node recovery:

```bash
# Force delete stuck pods
kubectl delete pod <pod-name> -n <namespace> --grace-period=0 --force
```

**Warning**: Only use this when you're sure the pod is not actually running!

## Key Interview Points

1. **Node failure != kubelet failure** - infrastructure may be completely down
2. **Check at infrastructure level** when you can't access a node
3. **Node controller** handles failure detection and pod eviction
4. **Pods are not immediately rescheduled** - there's a grace period
5. **kubelet auto-reconnects** when the node comes back up
6. **kind uses Docker containers** as nodes - `docker start/stop` controls them
7. In production, check **cloud provider console** for VM status

## Production Considerations

### Faster Failure Detection

For production, consider tuning:

```yaml
# In kubelet config
nodeStatusUpdateFrequency: 10s  # How often kubelet reports status

# In controller-manager
node-monitor-grace-period: 40s   # Time before marking NotReady
pod-eviction-timeout: 5m         # Time before evicting pods
```

### Node Problem Detector

Consider running node-problem-detector to detect:
- Kernel issues
- Container runtime problems
- Disk issues
- Network problems

### High Availability

For critical workloads:
- Use **multiple replicas** spread across nodes
- Configure **pod anti-affinity** to prevent co-location
- Set up **pod disruption budgets** for controlled eviction
- Consider **node pools** for workload isolation

### Monitoring

Monitor for:
- Node Ready status changes
- Pod eviction events
- kubelet health metrics
- Infrastructure-level metrics (VM status, disk, network)

## Verification

```bash
./verify.sh
```

Expected: Lab 20 PASSED!
