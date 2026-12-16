# Lab 7: Real EKS (one session, then delete it)

Everything you learned runs on EKS unchanged. What's new is the AWS layer: a managed control plane,
worker nodes that are real EC2 instances, a VPC across availability zones, and load balancers.

**Cost: about $0.25–0.30 per hour** (EKS control plane $0.10/h, 2 × t3.medium nodes, plus a NAT gateway).
Plan one 3–4 hour session and **delete everything at the end**. Section 6 covers the teardown.

> If the console says EKS isn't available on the free plan, you'll need to upgrade the account to a paid plan.
> Remaining credits carry over, but after that, usage beyond the credits is billed. Make that decision then.
> Keep your $10 budget alert in place either way.

## 1. Open AWS CloudShell
Console → the **CloudShell** icon (`>_`, top bar) in **us-east-2**. It's a free Linux terminal that's already
signed in as you, so there are no access keys to create or store on your PC.
```bash
aws sts get-caller-identity
kubectl version --client
```

## 2. Install eksctl (the official installer)
```bash
PLATFORM=$(uname -s)_amd64
curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_$PLATFORM.tar.gz"
tar -xzf eksctl_$PLATFORM.tar.gz -C /tmp && rm eksctl_$PLATFORM.tar.gz
sudo mv /tmp/eksctl /usr/local/bin
eksctl version
```
CloudShell's home folder survives between sessions, but `/usr/local/bin` doesn't. Re-run this section if `eksctl` goes missing.

## 3. Create the cluster (15–20 minutes)
```bash
eksctl create cluster --name lab --region us-east-2 --nodes 2 --node-type t3.medium
```
While you wait, open **CloudFormation** in the console. eksctl builds everything as two stacks
(the VPC and control plane, then the node group). This is infrastructure as code. The Terraform `aws_eks_cluster` module is the other common way to do it.

When it finishes:
```bash
kubectl get nodes -o wide        # 2 nodes, in different availability zones
kubectl get pods -A              # no control-plane pods: AWS runs them
```
Find the nodes in **EC2 → Instances**. They're ordinary EC2 instances in an Auto Scaling group.

## 4. Deploy with a real AWS load balancer
```bash
kubectl create deployment web --image=nginx:1.27 --replicas=3
kubectl expose deployment web --port=80 --type=LoadBalancer
kubectl get svc web -w           # EXTERNAL-IP becomes an AWS hostname (1–3 minutes, then Ctrl+C)
```
Open `http://<that-hostname>` in your browser (DNS can take another minute or two).
Look in **EC2 → Load Balancers**: Kubernetes created that load balancer for you.

Try the earlier labs here too: scale up, do a rolling update, delete a pod, `kubectl describe node`.
To run the lab YAML files, upload them with CloudShell's **Actions → Upload file**.
Two of them behave differently on EKS: the default StorageClass is `gp2` (lab 3, a real EBS volume shows up in EC2 → Volumes),
and metrics-server isn't installed by default (lab 4).

## 5. Things to know for interviews (read, don't build)
- **Managed node groups vs Fargate vs Karpenter:** three ways to supply compute
- **AWS Load Balancer Controller:** creates ALBs from Ingress objects and NLBs from Services
- **EKS access entries:** which IAM users and roles can use the cluster
- **Pod Identity / IRSA:** AWS permissions for pods, with no stored keys
- **EBS CSI driver / EFS CSI driver:** persistent storage
- **VPC CNI:** pods get real VPC IP addresses
- **Upgrades:** control plane first, then node groups, one minor version at a time

## 6. TEARDOWN (do not skip)
Delete the LoadBalancer Service **first**. Otherwise the AWS load balancer can be left behind and keep billing.
```bash
kubectl delete svc web
sleep 60
eksctl delete cluster --name lab --region us-east-2 --wait
```
Then check the console. Every one of these should be empty (in us-east-2):
- [ ] **EKS → Clusters**
- [ ] **EC2 → Instances** (only your stopped `k8s-lab` server should remain)
- [ ] **EC2 → Load Balancers**
- [ ] **EC2 → Volumes** (except `k8s-lab`'s disk)
- [ ] **VPC → NAT gateways** (deleted, not just "pending")
- [ ] **VPC → Elastic IPs**
- [ ] **CloudFormation → Stacks** (no `eksctl-lab-*`)

## Check yourself
- In EKS, what does AWS manage, and what do you manage?
- What happens in AWS when you create a `type: LoadBalancer` Service? And an Ingress with the AWS Load Balancer Controller?
- How do pods get permission to read from S3, safely?
- How would you upgrade an EKS cluster with no downtime?
