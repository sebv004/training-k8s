# Solution: Lab XX - [Title]

## Root Cause
[Describe what was wrong with the configuration/deployment]

## Diagnosis Steps
1. [First command to run to start investigation]
   ```bash
   kubectl get pods -n lab-xx
   ```

2. [Second command to dig deeper]
   ```bash
   kubectl describe pod <pod-name> -n lab-xx
   ```

3. [Additional investigation if needed]
   ```bash
   kubectl logs <pod-name> -n lab-xx
   ```

## Fix
```bash
[Commands to fix the issue]
```

## Explanation
[Explain why the issue occurred and what the fix does]

[Any additional context about why this is a common issue or what to watch out for]

## Verification
```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 and show a success message.
