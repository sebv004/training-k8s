# Security Domain

## Overview

Security in Kubernetes encompasses authentication, authorization (RBAC), secrets management, pod security, and admission control. These topics fall under the **Cluster Architecture, Installation & Configuration** domain in CKA but are critical enough to warrant dedicated study.

## Topics

| Topic | Key Focus |
|-------|-----------|
| [RBAC](rbac.md) | Roles, RoleBindings, permission patterns |
| [Service Accounts](service-accounts.md) | Pod identity, token mounting, RBAC integration |
| [Security Contexts](security-contexts.md) | Pod/container security settings, capabilities |
| [Secrets](secrets.md) | Secret types, mounting, encryption at rest |
| [Admission Controllers](admission-controllers.md) | Request validation and mutation |

## Exam Relevance

- **RBAC is heavily tested** - expect questions on creating Roles/RoleBindings for specific permissions
- Service accounts often appear in troubleshooting scenarios
- Security contexts may appear in pod creation tasks
- Secrets commonly combined with pod/deployment questions

## Study Tips

1. **Master RBAC first** - it's the most frequently tested security topic
2. Practice the full RBAC workflow: create Role → create RoleBinding → verify with `kubectl auth can-i`
3. Know the difference between namespace-scoped (Role/RoleBinding) and cluster-scoped (ClusterRole/ClusterRoleBinding)
4. Understand when pods need custom ServiceAccounts vs default
5. Remember: Secrets are base64-encoded, not encrypted (by default)

## Quick Reference Commands

```bash
# RBAC
kubectl create role pod-reader --verb=get,list,watch --resource=pods
kubectl create rolebinding bob-reader --role=pod-reader --user=bob
kubectl auth can-i get pods --as bob

# Service Accounts
kubectl create serviceaccount my-sa
kubectl get sa -A

# Secrets
kubectl create secret generic my-secret --from-literal=password=secret123
kubectl get secrets

# Check admission controllers (requires API server access)
kubectl exec -n kube-system kube-apiserver-<node> -- kube-apiserver -h | grep enable-admission
```

## Common Interview Topics

- Explain the difference between Role and ClusterRole
- How does RBAC authorization work in Kubernetes?
- What happens if no Role grants a permission?
- How are ServiceAccount tokens mounted into pods?
- What's the security risk of base64-encoded secrets?
