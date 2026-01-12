# Workloads & Scheduling

**CKA Exam Weight: 15%**

This domain covers how Kubernetes runs and manages application workloads, including pod lifecycle, controllers, and scheduling decisions.

## Topics Covered

| Topic | File | Key Concepts |
|-------|------|--------------|
| Pods | [pods.md](pods.md) | Lifecycle, multi-container patterns, init containers |
| Deployments | [deployments.md](deployments.md) | Rolling updates, rollbacks, scaling strategies |
| ReplicaSets & DaemonSets | [replicasets-daemonsets.md](replicasets-daemonsets.md) | Controller mechanics, use cases |
| Jobs & CronJobs | [jobs-cronjobs.md](jobs-cronjobs.md) | Batch processing, scheduling syntax |
| Scheduling | [scheduling.md](scheduling.md) | Node selection, affinity, taints/tolerations |
| Resources | [resources.md](resources.md) | Requests, limits, QoS, quotas |

## Quick Navigation

**Pod Fundamentals:**
- [Pod lifecycle and phases](pods.md#pod-lifecycle)
- [Multi-container patterns](pods.md#multi-container-patterns)
- [Init containers](pods.md#init-containers)

**Workload Controllers:**
- [Deployment strategies](deployments.md#deployment-strategies)
- [Rollback operations](deployments.md#rollbacks)
- [DaemonSet scheduling](replicasets-daemonsets.md#daemonsets)
- [Job parallelism](jobs-cronjobs.md#job-parallelism)

**Scheduling & Resources:**
- [Node affinity rules](scheduling.md#node-affinity)
- [Taints and tolerations](scheduling.md#taints-and-tolerations)
- [QoS classes](resources.md#qos-classes)
- [ResourceQuotas](resources.md#resourcequotas)

## Study Tips

1. **Master the basics first**: Understand pod lifecycle before diving into controllers
2. **Practice kubectl imperative commands**: Many exam tasks are faster with `kubectl create` and `kubectl run`
3. **Know the YAML structure**: Be able to write deployment and job specs from memory
4. **Understand controller relationships**: Deployment -> ReplicaSet -> Pod hierarchy
5. **Scheduling is high-value**: Affinity, taints, and tolerations appear frequently in interviews
6. **Resource management**: QoS classes and their implications are common interview topics

## Essential Commands

```bash
# Quick pod/deployment creation
kubectl run nginx --image=nginx --dry-run=client -o yaml
kubectl create deployment nginx --image=nginx --replicas=3

# Scaling and updates
kubectl scale deployment nginx --replicas=5
kubectl set image deployment/nginx nginx=nginx:1.19

# Rollback operations
kubectl rollout history deployment/nginx
kubectl rollout undo deployment/nginx --to-revision=2

# Resource inspection
kubectl describe pod <pod-name>
kubectl get pods -o wide
kubectl top pods
```
