# Ingress

Ingress manages external HTTP/HTTPS access to services. It provides L7 routing (host/path-based), TLS termination, and name-based virtual hosting.

## Key Concept

Ingress requires two components:
1. **Ingress resource**: Your routing rules (YAML)
2. **Ingress controller**: The implementation that enforces rules (nginx, traefik, etc.)

Without an Ingress controller, Ingress resources do nothing.

## Ingress Resource

Basic structure:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  ingressClassName: nginx  # Required in K8s 1.18+
  rules:
    - host: myapp.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-service
                port:
                  number: 80
```

## Path Types

| Type | Behavior | Example |
|------|----------|---------|
| `Prefix` | Matches path prefix | `/api` matches `/api`, `/api/users` |
| `Exact` | Exact match only | `/api` only matches `/api` |
| `ImplementationSpecific` | Controller dependent | Varies |

## Routing Patterns

### Path-based Routing

Route different paths to different services:

```yaml
spec:
  rules:
    - host: myapp.example.com
      http:
        paths:
          - path: /api
            pathType: Prefix
            backend:
              service:
                name: api-service
                port:
                  number: 80
          - path: /
            pathType: Prefix
            backend:
              service:
                name: frontend-service
                port:
                  number: 80
```

### Host-based Routing

Route different hosts to different services:

```yaml
spec:
  rules:
    - host: api.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: api-service
                port:
                  number: 80
    - host: web.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: web-service
                port:
                  number: 80
```

## TLS Configuration

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: tls-ingress
spec:
  tls:
    - hosts:
        - myapp.example.com
      secretName: myapp-tls  # Must contain tls.crt and tls.key
  rules:
    - host: myapp.example.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-service
                port:
                  number: 80
```

Create TLS secret:
```bash
kubectl create secret tls myapp-tls \
  --cert=tls.crt \
  --key=tls.key
```

## Default Backend

Catch-all for unmatched requests:

```yaml
spec:
  defaultBackend:
    service:
      name: default-service
      port:
        number: 80
  rules:
    # ... specific rules
```

## Common Ingress Controllers

| Controller | Notes |
|------------|-------|
| nginx-ingress | Most common, two versions (kubernetes/ingress-nginx vs nginxinc/kubernetes-ingress) |
| Traefik | Good for dynamic config, built-in dashboard |
| HAProxy | High performance |
| Contour | Envoy-based |
| AWS ALB | AWS-specific |

## Ingress Class

Specifies which controller handles the Ingress:

```yaml
apiVersion: networking.k8s.io/v1
kind: IngressClass
metadata:
  name: nginx
  annotations:
    ingressclass.kubernetes.io/is-default-class: "true"
spec:
  controller: k8s.io/ingress-nginx
```

Reference in Ingress:
```yaml
spec:
  ingressClassName: nginx
```

## Common Annotations (nginx)

```yaml
metadata:
  annotations:
    # Rewrite path
    nginx.ingress.kubernetes.io/rewrite-target: /

    # SSL redirect
    nginx.ingress.kubernetes.io/ssl-redirect: "true"

    # Rate limiting
    nginx.ingress.kubernetes.io/limit-rps: "10"

    # Proxy settings
    nginx.ingress.kubernetes.io/proxy-body-size: "10m"
    nginx.ingress.kubernetes.io/proxy-connect-timeout: "60"
```

## Interview Questions

**Q: What's the difference between Ingress and LoadBalancer Service?**
- LoadBalancer: L4 (TCP/UDP), one service per external IP
- Ingress: L7 (HTTP/HTTPS), multiple services behind one IP via routing

**Q: Do you need an Ingress controller?**
- Yes. Ingress resources are just configuration. The controller implements the routing.

**Q: How does TLS termination work with Ingress?**
- TLS terminates at the Ingress controller
- Traffic between controller and backend services is typically unencrypted (within cluster)
- Backend services see plain HTTP

**Q: What happens if no Ingress rule matches?**
- Returns 404 (or defaultBackend if configured)

**Q: How do you debug Ingress issues?**
1. Check Ingress controller pods are running
2. Verify Ingress resource: `kubectl describe ingress`
3. Check backend service and endpoints exist
4. Review controller logs: `kubectl logs -n ingress-nginx <controller-pod>`

## Common Mistakes

1. **No Ingress controller**: Ingress resources created but nothing happens
2. **Wrong ingressClassName**: Using deprecated annotation instead of `spec.ingressClassName`
3. **Missing host header**: Testing with IP instead of hostname won't match host rules
4. **Path order**: More specific paths should come before less specific
5. **Service port mismatch**: Backend port must match service port (not targetPort)

## Quick Reference

```bash
# Install nginx ingress controller (kind)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# Check ingress controller status
kubectl get pods -n ingress-nginx

# View ingress resources
kubectl get ingress
kubectl describe ingress my-ingress

# Test with host header
curl -H "Host: myapp.example.com" http://<ingress-ip>/

# Check ingress controller logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx
```

## Ingress vs Gateway API

Gateway API is the successor to Ingress with:
- More expressive routing
- Role-based resource model
- Better support for TCP/UDP
- Standardized across implementations

For CKA, focus on Ingress. Gateway API is newer and may appear in future exams.
