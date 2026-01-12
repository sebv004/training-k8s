# Services

Services provide stable networking for pods. Since pods are ephemeral (IPs change on restart), Services give a consistent way to reach them.

## Service Types

### ClusterIP (Default)

Internal-only IP accessible within the cluster. Most common type.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-service
spec:
  type: ClusterIP  # Default, can omit
  selector:
    app: my-app
  ports:
    - port: 80        # Service port
      targetPort: 8080 # Container port
```

**Use case**: Internal services (databases, caches, backend APIs)

### NodePort

Exposes service on each node's IP at a static port (30000-32767).

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-nodeport
spec:
  type: NodePort
  selector:
    app: my-app
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30080  # Optional, auto-assigned if omitted
```

**Access**: `<any-node-ip>:30080`

**Use case**: Development, testing, or when you need direct node access

### LoadBalancer

Provisions external load balancer (cloud provider dependent). Superset of NodePort.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-lb
spec:
  type: LoadBalancer
  selector:
    app: my-app
  ports:
    - port: 80
      targetPort: 8080
```

**Note**: On bare metal/kind, stays "pending" unless MetalLB or similar is installed.

**Use case**: Production external access in cloud environments

### ExternalName

Maps service to external DNS name. No proxying, just DNS CNAME.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: external-db
spec:
  type: ExternalName
  externalName: db.example.com
```

**Use case**: Reference external services with internal DNS names

## Headless Services

Set `clusterIP: None` to get DNS records for individual pod IPs instead of a single virtual IP.

```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-headless
spec:
  clusterIP: None
  selector:
    app: my-app
  ports:
    - port: 80
```

**DNS behavior**:
- Regular service: `my-service.default.svc.cluster.local` → single ClusterIP
- Headless service: `my-headless.default.svc.cluster.local` → returns all pod IPs

**Use case**: StatefulSets, databases needing direct pod access

## Endpoints

Endpoints are the actual pod IPs a Service routes to. Created automatically from selector.

```bash
# View endpoints
kubectl get endpoints my-service

# Manual endpoints (no selector)
kubectl get endpoints  # Shows NAME, ENDPOINTS, AGE
```

**Interview gotcha**: If endpoints are empty, the selector doesn't match any pods (check labels).

## Service Discovery

Two mechanisms:

### 1. DNS (Preferred)
```
<service-name>.<namespace>.svc.cluster.local
```

Examples:
- Same namespace: `my-service`
- Cross namespace: `my-service.other-namespace`
- Full: `my-service.default.svc.cluster.local`

### 2. Environment Variables
Injected into pods at startup:
```bash
MY_SERVICE_SERVICE_HOST=10.96.0.1
MY_SERVICE_SERVICE_PORT=80
```

**Limitation**: Only services existing before pod starts are injected.

## Session Affinity

Route requests from same client to same pod:

```yaml
spec:
  sessionAffinity: ClientIP
  sessionAffinityConfig:
    clientIP:
      timeoutSeconds: 10800  # 3 hours default
```

## Interview Questions

**Q: What's the difference between port, targetPort, and nodePort?**
- `port`: Service port (what clients connect to)
- `targetPort`: Container port (where traffic goes)
- `nodePort`: External port on nodes (NodePort/LoadBalancer only)

**Q: How would you expose a service externally without cloud LoadBalancer?**
- NodePort for direct access
- Ingress controller with NodePort/HostNetwork
- MetalLB for bare-metal LoadBalancer support

**Q: Why are my endpoints empty?**
- Selector doesn't match any pod labels
- No pods are in Ready state
- Pods are in different namespace (selectors are namespace-scoped)

**Q: When would you use a headless service?**
- StatefulSets needing stable network identities
- Client-side load balancing
- Service mesh integration
- Database clusters needing direct pod addressing

## Common Mistakes

1. **Selector mismatch**: Service selector must match pod labels exactly
2. **Wrong targetPort**: Must match container's listening port
3. **Expecting LoadBalancer on bare metal**: Stays pending without MetalLB
4. **Forgetting namespace in DNS**: Cross-namespace needs `svc.namespace`

## Quick Reference

```bash
# Create service imperatively
kubectl expose deployment my-app --port=80 --target-port=8080

# Create NodePort
kubectl expose deployment my-app --type=NodePort --port=80

# Check service details
kubectl describe svc my-service

# Test service connectivity
kubectl run tmp --image=busybox --rm -it --restart=Never -- wget -qO- my-service:80

# Debug endpoints
kubectl get endpoints my-service
```
