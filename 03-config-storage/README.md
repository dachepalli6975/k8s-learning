# Lab 3: Config and storage

Rule of thumb: **the image is the same in every environment, and config is injected at runtime.**
Non-secret settings go in ConfigMaps and sensitive values go in Secrets. Data that must survive a pod restart goes on a PersistentVolume.

```bash
cd ~/k8s-learning/03-config-storage
```

## 1. ConfigMaps
```bash
kubectl apply -f configmap.yaml
kubectl exec deploy/config-demo -- env | grep APP_
kubectl port-forward deploy/config-demo 8000:80 &
curl localhost:8000
```
Change the HTML without rebuilding the image:
```bash
kubectl edit configmap app-config      # change the <h1> text, then save and quit (vi: Esc, then :wq)
sleep 60; curl localhost:8000          # files from a ConfigMap update within about a minute
kubectl exec deploy/config-demo -- env | grep APP_   # env vars do NOT update...
kubectl rollout restart deploy/config-demo           # ...until the pods restart
kill %1
```

## 2. Secrets
Create a Secret from the command line, so the values never land in a YAML file in git:
```bash
kubectl create secret generic db-cred --from-literal=username=labuser --from-literal=password=lab-only-123
kubectl get secret db-cred -o yaml          # values are base64-encoded...
kubectl get secret db-cred -o jsonpath='{.data.password}' | base64 -d; echo   # ...not encrypted!
kubectl apply -f secret-pod.yaml
kubectl logs secret-demo
kubectl exec secret-demo -- cat /etc/db/password; echo
```
Interview point: base64 is **encoding, not encryption**. Real setups use RBAC to limit who can read Secrets,
turn on encryption at rest (EKS supports KMS), and store the real values in **AWS Secrets Manager**,
synced in with the External Secrets Operator or the Secrets Store CSI driver.

## 3. Persistent volumes
```bash
kubectl apply -f pvc.yaml
kubectl get pvc,pv                     # the claim is Bound to a volume that was created for it
kubectl exec writer -- tail -3 /data/log.txt
kubectl delete pod writer              # the pod dies...
kubectl apply -f pvc.yaml              # ...a new pod mounts the same claim
kubectl exec writer -- head -3 /data/log.txt   # the old lines are still there
kubectl get storageclass
```

## 4. StatefulSets
```bash
kubectl apply -f statefulset.yaml
kubectl get pods -l app=db -w          # created in order: db-0, then db-1, then db-2 (Ctrl+C)
kubectl get pvc                        # data-db-0, data-db-1, data-db-2
kubectl delete pod db-1
kubectl get pods -l app=db             # comes back with the SAME name...
kubectl exec db-1 -- cat /data/identity.txt   # ...and the SAME disk (two lines now)
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- nslookup db-0.db
```

## 5. Jobs and CronJobs
```bash
kubectl apply -f jobs.yaml
kubectl get jobs -w                    # crunch reaches 3/3 completions (Ctrl+C)
kubectl logs job/crunch
sleep 120; kubectl get jobs            # tick-xxxxx jobs appear every minute
```

## Clean up
```bash
kubectl delete -f .
kubectl delete secret db-cred
kubectl delete pvc --all               # StatefulSet PVCs are kept on purpose; delete them yourself
```

## Check yourself
- ConfigMap vs Secret: what is the real difference, security-wise?
- Why don't environment variables update when a ConfigMap changes?
- PV vs PVC vs StorageClass: who creates each one?
- Deployment vs StatefulSet: when do you need a StatefulSet?
- What happens to a StatefulSet's PVCs when you scale it down or delete it?
