# How Terraform Uses AWS CLI Configuration

Terraform's AWS provider and the AWS CLI share the same credential sources, so if
`aws sts get-caller-identity` works, `terraform plan` usually will too.

## `aws configure`

`aws configure` writes credentials and settings to your home directory:

```text
~/.aws/credentials
~/.aws/config
```

Terraform's AWS provider reads both automatically. No credentials belong in `.tf` files.

## Credential chain

The AWS provider checks these sources **in order** and uses the first one that provides credentials:

1. **Provider block parameters**: `access_key` / `secret_key`. Never hard-code these.

    ```hcl
    provider "aws" {
      access_key = "..."   # don't do this
      secret_key = "..."
    }
    ```

2. **Environment variables**

    ```bash
    export AWS_ACCESS_KEY_ID=...
    export AWS_SECRET_ACCESS_KEY=...
    export AWS_SESSION_TOKEN=...   # temporary credentials only
    ```

3. **Shared credentials file**: `~/.aws/credentials` (created by `aws configure`)
4. **Shared config file**: `~/.aws/config` (profiles, SSO, `role_arn`/`source_profile`)
5. **Container credentials**: ECS task roles, EKS Pod Identity
6. **Instance profile credentials**: EC2 instance metadata (IMDS)

Which profile is used from steps 3–4: the provider's `profile` argument, else `AWS_PROFILE`, else `default`.

## Recommended patterns

### Pick a profile per environment

```hcl
provider "aws" {
  region  = "us-east-1"
  profile = "dev"          # or leave it out and export AWS_PROFILE=dev
}
```

```bash
AWS_PROFILE=prod terraform plan
```

### IAM Identity Center (SSO)

```bash
aws configure sso --profile dev    # one-time
aws sso login --profile dev        # each session
AWS_PROFILE=dev terraform plan     # provider picks up the cached SSO credentials
```

### Assume a role (cross-account, least privilege)

```hcl
provider "aws" {
  region = "us-east-1"
  assume_role {
    role_arn     = "arn:aws:iam::123456789012:role/TerraformDeploy"
    session_name = "terraform"
  }
}
```

### CI/CD (no stored keys)

Use OIDC federation (e.g. GitHub Actions → `aws-actions/configure-aws-credentials` with `role-to-assume`).
The job receives short-lived credentials as environment variables (step 2 of the chain).

## Debugging which identity Terraform uses

```hcl
data "aws_caller_identity" "current" {}

output "whoami" {
  value = data.aws_caller_identity.current.arn
}
```

```bash
terraform plan                                              # shows whoami under "Changes to Outputs"
TF_LOG=DEBUG terraform plan 2>&1 | grep -i credential        # verbose provider logs
```
