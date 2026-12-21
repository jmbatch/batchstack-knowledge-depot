# Quickstart: Deploy an EC2 Instance with Terraform

From zero to a running (and destroyed) EC2 instance. Prerequisites:

- AWS CLI v2 installed and authenticated: [../aws/install_awscli.md](../aws/install_awscli.md)
- Terraform installed: [install_terraform.md](install_terraform.md)

## 1. Verify AWS authentication

```bash
aws sts get-caller-identity
```

Terraform reuses the same credentials. See [terraform_awscli_relationship.md](terraform_awscli_relationship.md).

## 2. Create a working directory

```bash
mkdir -p ~/ec2-demo && cd ~/ec2-demo
```

## 3. Create `main.tf`

The AMI is looked up at plan time from AWS's public SSM parameter, so it's always the latest
Amazon Linux 2023 image for the region. Hard-coded AMI IDs are region-specific and go stale.
(Amazon Linux 2 reached end of life in June 2026.)

```hcl
terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

variable "region" {
  type    = string
  default = "us-east-1"
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "example" {
  ami           = data.aws_ssm_parameter.al2023.value
  instance_type = "t3.micro"

  tags = {
    Name = "terraform-ec2-demo"
  }
}

output "instance_id" {
  value = aws_instance.example.id
}

output "public_ip" {
  value = aws_instance.example.public_ip
}
```

## 4. Run the Terraform lifecycle

```bash
terraform init        # download the AWS provider
terraform fmt         # format files
terraform validate    # catch syntax/type errors
terraform plan        # preview: should show "1 to add"
terraform apply       # type 'yes' to create
terraform output      # show instance_id / public_ip
```

Confirm with the CLI:

```bash
aws ec2 describe-instances --filters Name=tag:Name,Values=terraform-ec2-demo \
  --query 'Reservations[].Instances[].[InstanceId,State.Name,PublicIpAddress]' --output table
```

## 5. Clean up (avoid charges)

```bash
terraform destroy     # type 'yes'
```

## Notes

- This launches into the **default VPC** with the default security group, so nothing is reachable
  from the internet. To SSH in, add an `aws_key_pair` and an `aws_security_group` allowing TCP/22
  from your IP only. Better still, use SSM Session Manager (no open ports).
- Keep `terraform.tfstate` out of Git. It can contain sensitive values. See [terraform_cheatsheet.md](terraform_cheatsheet.md) for `.gitignore` and remote state.
