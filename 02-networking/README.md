# Lab 2: Networking

Pods come and go, and their IPs change. **Services** give them a stable name and address.
The rules: every pod gets its own IP, any pod can reach any other pod (unless a NetworkPolicy says no),
and Services load-balance across the pods that match their label selector.

```bash
cd ~/k8s-learning/02-networking
kubectl apply -f app.yaml
kubectl get pods -o wide        # note the pod IPs
kubectl get svc web             # note the CLUSTER-IP
```

## 1. ClusterIP and DNS
Start a throwaway pod and call the Service by name:
```bash
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- sh
# inside the pod:
wget -qO- http://web | head -4
nslookup web                                  # short name works inside the same namespace
nslookup web.lab.svc.cluster.local            # the full name: <service>.<namespace>.svc.cluster.local
exit
```
See which pods the Service is sending traffic to:
```bash
kubectl get endpointslices -l kubernetes.io/service-name=web
kubectl scale deploy web --replicas=4
kubectl get endpointslices -l kubernetes.io/service-name=web   # more endpoints now
```

## 2. NodePort: reach it from your PC
```bash
kubectl apply -f nodeport.yaml
kubectl get svc web-nodeport
```
On your PC (port 30080 is open to your IP in the security group):
```powershell
curl.exe http://<PUBLIC-IP>:30080
```

## 3. Ingress: HTTP routing on port 80
k3s comes with the **Traefik** ingress controller already installed:
```bash
kubectl get pods -n kube-system | grep traefik
kubectl apply -f ingress.yaml
kubectl get ingress
```
On your PC:
```powershell
curl.exe http://<PUBLIC-IP>/
```
Real setups route by hostname (`api.example.com` → api Service, `www.example.com` → web Service)
and terminate TLS at the ingress. For interviews, know the main controllers: NGINX, Traefik and the AWS Load Balancer Controller.
Also know that the **Gateway API** (Gateway and HTTPRoute objects) is the newer standard that replaces Ingress.
The community ingress-nginx project has been retired, so new setups usually pick the Gateway API.

## 4. LoadBalancer type (theory here, practice in lab 7)
`type: LoadBalancer` asks the cloud for a real load balancer. On EKS it creates an AWS load balancer.
k3s fakes it with a built-in helper called ServiceLB. You'll create a real one in lab 7.

## 5. NetworkPolicy: a firewall for pods
```bash
kubectl apply -f netpol-deny-all.yaml
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- -T 3 http://web
# times out: blocked
```
Your `curl` to the Ingress from your PC also breaks now, because Traefik is just another pod and the policy blocks it too.
Now allow only "trusted" pods:
```bash
kubectl apply -f netpol-allow-web.yaml
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never --labels=access=true -- wget -qO- -T 3 http://web | head -4
# works
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- wget -qO- -T 3 http://web
# still blocked
```

## Clean up
```bash
kubectl delete -f .
```

## Check yourself
- ClusterIP vs NodePort vs LoadBalancer vs Ingress: when do you use each?
- How does a Service find its pods? What happens when a pod dies?
- What is the full DNS name of a Service in another namespace?
- Why might an Ingress return 404 or 503? (no matching rule; the Service has no ready endpoints)
- What does a default-deny NetworkPolicy do, and what does the cluster need for policies to work? (a CNI plugin that enforces them)
