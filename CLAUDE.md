# Kubernetes learning labs — briefing for Claude

The learner is working through Kubernetes start to end to prepare for DevOps interviews. **The goal is learning, not just getting things working.**
Explain the why behind each step, let them type the commands themselves, and quiz them with each lab's "Check yourself" questions when asked.

Personal progress and account status live in `CLAUDE.local.md` (not committed). Read it, and update it as things change.

## Layout
| Path | What |
|---|---|
| `README.md` | Roadmap, cost table, progress checklist |
| `00-setup/` | AWS account, budget, EC2 server, SSH, k3s, Docker basics |
| `00-setup/terraform/` | `main.tf` (EC2 + security group + key pair + k3s install via user_data) and its run guide |
| `01-core/` … `06-troubleshooting/` | Labs: README + YAML. All run on the k3s server in namespace `lab` |
| `07-eks/` | One-session EKS lab from AWS CloudShell, with a teardown checklist |
| `cheatsheet.md` | kubectl and Helm commands |
| `VSCODE.md` | VS Code setup for these labs |

## Rules
- **This repo is public.** Never commit personal details, IPs, account IDs, keys, Terraform state or tfvars. Personal notes go in `CLAUDE.local.md`.
- **Costs:** remind the learner to stop the EC2 instance at the end of every session. EKS (lab 7) must be deleted the same day; use the checklist in `07-eks/README.md`.
- **Ask before** `terraform apply`, `terraform destroy`, `eksctl create/delete`, or anything else that creates, changes or deletes AWS resources. Show the `plan` output first.
- Never print, copy or upload the private SSH key, passwords, sign-in codes or Secret values. The `lab-only-123` value in lab 3 is a dummy.
- Don't create IAM users or long-lived access keys. Terraform runs in CloudShell (already signed in), so its state lives in `~/k8s-learning/00-setup/terraform` there.
  If Terraform is ever run from the PC, use short-lived credentials (`aws login` in a recent AWS CLI v2, or IAM Identity Center).
- `bash` blocks in the READMEs run on the EC2 server or in CloudShell. `powershell` blocks run on the Windows PC.
- When editing lab files, keep the beginner-friendly comments in the YAML. Commit and push changes, then `git pull` on the server.
- When a lab is finished, tick its box in `README.md` and update `CLAUDE.local.md`.
