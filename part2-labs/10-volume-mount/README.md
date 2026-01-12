# Lab 10: Volume Mount Failure - Wrong subPath

## Support Ticket

**Priority:** High
**Reported:** 4:20 PM
**Reporter:** Application team

### Description

"App crashing on startup, config file not found. We deployed the new version of our app but it keeps failing with 'config.yaml: no such file or directory'. The ConfigMap looks correct to us."

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods in CrashLoopBackOff
- ConfigMap exists and has data in it
- Logs show the app can't find its config file

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-10
- Resources: configmap/app-config, deployment/app

## Your Task

1. Investigate why the app can't find the config file
2. Identify the root cause
3. Fix the problem
4. Verify the application is running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
The app expects a file at /etc/app/config.yaml. Is that file actually there?
</details>

<details>
<summary>Hint 2</summary>
Check how the ConfigMap is mounted. Look at the volumeMount configuration, especially the subPath field.
</details>

<details>
<summary>Hint 3</summary>
Compare the subPath value in the volumeMount with the actual key name in the ConfigMap.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
