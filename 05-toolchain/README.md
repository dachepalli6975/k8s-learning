# Lab 5: The DevOps toolchain

How teams actually ship to Kubernetes: **Helm** packages the app, **Argo CD** deploys it from git,
and **Prometheus and Grafana** show how it's doing.

```bash
cd ~/k8s-learning/05-toolchain
```

## 1. Helm: package an app
```bash
helm create mychart             # generates a full chart
find mychart -type f            # Chart.yaml, values.yaml, templates/*.yaml
cat mychart/values.yaml | head -30
helm template demo ./mychart | head -40     # see the YAML that the templates produce
helm install demo ./mychart -n lab
helm list -n lab
kubectl get all -n lab -l app.kubernetes.io/instance=demo
```
Upgrade with different values, then roll back:
```bash
helm upgrade demo ./mychart -n lab --set replicaCount=3
helm history demo -n lab
helm rollback demo 1 -n lab
kubectl get pods -n lab -l app.kubernetes.io/instance=demo
helm uninstall demo -n lab
```
Interview point: one chart with a `values-dev.yaml`, `values-staging.yaml` and `values-prod.yaml` = one app, many environments.
The other common tool for this is **Kustomize** (`kubectl apply -k`), which uses overlays instead of templates.

## 2. Viewing web UIs on the server from your PC (SSH tunnel)
The UIs below run inside the cluster. To see them, open an SSH session from your PC that also forwards ports:
```powershell
ssh -i $env:USERPROFILE\.ssh\k8s-lab.pem -L 8443:localhost:8443 -L 3000:localhost:3000 ec2-user@<PUBLIC-IP>
```
Any `kubectl port-forward` you run in **that** session on port 8443 or 3000 then shows up at `https://localhost:8443` or `http://localhost:3000` in your PC's browser.

## 3. GitOps with Argo CD
Install it (in the tunnel session):
```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl get pods -n argocd -w            # wait until all are Running (Ctrl+C)
```
Get the admin password, then open the UI:
```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
kubectl port-forward svc/argocd-server -n argocd 8443:443
```
Open **https://localhost:8443** on your PC (accept the certificate warning), and log in as `admin` with that password.

In a second SSH window, create an app from git:
```bash
kubectl apply -f ~/k8s-learning/05-toolchain/argocd-app.yaml
kubectl get applications -n argocd       # Synced, Healthy
kubectl get all -n guestbook
```
**Watch self-healing:** make a change by hand and see Argo CD put it back.
```bash
kubectl scale deploy guestbook-ui -n guestbook --replicas=5
kubectl get deploy guestbook-ui -n guestbook -w    # back to the replica count in git within seconds
```
**Next step on your own:** push the `02-networking` folder to your own GitHub repo, point a new Application at it,
then change `replicas` in git and watch Argo CD roll it out. That is the full GitOps loop:
*git commit → Argo CD notices → cluster updated*. In a CI/CD pipeline, CI (GitHub Actions, Jenkins)
builds and pushes the image and updates the image tag in git, and Argo CD does the deploy.

Remove Argo CD when you're done, to free memory:
```bash
kubectl delete -f ~/k8s-learning/05-toolchain/argocd-app.yaml
kubectl delete namespace argocd guestbook
```

## 4. Monitoring with Prometheus and Grafana
Skip this section on a t3.small. It needs roughly 2–3 GB of memory.
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm install mon prometheus-community/kube-prometheus-stack -n monitoring --create-namespace
kubectl get pods -n monitoring -w        # wait for Running (Ctrl+C)
kubectl -n monitoring get secret mon-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo
kubectl port-forward svc/mon-grafana -n monitoring 3000:80
```
Open **http://localhost:3000** on your PC and log in as `admin` with that password.
Go to **Dashboards → Kubernetes / Compute Resources / Namespace (Pods)**. Then re-run the HPA load test from lab 4 and watch the CPU graphs climb.

Learn these terms: **metrics** (Prometheus scrapes `/metrics` endpoints; you query them with PromQL),
**alerts** (Alertmanager), **ServiceMonitor** (tells Prometheus what to scrape), and **logs** (Loki or EFK).
The fourth pillar to know is traces (OpenTelemetry).

Remove it when you're done:
```bash
helm uninstall mon -n monitoring
kubectl delete namespace monitoring
```

## Check yourself
- What problem does Helm solve? What's in a chart? How do you roll back a release?
- Helm vs Kustomize.
- What is GitOps? Push-based CI/CD (pipeline runs `kubectl apply`) vs pull-based (Argo CD) — why is pull safer?
- What does Argo CD do when someone changes the cluster by hand?
- How would you get an alert when pods keep restarting?
