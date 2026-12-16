# Lab 6: Troubleshooting

This is what interviews and on-call shifts are really about. Six apps are broken in six different ways.
**Diagnose each one using only kubectl** before you read the answers or look in broken.yaml.

```bash
cd ~/k8s-learning/06-troubleshooting
kubectl apply -f broken.yaml
kubectl get pods,svc -n broken
```

## The method (use it every time)
1. `kubectl get pods` → what is the **STATUS**? How many **RESTARTS**? Is it **READY**?
2. `kubectl describe pod <pod>` → read **Events** at the bottom
3. `kubectl logs <pod>` (and `--previous` if it restarted)
4. `kubectl get events --sort-by=.lastTimestamp`
5. Networking problem? `kubectl get endpointslices`, then test from a busybox pod
6. Fix it, apply, and confirm

## Status → usual cause
| Status | Usually means | Look at |
|---|---|---|
| `ImagePullBackOff` / `ErrImagePull` | Wrong image name or tag, private registry without credentials | describe → Events |
| `CrashLoopBackOff` | The app starts, then exits or crashes | `logs --previous` |
| `Pending` | No node can fit it: resources, taints, nodeSelector, PVC not bound | describe → Events |
| `CreateContainerConfigError` | A ConfigMap or Secret it references is missing | describe → Events |
| `OOMKilled` | Went over its memory limit | describe → Last State |
| Running but `0/1` READY | Readiness probe failing | describe → Events |
| Running, Ready, but Service doesn't work | Service selector doesn't match, wrong targetPort | `get endpointslices` |

## Your tasks
Fix all six (with `kubectl edit`, `kubectl set ...`, or by editing a copy of the YAML).
You're done when `kubectl get pods -n broken` shows everything Running and Ready, and
`kubectl run tmp -n broken --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- http://app4` returns the nginx page.

Time yourself. Under 30 minutes for all six is interview-ready.

## Clean up
```bash
kubectl delete namespace broken
```

---

<details>
<summary><b>Answers (no peeking)</b></summary>

1. **app1 — ImagePullBackOff.** Typo in the tag `nginx:1.27-alpinee`.
   Fix: `kubectl set image deploy/app1 -n broken web=nginx:1.27-alpine`
2. **app2 — CrashLoopBackOff.** The command exits with code 1. `kubectl logs --previous` shows it can't find `/config/settings.ini`.
   Fix: change the command to something that keeps running, for example `["sh","-c","sleep 3600"]`. In real life, you'd mount the missing config file.
3. **app3 — Pending.** It requests 64Gi of memory. Events: `Insufficient memory`.
   Fix: lower the request to `64Mi`.
4. **app4 — Pods fine, Service broken.** The Service selector `app: shopp` doesn't match the pod label `app: shop`. `kubectl get endpointslices -n broken` shows no endpoints.
   Fix: `kubectl edit svc app4 -n broken` → selector `app: shop`.
5. **app5 — Running but 0/1 READY.** The readiness probe hits `/healthz`, which nginx doesn't serve (404).
   Fix: change the probe path to `/`.
6. **app6 — CreateContainerConfigError.** The ConfigMap `app6-settings` doesn't exist.
   Fix: `kubectl create configmap app6-settings -n broken --from-literal=MODE=prod`. The pod starts on its next retry.

</details>
