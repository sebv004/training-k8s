# Networking (Services & Networking Domain)

**CKA Exam Weight: 20%**

This domain covers Kubernetes networking fundamentals including Services, Ingress, NetworkPolicies, DNS, and the pod networking model. Networking questions are common in interviews because they test deep understanding of how Kubernetes connects workloads.

## Topics

| Topic | File | Key Concepts |
|-------|------|--------------|
| Services | [services.md](services.md) | ClusterIP, NodePort, LoadBalancer, ExternalName, headless, endpoints |
| Ingress | [ingress.md](ingress.md) | Ingress resources, controllers, path routing, TLS |
| Network Policies | [network-policies.md](network-policies.md) | Default deny, ingress/egress rules, selectors |
| DNS | [dns.md](dns.md) | CoreDNS, service discovery, debugging |
| Pod Networking | [pod-networking.md](pod-networking.md) | CNI model, pod-to-pod communication |

## Quick Navigation

- **"How do pods communicate?"** → [pod-networking.md](pod-networking.md)
- **"Service types and when to use them"** → [services.md](services.md)
- **"Exposing services externally"** → [ingress.md](ingress.md)
- **"Restricting traffic between pods"** → [network-policies.md](network-policies.md)
- **"DNS not resolving"** → [dns.md](dns.md)

## Study Tips

1. **Draw the flow**: Networking questions benefit from visualizing traffic paths (client → Service → Endpoints → Pod)

2. **Know the defaults**: By default, all pods can communicate with all other pods. NetworkPolicies are additive restrictions.

3. **Service discovery pattern**: `<service-name>.<namespace>.svc.cluster.local` - know this cold

4. **Common interview traps**:
   - Forgetting that NetworkPolicies are namespaced
   - Confusing Ingress (L7) with LoadBalancer Service (L4)
   - Not knowing how headless services differ from ClusterIP

5. **Debugging sequence**: For connectivity issues, check: Pod running → Service exists → Endpoints populated → NetworkPolicy allows → DNS resolves

## Essential Commands

```bash
# Service debugging
kubectl get svc
kubectl get endpoints <service-name>
kubectl describe svc <service-name>

# DNS debugging
kubectl run tmp --image=busybox --rm -it --restart=Never -- nslookup <service-name>

# NetworkPolicy inspection
kubectl get networkpolicy -A
kubectl describe networkpolicy <name>

# Network troubleshooting
kubectl exec -it <pod> -- curl <service-name>:<port>
kubectl exec -it <pod> -- wget -qO- <service-name>:<port>
```
