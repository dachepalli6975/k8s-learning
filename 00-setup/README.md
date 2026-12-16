# Lab 0: AWS setup, k3s and container basics

## 1. Create a new AWS account (you do this part)
Go to aws.amazon.com → **Create an AWS account**. Use a new email address, because each email can have only one account.
- Pick the **Free plan** when asked. It comes with $100 in credits, and you can earn up to $100 more by
  finishing starter tasks such as launching an EC2 instance and setting up a budget. The free plan lasts
  6 months or until the credits run out. Check *Billing → Free Tier / Credits* in the console for the exact terms.
- Turn on **MFA** for the root user right away: click your account name (top right) → Security credentials → Assign MFA.
- Pick a region and stick with it. These labs use **US East (Ohio) us-east-2**.
  (Some new free-plan accounts have a Service Control Policy that blocks us-east-1, so the labs use us-east-2.
  If `terraform plan` says "explicit deny in a service control policy", that's the cause.)

## 2. Set a budget alert (do this before anything else)
Console → **Billing and Cost Management → Budgets → Create budget → Use a template**:
- Choose **Monthly cost budget**, amount **$10**, and enter your email.
- AWS emails you when spending is on track to pass $10. Nothing gets surprise-billed silently.

## 3. Launch the EC2 server
**Recommended: use Terraform.** Follow [terraform/README.md](terraform/README.md). It replaces sections 3–5 below,
then sends you back to section 6.

Manual way, through the console: **EC2 → Launch instance**:
| Setting | Value |
|---|---|
| Name | `k8s-lab` |
| AMI | **Amazon Linux 2023** (64-bit x86) |
| Instance type | **m7i-flex.large** (2 vCPU, 8 GB). It should say "Free tier eligible". If it doesn't, use **t3.small**, and skip Prometheus in lab 5. |
| Key pair | **Create new key pair** → name `k8s-lab`, RSA, `.pem` → it downloads |
| Network settings → Edit | Keep "Create security group". Rules: **SSH 22** from *My IP*, **HTTP 80** from *My IP*, **Custom TCP 30000-32767** from *My IP* |
| Storage | **20 GiB gp3** |

Click **Launch instance**. Then open the instance and copy its **Public IPv4 address**.

## 4. Connect from your PC
Move the key into place and lock down its permissions. SSH refuses keys that other users can read.
```powershell
New-Item -ItemType Directory -Force $env:USERPROFILE\.ssh
Move-Item $env:USERPROFILE\Downloads\k8s-lab.pem $env:USERPROFILE\.ssh\
icacls $env:USERPROFILE\.ssh\k8s-lab.pem /inheritance:r
icacls $env:USERPROFILE\.ssh\k8s-lab.pem /grant:r "$($env:USERNAME):(R)"
```
Connect (type `yes` the first time):
```powershell
ssh -i $env:USERPROFILE\.ssh\k8s-lab.pem ec2-user@<PUBLIC-IP>
```

## 5. Install Docker, k3s and Helm (on the server)
```bash
sudo dnf install -y docker git
sudo systemctl enable --now docker
sudo usermod -aG docker ec2-user

# k3s = Kubernetes. The official installer, with kubeconfig readable by your user
curl -sfL https://get.k3s.io | sh -s - --write-kubeconfig-mode 644
mkdir -p ~/.kube && cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
echo 'export KUBECONFIG=~/.kube/config' >> ~/.bashrc
echo 'alias k=kubectl' >> ~/.bashrc
echo 'source <(kubectl completion bash); complete -o default -F __start_kubectl k' >> ~/.bashrc

# Helm = package manager for Kubernetes
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

exit    # log out so the docker group and .bashrc take effect
```

## 6. Get these labs onto the server
SSH back in and clone the repo:
```bash
git clone https://github.com/dachepalli6975/k8s-learning.git ~/k8s-learning
cd ~/k8s-learning
docker version
kubectl get nodes -o wide      # 1 node, STATUS Ready
helm version
```
When you change lab files on your PC later, commit and push them, then run `git pull` in `~/k8s-learning` on the server.

## 7. Container basics (Docker refresher)
Kubernetes runs containers. A container is started from an **image**, and an image is built from a **Dockerfile**.
```bash
cd ~/k8s-learning/00-setup/app
cat Dockerfile
docker build -t hello-k8s:v1 .
docker run -d --name hello -p 8000:80 hello-k8s:v1
curl http://localhost:8000      # the HTML page
docker ps
docker logs hello
docker rm -f hello
```
k3s uses its own container runtime (containerd), not Docker. Import the image into it:
```bash
docker save hello-k8s:v1 | sudo k3s ctr images import -
sudo k3s crictl images | grep hello
```
Real clusters skip this step and pull images from a **registry** (Docker Hub, Amazon ECR, GHCR).

## 8. Look around the cluster
```bash
kubectl get pods -A          # everything in every namespace
kubectl get nodes
kubectl api-resources | head -30
```
Note: k3s packs the control plane (API server, scheduler, controller manager, and SQLite in place of etcd)
into **one process**, so you won't see them as pods. In kubeadm clusters they run as pods in `kube-system`.
In EKS, AWS runs them for you, and you never see them at all.

Create the namespace all the labs use:
```bash
kubectl create namespace lab
kubectl config set-context --current --namespace=lab
```

## 9. Stop the server when you're done
Console → EC2 → `k8s-lab` → **Instance state → Stop**. The disk and the cluster are kept.
Next time: **Start**, then copy the new public IP.

## Check yourself
- What is the difference between an image and a container?
- Name the control-plane components and what each does.
  (API server = front door; etcd = the database of cluster state; scheduler = picks a node for each pod;
  controller manager = loops that make actual state match desired state.)
- What runs on every worker node? (kubelet, kube-proxy, container runtime)
- In EKS, which of these do you manage, and which does AWS manage?
