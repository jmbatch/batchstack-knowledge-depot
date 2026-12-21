# Terraform Installation (Debian / Ubuntu / WSL)

Install Terraform from HashiCorp's official apt repository.

```bash
sudo apt update && sudo apt install -y gnupg wget

wget -O- https://apt.releases.hashicorp.com/gpg \
  | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

# $VERSION_CODENAME comes from /etc/os-release (works on minimal images without lsb_release)
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com $(. /etc/os-release && echo "$VERSION_CODENAME") main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list

sudo apt update && sudo apt install -y terraform
terraform -version
```

## Shell tab completion

```bash
terraform -install-autocomplete   # adds a line to ~/.bashrc; open a new shell
```

## Alternatives

- **Pin multiple versions per project:** [`tfenv`](https://github.com/tfutils/tfenv) or `mise use terraform@1.x`.
- **OpenTofu** (open-source fork under the Linux Foundation): a drop-in CLI named `tofu`. Install guide: <https://opentofu.org/docs/intro/install/>.

Next: [deploy_ec2_quickstart.md](deploy_ec2_quickstart.md) · [terraform_cheatsheet.md](terraform_cheatsheet.md)
