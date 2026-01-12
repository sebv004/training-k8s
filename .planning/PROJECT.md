# K8s Interview Training

## Vision

A comprehensive Kubernetes training program designed to prepare CKA-certified professionals for DevOps interview exams. The training bridges the gap between having a certification and being interview-ready by combining theoretical refresher content with realistic hands-on troubleshooting scenarios.

The target user already holds CKA certification but needs to sharpen their knowledge before facing technical interviews. This isn't about learning K8s from scratch — it's about being confident, fast, and sharp when put on the spot.

## Problem

CKA certification proves foundational knowledge, but interviews often test practical troubleshooting under pressure. Candidates who passed CKA months ago may have forgotten nuances, and certification exams differ from real interview scenarios where you're asked to diagnose and fix broken clusters.

There's a gap between "I passed CKA" and "I can confidently troubleshoot any K8s issue thrown at me in an interview." This training fills that gap.

## Success Criteria

How we know this worked:

- [ ] Part 1 covers all CKA curriculum domains in a concise, refresher format
- [ ] Part 2 provides 15 distinct, realistic support case scenarios
- [ ] Each scenario runs on kind with clear setup/teardown scripts
- [ ] Scenarios cover mixed real-world issues (pods, networking, storage, RBAC, etc.)
- [ ] Solutions provided with explanations of root cause and fix
- [ ] A user can go from "rusty CKA" to "interview-confident" by completing the training

## Scope

### Building
- **Part 1: CKA Theory Refresh**
  - Workloads & Scheduling (pods, deployments, jobs, scheduling)
  - Networking (services, ingress, NetworkPolicies, DNS)
  - Storage (PV, PVC, StorageClasses)
  - Security (RBAC, ServiceAccounts, SecurityContexts)
  - Cluster Architecture (etcd, control plane, kubelet)
  - Troubleshooting fundamentals (logs, events, describe)

- **Part 2: 15 Hands-On Support Cases**
  - Runnable on kind (Kubernetes in Docker)
  - Each scenario: broken state → diagnosis → fix
  - Mixed categories: pod failures, networking issues, storage problems, RBAC denials, scheduling failures, resource constraints
  - Setup scripts to create the broken state
  - Solution guides with root cause analysis

### Not Building
- Multi-cluster or GitOps content (no ArgoCD, Flux, federation)
- Cloud-specific features (no GKE/EKS/AKS specifics — pure K8s only)
- CKAD-specific app development patterns (focus stays on CKA ops)
- CKS security specialization content
- Video content or interactive UI

## Context

This is a greenfield project — no existing training material to build on.

The training is structured as documentation and scripts, not a web application. Part 1 is written theory content, Part 2 is hands-on labs using kind clusters that can be spun up locally.

Kind was chosen for labs because:
- Lightweight, runs anywhere Docker runs
- Easy to create/destroy clusters quickly
- Can simulate multi-node scenarios
- No cloud costs or credentials needed

## Constraints

- **Environment**: kind (Kubernetes in Docker) — all labs must work with kind
- **Pure K8s**: No cloud provider specific features or managed service assumptions

## Decisions Made

Key decisions from project exploration:

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Lab environment | kind | Lightweight, local, easy setup/teardown |
| Theory format | Written documentation | Quick refresh, scannable content |
| Lab format | Scripts + guides | Reproducible broken states with solutions |
| Scope | CKA-level only | Target audience already has CKA, not CKAD/CKS |

## Open Questions

Things to figure out during execution:

- [ ] Exact 15 scenarios to include (which failure modes are most interview-relevant?)
- [ ] How to structure theory refresh (by domain? by concept?)
- [ ] Single cluster vs multi-node kind setup for scenarios
- [ ] Difficulty progression (easy → hard, or random mix?)

---
*Initialized: 2026-01-12*
