# Kubernetes: Start to End (on AWS)

A hands-on path from zero to job-ready Kubernetes.
- **Labs 0–6** run on one EC2 server with **k3s**. k3s is a lightweight but fully conformant Kubernetes, and it runs the same YAML as EKS.
- **Lab 7** builds a real **EKS** cluster for one session, then deletes it.

## What this repo covers
| Area | Hands-on work |
|---|---|
| **Infrastructure as code** | Terraform: EC2, security group locked to one IP, key pair, cloud-init bootstrap of k3s, Docker and Helm ([main.tf](00-setup/terraform/main.tf)) |
| **Kubernetes core** | Pods, Deployments, rolling updates and rollbacks, Services, Ingress, NetworkPolicy, ConfigMaps, Secrets, PVCs, StatefulSets, Jobs |
| **Production readiness** | Requests and limits, liveness and readiness probes, HPA autoscaling, taints and tolerations, RBAC |
| **Delivery and observability** | Helm charts, GitOps with Argo CD, Prometheus and Grafana |
| **Troubleshooting** | Six broken workloads to diagnose: ImagePullBackOff, CrashLoopBackOff, Pending, empty endpoints, failing probes, missing config |
| **AWS** | EKS with eksctl, AWS load balancers, cost controls and full teardown |

## Cost plan
| What | Approx. cost | Notes |
|---|---|---|
| EC2 `m7i-flex.large` (2 vCPU, 8 GB) | ~$0.10/hour **only while running** | Free-plan credits cover it. **Stop it after every session.** |
| 20 GB disk (EBS gp3) | ~$1.60/month | The free plan covers up to 30 GB |
| EKS lab (lab 7) | ~$0.25–0.30/hour | One 3–4 hour session ≈ $1. Delete the same day. |

At 2 hours a day for 2 months, this comes to roughly $15–20 of credits. First thing to do: set up the **budget alert** in lab 0.

## How to use this folder
1. Do the labs in order. Each folder has a `README.md` with commands and the YAML files it uses.
2. Commands in `powershell` blocks run on **your PC**. Commands in `bash` blocks run **on the EC2 server** (over SSH).
3. Type the commands yourself rather than pasting. That is how they stick.
4. At the end of each lab, answer its "Check yourself" questions out loud, the way you would in an interview.

## Labs
| # | Folder | You'll learn | Time |
|---|---|---|---|
| 0 | [00-setup](00-setup/README.md) | AWS account, budget alert, EC2 server, SSH, k3s, Docker image basics | 2 h |
| 1 | [01-core](01-core/README.md) | Pods, Deployments, scaling, rolling updates, rollbacks, namespaces | 3–4 h |
| 2 | [02-networking](02-networking/README.md) | Services, cluster DNS, NodePort, Ingress, NetworkPolicy | 3–4 h |
| 3 | [03-config-storage](03-config-storage/README.md) | ConfigMaps, Secrets, volumes, StatefulSets, Jobs and CronJobs | 3–4 h |
| 4 | [04-production](04-production/README.md) | Requests and limits, probes, autoscaling, scheduling, RBAC | 4–5 h |
| 5 | [05-toolchain](05-toolchain/README.md) | Helm, GitOps with Argo CD, Prometheus and Grafana | 4–6 h |
| 6 | [06-troubleshooting](06-troubleshooting/README.md) | Diagnose 6 broken apps (the stuff interviews ask about) | 2–3 h |
| 7 | [07-eks](07-eks/README.md) | Real EKS: managed control plane, worker nodes, AWS load balancer, full teardown | 3–4 h |

Keep [cheatsheet.md](cheatsheet.md) open while you work. To use VS Code and the Claude extension, see [VSCODE.md](VSCODE.md).

## Progress
- [ ] 00 Setup
- [ ] 01 Core objects
- [ ] 02 Networking
- [ ] 03 Config and storage
- [ ] 04 Production readiness
- [ ] 05 Toolchain
- [ ] 06 Troubleshooting
- [ ] 07 EKS

## Every session
```powershell
# 1. AWS console -> EC2 -> Instances -> k8s-lab -> Instance state -> Start
# 2. Copy its new Public IPv4 address (it changes every time you start it)
ssh -i $env:USERPROFILE\.ssh\k8s-lab.pem ec2-user@<PUBLIC-IP>
# 3. When done: Instance state -> Stop   (do not skip this)
```

## After the labs
- **CKA certification:** practice on killercoda.com and with the killer.sh simulator that comes with the exam.
- **Kubernetes the Hard Way** (Kelsey Hightower, on GitHub) to understand how the control plane is wired.
- Official docs: kubernetes.io/docs, under Concepts and Tutorials.
