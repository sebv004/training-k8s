# Troubleshooting Domain

## Overview

The Troubleshooting domain covers **30% of the CKA exam** - the highest weighted domain. This section focuses on diagnosing and resolving issues with applications, pods, nodes, networking, and control plane components.

**Why this domain matters most:** Troubleshooting skills demonstrate real-world Kubernetes competency. Interviewers often prioritize candidates who can systematically diagnose and fix cluster issues under pressure.

## Topics

| Topic | Key Focus |
|-------|-----------|
| [Debugging Pods](debugging-pods.md) | kubectl logs, describe, events, exec, ephemeral debug containers |
| [Pod Failures](pod-failures.md) | CrashLoopBackOff, ImagePullBackOff, Pending, OOMKilled states |
| [Node Issues](node-issues.md) | Node NotReady, conditions, kubelet, disk/memory/PID pressure |
| [Networking Debug](networking-debug.md) | Service connectivity, DNS failures, NetworkPolicy, endpoints |
| [Control Plane](control-plane.md) | API server, scheduler, controller-manager troubleshooting |
| [Commands Reference](commands-reference.md) | Quick reference of all troubleshooting commands |

## General Troubleshooting Methodology

Follow this systematic approach for any Kubernetes issue:

```
1. IDENTIFY    → What is the symptom? What's not working?
     ↓
2. GATHER      → Collect information (logs, events, describe)
     ↓
3. ISOLATE     → Where is the problem? (pod, node, network, control plane)
     ↓
4. ANALYZE     → What's the root cause?
     ↓
5. RESOLVE     → Apply the fix
     ↓
6. VERIFY      → Confirm the issue is resolved
```

### The "3-Step Quick Check"

For any failing pod or workload, always start with:

```bash
# Step 1: Check pod status and events
kubectl describe pod <pod-name> -n <namespace>

# Step 2: Check logs (current and previous)
kubectl logs <pod-name> -n <namespace>
kubectl logs <pod-name> -n <namespace> --previous

# Step 3: Check cluster events
kubectl get events -n <namespace> --sort-by='.lastTimestamp'
```

## Exam Relevance

- **Application troubleshooting** is the most common question type
- Expect scenarios requiring multi-step diagnosis
- Time pressure makes systematic approach critical
- Know which logs to check for each component type
- Understand the relationship between pods, services, and endpoints

## Study Tips

1. **Practice the methodology** - Don't jump to conclusions; follow the diagnostic steps
2. **Memorize common failure states** - Know what CrashLoopBackOff, ImagePullBackOff, Pending mean immediately
3. **Know where logs live**:
   - Pod logs: `kubectl logs`
   - Node logs: `journalctl -u kubelet`
   - Control plane: `/var/log/containers/` or `crictl logs`
4. **Master kubectl debug** - Ephemeral containers are increasingly important
5. **Practice DNS debugging** - Many "service not working" issues are DNS-related
6. **Understand the event timeline** - Events tell the story of what happened

## Quick Reference Commands

```bash
# Pod troubleshooting
kubectl get pods -A                          # All pods across namespaces
kubectl describe pod <pod> -n <ns>           # Detailed pod info with events
kubectl logs <pod> -n <ns>                   # Current logs
kubectl logs <pod> -n <ns> --previous        # Previous container logs
kubectl logs <pod> -n <ns> -c <container>    # Specific container logs

# Events (crucial for troubleshooting)
kubectl get events -n <ns> --sort-by='.lastTimestamp'
kubectl get events --field-selector type=Warning

# Node troubleshooting
kubectl get nodes -o wide
kubectl describe node <node>
kubectl top nodes                            # Resource usage (requires metrics-server)

# Network troubleshooting
kubectl get svc,ep -n <ns>                   # Services and endpoints together
kubectl run test --image=busybox --rm -it -- nslookup <service>

# Control plane
kubectl get pods -n kube-system
kubectl logs -n kube-system <component-pod>
crictl ps                                    # On node: container runtime status
```

## Common Interview Topics

- Walk through how you would troubleshoot a pod stuck in Pending state
- A service is not reachable - what's your debugging approach?
- How do you check if a node is healthy?
- What would cause a CrashLoopBackOff and how do you fix it?
- How do you troubleshoot DNS issues in a cluster?
- A deployment is not creating pods - where do you look?
- How do you debug a control plane component that's failing?

## Troubleshooting Decision Tree

```
Pod not running?
├── Status: Pending
│   ├── No nodes available → Check node conditions
│   ├── Insufficient resources → Check resource requests/limits
│   └── Image not found → Check imagePullSecrets, registry access
├── Status: CrashLoopBackOff
│   ├── Check logs → Application error
│   ├── Check previous logs → Startup failure
│   └── Check probes → Liveness probe killing container
├── Status: ImagePullBackOff
│   ├── Image doesn't exist → Verify image name/tag
│   ├── Private registry → Check imagePullSecrets
│   └── Network issue → Check node internet access
└── Status: Running but not working
    ├── Check service → Labels matching?
    ├── Check endpoints → Pods registered?
    └── Check NetworkPolicy → Traffic blocked?
```
