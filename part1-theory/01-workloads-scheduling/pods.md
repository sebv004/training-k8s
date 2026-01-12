# Pods

The smallest deployable unit in Kubernetes. A pod represents one or more containers that share network and storage.

## Pod Lifecycle

### Pod Phases

| Phase | Description |
|-------|-------------|
| **Pending** | Pod accepted but containers not yet created. Includes image pulling and scheduling. |
| **Running** | Pod bound to node, at least one container running or starting. |
| **Succeeded** | All containers terminated successfully (exit code 0). Won't restart. |
| **Failed** | All containers terminated, at least one failed (non-zero exit or killed). |
| **Unknown** | Pod state cannot be determined (usually node communication failure). |

### Container States

- **Waiting**: Container not yet running (pulling image, applying secrets)
- **Running**: Container executing without issues
- **Terminated**: Container finished execution (check exit code)

### Restart Policies

```yaml
spec:
  restartPolicy: Always  # Default for Deployments
  # restartPolicy: OnFailure  # Common for Jobs
  # restartPolicy: Never  # For debugging
```

| Policy | Behavior |
|--------|----------|
| `Always` | Restart regardless of exit status (default) |
| `OnFailure` | Restart only on non-zero exit code |
| `Never` | Never restart the container |

## Multi-Container Patterns

### Sidecar Pattern

Extends main container functionality without modifying it.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web-with-logging
spec:
  containers:
  - name: web
    image: nginx
    volumeMounts:
    - name: logs
      mountPath: /var/log/nginx
  - name: log-shipper
    image: fluentd
    volumeMounts:
    - name: logs
      mountPath: /var/log/nginx
      readOnly: true
  volumes:
  - name: logs
    emptyDir: {}
```

**Use cases**: Log collection, monitoring agents, config reload, TLS proxies

### Ambassador Pattern

Proxy that handles external communication on behalf of main container.

```yaml
spec:
  containers:
  - name: app
    image: myapp
    # App connects to localhost:5432
  - name: db-proxy
    image: cloudsql-proxy
    # Proxy handles authentication to cloud database
```

**Use cases**: Database proxies, API gateways, service mesh sidecars

### Adapter Pattern

Transforms output from main container to a standard format.

**Use cases**: Log format standardization, metrics conversion, protocol translation

## Init Containers

Run to completion before app containers start. Useful for setup tasks.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app-with-init
spec:
  initContainers:
  - name: wait-for-db
    image: busybox
    command: ['sh', '-c', 'until nc -z db-service 5432; do sleep 2; done']
  - name: fetch-config
    image: curlimages/curl
    command: ['sh', '-c', 'curl -o /config/app.conf http://config-service/config']
    volumeMounts:
    - name: config
      mountPath: /config
  containers:
  - name: app
    image: myapp
    volumeMounts:
    - name: config
      mountPath: /config
  volumes:
  - name: config
    emptyDir: {}
```

### Init Container Rules

- Run sequentially (in order defined)
- Each must complete successfully before next starts
- If init container fails, pod restarts (respects restartPolicy)
- Changes to init containers trigger pod recreation
- Resource limits are handled differently (max of init vs sum of app containers)

## Probes

### Types of Probes

| Probe | Purpose | Failure Action |
|-------|---------|----------------|
| **livenessProbe** | Is container healthy? | Restart container |
| **readinessProbe** | Can container serve traffic? | Remove from service endpoints |
| **startupProbe** | Has container started? | Block other probes until success |

### Probe Mechanisms

```yaml
spec:
  containers:
  - name: app
    livenessProbe:
      httpGet:
        path: /healthz
        port: 8080
      initialDelaySeconds: 15
      periodSeconds: 10
      failureThreshold: 3
    readinessProbe:
      tcpSocket:
        port: 8080
      initialDelaySeconds: 5
      periodSeconds: 5
    startupProbe:
      exec:
        command:
        - cat
        - /tmp/ready
      failureThreshold: 30
      periodSeconds: 10
```

### Probe Configuration

| Field | Description | Default |
|-------|-------------|---------|
| `initialDelaySeconds` | Wait before first probe | 0 |
| `periodSeconds` | Probe frequency | 10 |
| `timeoutSeconds` | Probe timeout | 1 |
| `successThreshold` | Consecutive successes for healthy | 1 |
| `failureThreshold` | Consecutive failures for unhealthy | 3 |

## Interview Questions

**Q: What's the difference between a pod phase and container state?**
> Pod phase is the overall pod status. Container states are individual container statuses within the pod. A pod in "Running" phase might have containers in different states.

**Q: When would you use an init container vs a sidecar?**
> Init containers for one-time setup tasks (wait for dependencies, download configs). Sidecars for ongoing tasks alongside the main container (logging, proxying).

**Q: What happens when a liveness probe fails?**
> Container is killed and restarted according to restartPolicy. Readiness probe failure only removes the pod from service endpoints.

**Q: Can init containers have probes?**
> No. Init containers run to completion, so probes don't make sense. They either succeed or fail.

**Q: What's the difference between sidecar and ambassador patterns?**
> Sidecar adds functionality (logging, monitoring). Ambassador handles external communication (proxies, gateways). Ambassador is technically a specialized sidecar.

## Essential Commands

```bash
# Create pod quickly
kubectl run nginx --image=nginx
kubectl run nginx --image=nginx --dry-run=client -o yaml > pod.yaml

# Pod inspection
kubectl get pods -o wide
kubectl describe pod nginx
kubectl logs nginx
kubectl logs nginx -c sidecar  # Specific container

# Multi-container pod logs
kubectl logs nginx --all-containers=true
kubectl logs nginx -c init-container --previous

# Exec into container
kubectl exec -it nginx -- /bin/bash
kubectl exec -it nginx -c sidecar -- /bin/sh

# Pod debugging
kubectl get pod nginx -o yaml
kubectl get events --field-selector involvedObject.name=nginx
```

## Common Pitfalls

1. **Forgetting init container resources**: They count toward pod resource calculations
2. **Liveness probe too aggressive**: Setting low `initialDelaySeconds` can kill slow-starting apps
3. **Readiness without liveness**: Both are usually needed for production apps
4. **Shared PID namespace assumption**: Containers have separate PID namespaces by default
5. **EmptyDir persistence**: EmptyDir is deleted when pod is removed from node
6. **Init container image pull**: Uses same `imagePullPolicy` as app containers
