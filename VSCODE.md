# Using VS Code + the Claude extension for these labs

## 1. Install VS Code and the extensions
```powershell
winget install -e --id Microsoft.VisualStudioCode
```
Open a **new** PowerShell window (so `code` is found), then:
```powershell
code --install-extension anthropic.claude-code
code --install-extension hashicorp.terraform
code --install-extension redhat.vscode-yaml
code --install-extension ms-kubernetes-tools.vscode-kubernetes-tools
code --install-extension ms-vscode-remote.remote-ssh
```
| Extension | Why |
|---|---|
| Claude Code | Ask Claude about the labs, errors and YAML, right next to the files |
| HashiCorp Terraform | Syntax highlighting and autocomplete for `main.tf` |
| YAML (Red Hat) | Flags Kubernetes YAML mistakes as you type (set up by `.vscode/settings.json` in this folder) |
| Kubernetes | Browse pods, logs and services in a side panel |
| Remote - SSH | Open folders and terminals **on the EC2 server** from VS Code |

## 2. Open the labs folder
```powershell
code <path-to>\k8s-learning
```
Open Claude: click the Claude icon in the sidebar (or **Ctrl+Shift+P → "Claude Code"**), then sign in with your Claude account.
Claude automatically reads [CLAUDE.md](CLAUDE.md) in this folder, so it knows the plan, your progress and the cost rules.
Good first prompts:
- "Where am I in the labs, and what's next?"
- "Explain 01-core/deployment.yaml line by line."
- "Quiz me on the Check yourself questions for lab 2."
- "Here's my terraform plan output: [paste]. Does it look right?"

## 3. Work directly on the server (Remote - SSH)
Once the server is running (see [00-setup/terraform/README.md](00-setup/terraform/README.md)):

1. **Ctrl+Shift+P → "Remote-SSH: Open SSH Configuration File"** → pick `%USERPROFILE%\.ssh\config` and add:
   ```
   Host k8s-lab
       HostName <public_ip>
       User ec2-user
       IdentityFile ~/.ssh/k8s-lab
   ```
2. **Ctrl+Shift+P → "Remote-SSH: Connect to Host" → k8s-lab.** A new VS Code window opens, connected to the server.
3. **File → Open Folder → `/home/ec2-user/k8s-learning`.**
4. **Terminal → New Terminal** gives you a bash shell on the server. Run the lab commands there.

Why this helps:
- You edit YAML on the server directly and test it right away. (Pushing from the server needs a GitHub token there, so commit from your PC instead.)
- The **Ports** tab (next to Terminal) forwards ports automatically. For lab 5, `kubectl port-forward ... 8443:443`
  shows up as `localhost:8443` on your PC without a separate SSH tunnel.

Remember: the public IP changes each time you start the instance. Update `HostName` in the SSH config when it does.

Claude in the remote window runs on the server and asks you to sign in again there. You can do that, or keep
Claude in your local window (step 2) and paste errors into it.

## 4. Stop the server when you're done
Close the remote window, then stop the instance (CloudShell commands in the Terraform guide, or **EC2 → Instance state → Stop**).
