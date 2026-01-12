# Kubernetes Interview Training

## From CKA to Interview-Ready

A comprehensive training program designed to bridge the gap between CKA certification knowledge and real-world Kubernetes interview scenarios. This repository combines theory refreshers with hands-on support case simulations to build practical troubleshooting skills.

## Getting Started

### Prerequisites

- **CKA Certification** (or equivalent Kubernetes knowledge)
- **Docker** installed and running
- **kubectl** installed and configured

### Install kind

kind (Kubernetes in Docker) is required for the hands-on labs:

```bash
# Using Go
go install sigs.k8s.io/kind@latest

# Or using Homebrew (macOS/Linux)
brew install kind

# Or download binary directly
# See: https://kind.sigs.k8s.io/docs/user/quick-start/#installation
```

### Verify Your Setup

Run the sanity check to ensure everything works:

```bash
cd part2-labs/00-sanity-check
./setup.sh
# Diagnose and fix the simple issue
./teardown.sh
```

If the sanity check works, you're ready to start the training.

## What's Included

| Content | Description |
|---------|-------------|
| **6 Theory Domains** | CKA curriculum refresh covering Workloads, Networking, Storage, Security, Cluster Architecture, and Troubleshooting |
| **15 Hands-On Labs** | Real-world support case scenarios with broken clusters to diagnose and fix |

## Suggested Learning Path

1. **Start with Theory** - Review [Part 1: Theory](part1-theory/) to refresh core concepts
2. **Run Sanity Check** - Verify your environment works with lab 00
3. **Work Through Labs** - Complete [Part 2: Labs](part2-labs/) by category or in order
4. **Time Yourself** - Practice under interview pressure (aim for 10-15 min per lab)

## Structure

### Part 1: Theory Refresh
A systematic review of CKA domains with interview-focused explanations and key concepts. Covers all six CKA exam domains with emphasis on practical understanding.

### Part 2: Hands-On Labs
Real-world support case scenarios organized by failure category:
- Pod Failures (CrashLoop, OOM, ImagePull)
- Networking Issues (Services, DNS, NetworkPolicy)
- Storage Problems (PVC, PV, Mounts)
- RBAC/Security (Roles, ServiceAccounts)
- Scheduling Failures (Resources, Taints, Affinity)

## Navigation

- [Part 1: CKA Theory Refresh](part1-theory/)
- [Part 2: Hands-On Support Cases](part2-labs/)
- [Scripts](scripts/)
