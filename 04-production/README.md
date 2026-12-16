# Lab 4: Production readiness

What separates a demo from production: **resources, health checks, autoscaling, placement and access control.**

```bash
cd ~/k8s-learning/04-production
```

## 1. Requests, limits and probes
```bash
kubectl apply -f web-prod.yaml
kubectl describe pod -l app=web-prod | grep -A3 -E "Limits|Requests|Liveness|Readiness"
kubectl describe node | grep -A8 "Allocated resources"    # requests add up per node
kubectl get pod -l app=web-prod -o jsonpath='{.items[0].status.qosClass}'; echo   # Burstable
```
**Break the readiness probe:** make nginx return 404 for `/`.
```bash
POD=$(kubectl get pod -l app=web-prod -o name | head -1)
kubectl exec $POD -- rm /usr/share/nginx/html/index.html
kubectl get pods -l app=web-prod -w       # that pod goes 0/1 READY (Ctrl+C)
kubectl get endpointslices -l kubernetes.io/service-name=web-prod   # it's pulled out of the Service
```
In this test, liveness fails too (same path), so after about 30 seconds the container restarts and comes back healthy (RESTARTS = 1).
In real apps, use different endpoints: `/ready` checks dependencies and `/healthz` checks only "am I alive".

**Run out of memory (OOMKilled):**
```bash
kubectl run hog --image=busybox:1.36 --restart=Never --overrides='{"spec":{"containers":[{"name":"hog","image":"busybox:1.36","command":["sh","-c","x=a; while true; do x=$x$x; done"],"resources":{"limits":{"memory":"50Mi"}}}]}}'
sleep 10; kubectl get pod hog            # OOMKilled
kubectl delete pod hog
```

## 2. Horizontal Pod Autoscaler
k3s includes **metrics-server**, which HPA needs. On EKS you install it yourself.
```bash
kubectl top nodes
kubectl apply -f hpa.yaml
kubectl get hpa                          # TARGETS shows cpu: 0%/50% after about a minute
```
Generate load in a second SSH window:
```bash
kubectl run load --rm -it --image=busybox:1.36 --restart=Never -- sh -c "while true; do wget -q -O- http://php-apache; done"
```
In the first window:
```bash
kubectl get hpa php-apache -w            # replicas climb toward 5 (Ctrl+C)
```
Stop the load (Ctrl+C in the second window). Scale-down waits 5 minutes on purpose, so it doesn't flap.
Node autoscaling (adding EC2 instances) is done by **Cluster Autoscaler** or **Karpenter** on EKS.

## 3. Scheduling: where pods land
```bash
NODE=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl taint node $NODE dedicated=gpu:NoSchedule
kubectl apply -f scheduling.yaml
kubectl get pods needs-ssd tolerant intolerant
#   needs-ssd  -> Pending (no node has disktype=ssd, and it isn't tolerating the taint either)
#   tolerant   -> Running
#   intolerant -> Pending
kubectl describe pod intolerant | tail -5          # "untolerated taint"
kubectl taint node $NODE dedicated=gpu:NoSchedule-  # the trailing "-" removes the taint
kubectl label node $NODE disktype=ssd
kubectl get pods needs-ssd tolerant intolerant      # all Running now
kubectl label node $NODE disktype-
```
With only one node, this lab can't show spreading across nodes. Know the ideas for interviews:
**nodeAffinity** (a more flexible nodeSelector), **podAntiAffinity** and **topologySpreadConstraints**
(spread replicas across nodes and availability zones), and **PodDisruptionBudgets** (keep N pods up during node maintenance).

## 4. RBAC
```bash
kubectl apply -f rbac.yaml
kubectl auth can-i list pods --as=system:serviceaccount:lab:viewer       # yes
kubectl auth can-i delete pods --as=system:serviceaccount:lab:viewer     # no
kubectl auth can-i list secrets --as=system:serviceaccount:lab:viewer    # no
kubectl auth can-i list pods -n kube-system --as=system:serviceaccount:lab:viewer   # no, the Role only covers "lab"
```
On EKS, IAM users and roles are mapped to Kubernetes RBAC through **EKS access entries**.
Pods get AWS permissions (for example to read S3) through **EKS Pod Identity** or **IRSA**, never through access keys stored in the pod.

## Clean up
```bash
kubectl delete -f .
```

## Check yourself
- Requests vs limits: which one does the scheduler use? What happens when a pod goes over each one?
- Liveness vs readiness vs startup probe: what does each do when it fails?
- What does the HPA need in order to work? (metrics-server, and requests set on the pods)
- Taints and tolerations vs node affinity: which is "keep pods away" and which is "pull pods toward"?
- Role vs ClusterRole. RoleBinding vs ClusterRoleBinding.
