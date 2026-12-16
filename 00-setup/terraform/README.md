# Create the lab server with Terraform

[main.tf](main.tf) creates the SSH key pair, the security group (open only to your IP), and the EC2 instance.
On first boot, the server installs Docker, k3s and Helm by itself.

You'll run Terraform in **AWS CloudShell**, the browser terminal in the console. It's already signed in as you,
so **no AWS access keys are ever created or stored on your PC**.

## 1. On your PC: create an SSH key and find your IP
```powershell
ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\k8s-lab -C k8s-lab
```
Press Enter twice to skip the passphrase, or set one if you like. This creates two files:
- `k8s-lab`: the **private** key. It never leaves your PC. Don't upload it or share it.
- `k8s-lab.pub`: the **public** key. It's safe to upload. AWS puts it on the server.

Your PC's public IP:
```powershell
curl.exe https://checkip.amazonaws.com
```
Write it down. You'll enter it as `<that-ip>/32`.

## 2. Open CloudShell and install Terraform
Console → the **CloudShell** icon `>_` in the top bar. The tab should say **us-east-2**, the lab region.
Terraform goes into `~/bin`, inside your home folder, because CloudShell keeps your **home folder** between sessions
but wipes programs installed anywhere else. You only do this once.
```bash
mkdir -p ~/bin && cd /tmp
VER=$(curl -s https://checkpoint-api.hashicorp.com/v1/check/terraform | jq -r .current_version)
curl -sLO https://releases.hashicorp.com/terraform/${VER}/terraform_${VER}_linux_amd64.zip
unzip -o terraform_${VER}_linux_amd64.zip -d ~/bin && rm terraform_${VER}_linux_amd64.zip
grep -q 'HOME/bin' ~/.bashrc || echo 'export PATH=$HOME/bin:$PATH' >> ~/.bashrc
grep -q 'AWS_REGION' ~/.bashrc || echo 'export AWS_REGION=us-east-2' >> ~/.bashrc
source ~/.bashrc
terraform version
```

## 3. Get the code and your public key into CloudShell
Clone this repo (it's public, so no login is needed):
```bash
git clone https://github.com/dachepalli6975/k8s-learning.git ~/k8s-learning
cd ~/k8s-learning/00-setup/terraform
```
Print your **public** key on your PC, and copy the single line it shows:
```powershell
Get-Content $env:USERPROFILE\.ssh\k8s-lab.pub
```
Back in CloudShell, paste it between the quotes, and add your IP:
```bash
echo 'ssh-ed25519 AAAA...paste-the-whole-line... k8s-lab' > k8s-lab.pub
echo 'my_ip = "<that-ip>/32"' > terraform.tfvars      # put your real IP in
cat k8s-lab.pub terraform.tfvars
```

## 4. init → plan → apply
```bash
terraform init          # downloads the AWS provider
terraform fmt           # tidies formatting
terraform validate      # catches typos
terraform plan          # READ this: it should say "7 to add, 0 to change, 0 to destroy"
terraform apply         # type: yes
```
At the end, Terraform prints `public_ip` and `ssh_command`.

> If `apply` complains about the instance type, use the smaller one:
> `terraform apply -var instance_type=t3.small` (and skip Prometheus in lab 5).
> If it says no default VPC was found, send me the error.

## 5. Connect from your PC
Wait about 3 minutes for the server to finish installing. Then, in PowerShell:
```powershell
ssh -i $env:USERPROFILE\.ssh\k8s-lab ec2-user@<public_ip>
```
Type `yes` the first time. On the server:
```bash
ls ~/SETUP_DONE                      # exists = setup finished
tail -20 /var/log/cloud-init-output.log   # if it's not done yet, watch progress here
kubectl get nodes                    # 1 node, Ready
docker version; helm version
```
If `docker` says "permission denied", log out and back in. The docker group applies on your next login.

Now continue with **section 6 of [../README.md](../README.md)** (copy the labs to the server).
Sections 3–5 there are the manual console way of doing what Terraform just did.

## Every session (in CloudShell)
```bash
cd ~/k8s-learning/00-setup/terraform
ID=$(terraform output -raw instance_id)

aws ec2 start-instances --instance-ids $ID
aws ec2 wait instance-running --instance-ids $ID
aws ec2 describe-instances --instance-ids $ID --query 'Reservations[0].Instances[0].PublicIpAddress' --output text   # new IP

aws ec2 stop-instances --instance-ids $ID      # when you're done. Don't skip this!
```
You can also start and stop it from **EC2 → Instances** in the console. Either way works.

**If your home IP changes** (SSH suddenly times out), update `terraform.tfvars` and run `terraform apply`.
Terraform changes only the firewall rules. That's infrastructure as code doing its job.

## At the end of the course
```bash
cd ~/k8s-learning/00-setup/terraform
terraform destroy       # type: yes. Deletes the server, its disk, the key pair and the security group
```

## Terraform concepts to know for interviews
- **Provider** (AWS), **resource** (something Terraform creates), **data source** (something it only looks up, like the AMI and the VPC here)
- **Variables, outputs, tfvars**
- **State** (`terraform.tfstate`): Terraform's record of what it created. Here it lives in CloudShell, and .gitignore keeps it out of GitHub.
  Teams keep it in an **S3 bucket with state locking** so several people can work safely.
- `plan` before `apply`, every time. **Drift** = someone changed things by hand. `plan` shows it.
- **Modules** = reusable bundles of resources (for example, the community `terraform-aws-modules/eks` module)
