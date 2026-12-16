# Lab 1: Core objects

Everything in Kubernetes is an **object** you describe in YAML. Each object has `apiVersion`, `kind`, `metadata` and `spec`.
You declare the **desired state**, and controllers keep working until the **actual state** matches it.

```bash
cd ~/k8s-learning/01-core
kubectl config set-context --current --namespace=lab
```

## 1. Pods
```bash
kubectl apply -f pod.yaml
kubectl get pods -o wide             # which node, which IP
kubectl describe pod hello-pod       # read the Events section at the bottom
kubectl logs hello-pod
kubectl exec -it hello-pod -- bash   # you're inside the container. Try: curl localhost; exit
kubectl get pod hello-pod -o yaml    # the full object, including the status Kubernetes filled in
```
Now delete it:
```bash
kubectl delete pod hello-pod
kubectl get pods                     # gone for good. Nothing recreates a bare pod.
```
That's why you almost never create bare pods.

## 2. Deployments
```bash
kubectl apply -f deployment.yaml
kubectl get deploy,rs,pods           # Deployment -> ReplicaSet -> 3 Pods
kubectl get pods --show-labels
```
**Self-healing:** delete a pod and watch it come back.
```bash
kubectl delete pod <one-of-the-web-pod-names>
kubectl get pods -w                  # Ctrl+C to stop watching
```
**Scaling:**
```bash
kubectl scale deployment web --replicas=5
kubectl get pods
```
Now change `replicas: 3` → `replicas: 2` in deployment.yaml (use `nano deployment.yaml`) and `kubectl apply -f deployment.yaml`.
The YAML file is the source of truth. That idea is the basis of GitOps (lab 5).

## 3. Rolling updates and rollbacks
```bash
kubectl set image deployment/web nginx=nginx:1.28
kubectl rollout status deployment/web
kubectl get rs                       # a new ReplicaSet scaled up while the old one scaled down
kubectl rollout history deployment/web
kubectl rollout undo deployment/web  # back to 1.27
kubectl describe deployment web | grep Image
```

## 4. Break it
Roll out an image that doesn't exist:
```bash
kubectl set image deployment/web nginx=nginx:does-not-exist
kubectl get pods                     # ImagePullBackOff, but the old pods keep serving
kubectl describe pod <the-broken-pod>   # Events: "Failed to pull image"
kubectl rollout undo deployment/web
```
Notice that the rollout stalled instead of taking down every pod. That's what `maxUnavailable` is for.

## 5. Your own image
```bash
kubectl apply -f hello-deployment.yaml
kubectl get pods -l app=hello
kubectl port-forward deploy/hello 8000:80 &
curl localhost:8000
kill %1
```

## 6. Namespaces and handy tools
```bash
kubectl get ns
kubectl get pods -n kube-system
kubectl explain deployment.spec.strategy      # built-in docs for any field
kubectl create deployment test --image=nginx --dry-run=client -o yaml   # generate YAML instead of typing it
```

## Clean up
```bash
kubectl delete -f deployment.yaml -f hello-deployment.yaml
```

## Check yourself
- Why use a Deployment instead of a Pod?
- How does a Deployment know which pods belong to it? (labels and selectors)
- Walk through what happens during a rolling update. What do maxSurge and maxUnavailable control?
- Imperative (`kubectl create/scale/set`) vs declarative (`kubectl apply -f`): which one do teams use, and why?
