# kubectl cheatsheet

`k` is an alias for `kubectl` on the lab server (set up in lab 0).

## Look
```bash
kubectl get pods -o wide                 # + node and IP
kubectl get all                          # common objects in the namespace
kubectl get pods -A                      # all namespaces
kubectl get pods -l app=web              # filter by label
kubectl get pods -w                      # watch live
kubectl get pod <p> -o yaml              # full object
kubectl describe pod <p>                 # details + Events (start here when debugging)
kubectl get events --sort-by=.lastTimestamp
kubectl top pods / kubectl top nodes     # CPU and memory (needs metrics-server)
kubectl explain deployment.spec          # built-in field docs
kubectl api-resources                    # every object type and its short name
```

## Change
```bash
kubectl apply -f file.yaml               # create or update (declarative, the normal way)
kubectl apply -f folder/                 # every file in a folder
kubectl delete -f file.yaml
kubectl edit deploy <d>                  # edit the live object
kubectl scale deploy <d> --replicas=5
kubectl set image deploy/<d> <container>=<image:tag>
kubectl rollout status|history|undo|restart deploy/<d>
kubectl label node <n> key=value         # add a label  (key- removes it)
kubectl taint node <n> key=value:NoSchedule   # add a taint (append - to remove)
```

## Debug
```bash
kubectl logs <p>                         # -f follow, --previous for the crashed container, -c <container>
kubectl logs deploy/<d>
kubectl exec -it <p> -- sh               # shell inside the container
kubectl port-forward svc/<s> 8000:80     # reach a Service from the server
kubectl run tmp --rm -it --image=busybox:1.36 --restart=Never -- sh   # throwaway debug pod
kubectl get endpointslices -l kubernetes.io/service-name=<s>          # is the Service finding pods?
kubectl auth can-i <verb> <resource> --as=<user>
```

## Generate YAML instead of typing it
```bash
kubectl create deployment web --image=nginx --replicas=3 --dry-run=client -o yaml > web.yaml
kubectl expose deployment web --port=80 --dry-run=client -o yaml > svc.yaml
kubectl create configmap cfg --from-literal=A=1 --dry-run=client -o yaml
kubectl create job j --image=busybox --dry-run=client -o yaml -- echo hi
```

## Context and namespace
```bash
kubectl config get-contexts
kubectl config use-context <ctx>
kubectl config set-context --current --namespace=lab
```

## Short names
`po` pods · `deploy` deployments · `rs` replicasets · `svc` services · `ing` ingress · `cm` configmaps ·
`ns` namespaces · `no` nodes · `pv` / `pvc` volumes · `sts` statefulsets · `ds` daemonsets · `sa` serviceaccounts · `hpa`

## Helm
```bash
helm repo add <name> <url>; helm repo update
helm install <release> <chart> -n <ns> -f values.yaml
helm upgrade <release> <chart> --set key=value
helm list -A; helm history <release>; helm rollback <release> <rev>
helm template <release> <chart>          # render without installing
helm uninstall <release>
```
