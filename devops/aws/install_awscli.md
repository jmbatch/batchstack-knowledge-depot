# Install AWS CLI v2 (Linux / WSL)

Install, configure, verify, update, and remove the AWS CLI v2. The `awscli` apt/pip packages are the
old v1 CLI or lag behind, so use AWS's official installer.

## 1. Install

```bash
sudo apt install -y unzip curl
# uname -m prints x86_64 or aarch64, matching AWS's download names
curl "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o "awscliv2.zip"
unzip -q awscliv2.zip
sudo ./aws/install
aws --version
rm -rf aws awscliv2.zip
```

## 2. Configure

```bash
aws configure            # access key, secret, default region, output format
# or, for IAM Identity Center (SSO):
aws configure sso
```

Credentials and settings are written to your home directory:

```text
~/.aws/credentials   # secrets
~/.aws/config        # region, output, profiles
```

## 3. Verify authentication

```bash
aws sts get-caller-identity
```

## Update

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o "awscliv2.zip"
unzip -q -o awscliv2.zip
sudo ./aws/install --update
```

## Uninstall

```bash
sudo rm -rf /usr/local/aws-cli
sudo rm -f /usr/local/bin/aws /usr/local/bin/aws_completer
# rm -rf ~/.aws    # only if you also want to delete your credentials/config
```

Next: [aws_cli_quick_reference.md](aws_cli_quick_reference.md) · [../terraform/deploy_ec2_quickstart.md](../terraform/deploy_ec2_quickstart.md)
