# Solution: Lab 16 - Scheduler Static Pod Manifest Error

## Root Cause

The kube-scheduler static pod manifest has a typo in the image name: `kube-schedulerrrr` instead of `kube-scheduler`. This prevents the scheduler container from starting, so no pods can be scheduled to nodes.

## Diagnosis Steps

### 1. Check pending pods

```bash
kubectl get pods -n lab-16
```

Output shows pods stuck in `Pending` state:
```
NAME                        READY   STATUS    RESTARTS   AGE
test-app-xxxxx-yyyyy        0/1     Pending   0          5m
```

### 2. Describe the pod

```bash
kubectl describe pod -l app=test-app -n lab-16
```

Look at the **Events** section at the bottom. You'll notice there are **no scheduling events** - no "Scheduled" or "FailedScheduling" messages. This is suspicious because normally the scheduler immediately tries to place the pod.

### 3. Check kube-system pods

```bash
kubectl get pods -n kube-system
```

You'll notice the scheduler pod is in an error state or missing:
```
NAME                                         READY   STATUS             RESTARTS   AGE
kube-scheduler-kind-control-plane            0/1     ImagePullBackOff   0          5m
```

The `ImagePullBackOff` tells us there's an issue pulling the scheduler image.

### 4. Describe the scheduler pod

```bash
kubectl describe pod -n kube-system -l component=kube-scheduler
```

Look for the image name in the Container section - you'll see the typo:
```
Image: registry.k8s.io/kube-schedulerrrr:v1.x.x
```

### 5. Access the control plane node

Since this is a static pod issue, we need to look at the manifest on the node itself:

```bash
docker exec -it kind-control-plane bash
```

### 6. Check static pod manifests

Inside the node:

```bash
cat /etc/kubernetes/manifests/kube-scheduler.yaml | grep image
```

Output shows the typo:
```
    image: registry.k8s.io/kube-schedulerrrr:v1.31.0
```

### 7. Alternative: Use crictl to inspect

Still inside the node, you can use `crictl` to see container status:

```bash
crictl ps -a | grep scheduler
```

This will show the scheduler container in a failed state or not present at all.

Check the image pull errors:

```bash
crictl images | grep scheduler
```

## Fix

### Option 1: Edit the manifest directly (recommended)

Inside the control plane node:

```bash
# Fix the typo
sed -i 's/kube-schedulerrrr/kube-scheduler/g' /etc/kubernetes/manifests/kube-scheduler.yaml
```

The kubelet watches this directory and will automatically restart the pod with the corrected manifest.

### Option 2: Use vi/nano to edit

```bash
vi /etc/kubernetes/manifests/kube-scheduler.yaml
# Find the image line and change 'kube-schedulerrrr' to 'kube-scheduler'
# Save and exit
```

### Exit the node

```bash
exit
```

### Wait for recovery

The scheduler should start within 30-60 seconds. Verify:

```bash
kubectl get pods -n kube-system | grep scheduler
```

Once the scheduler is running, pending pods will automatically be scheduled.

## Key Concepts

### Static Pods

Static pods are managed directly by the kubelet on each node, not by the API server. They're defined in:
- `/etc/kubernetes/manifests/` (default location)

Control plane components run as static pods:
- kube-apiserver
- kube-controller-manager
- kube-scheduler
- etcd

### Debugging When kubectl Works

When kubectl still works (API server is up), you can diagnose static pod issues by:
1. Checking pod status in kube-system
2. Describing the failing pod
3. Then accessing the node for manifest inspection

### Using crictl

`crictl` is the standard CLI for CRI-compatible container runtimes (like containerd). Inside a kind node:

```bash
# List all containers (including stopped)
crictl ps -a

# Check container logs
crictl logs <container-id>

# List images
crictl images

# Pull an image manually
crictl pull <image>
```

### Kubelet Static Pod Behavior

- Kubelet watches `/etc/kubernetes/manifests/` for changes
- When a manifest is modified, kubelet restarts the pod
- If a manifest is removed, the pod is terminated
- Static pods have a suffix with the node name (e.g., `kube-scheduler-kind-control-plane`)

## Key Interview Points

1. **Static pods** are managed by kubelet, not the API server
2. **Control plane components** (scheduler, controller-manager, api-server, etcd) are static pods in kubeadm clusters
3. **Pending pods with no events** often indicate scheduler failure
4. **docker exec** or **ssh** to access nodes when debugging infrastructure
5. **crictl** is the standard container CLI inside Kubernetes nodes (not docker)
6. Editing a static pod manifest triggers an automatic restart by kubelet

## Verification

```bash
./verify.sh
```

Expected: Lab 16 PASSED!
