# AWS CLI: Comprehensive Learning Guide

How the AWS CLI v2 works, how it authenticates, and the commands and patterns worth knowing.
One-page version: [aws_cli_quick_reference.md](aws_cli_quick_reference.md).

## 1. What AWS CLI Actually Is (Mental Model)

The AWS CLI is a **thin wrapper over AWS APIs**.

* Every command → maps to an AWS API call
* Structure:

  ```bash
  aws <service> <operation> --parameters
  ```

Example:

```bash
aws ec2 describe-instances
```

→ Calls EC2 `DescribeInstances` API

---

## 2. Installation & Setup

### Install (Linux)

See [install_awscli.md](install_awscli.md) for x86_64/ARM, updating, and uninstalling.

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o awscliv2.zip   # x86_64 or aarch64
unzip awscliv2.zip
sudo ./aws/install
```

macOS: `brew install awscli` or the official `.pkg` installer.

### Verify

```bash
aws --version
```

---

## 3. Authentication & Configuration

### Basic Config

```bash
aws configure
```

Prompts:

* Access Key ID
* Secret Access Key
* Region
* Output format

Stored in:

```text
~/.aws/credentials   # access keys (secrets)
~/.aws/config        # region, output, profiles, SSO settings
```

Example files:

```ini
# ~/.aws/credentials
[default]
aws_access_key_id = AKIA...
aws_secret_access_key = ...

# ~/.aws/config  (note: "profile " prefix for non-default profiles here only)
[default]
region = us-east-1
output = json

[profile prod]
region = us-west-2
role_arn = arn:aws:iam::123456789012:role/Admin
source_profile = default
```

---

### IAM Identity Center / SSO (preferred over long-lived keys)

```bash
aws configure sso            # one-time: start URL, region, account, role → creates a profile
aws sso login --profile dev  # opens a browser; caches short-lived credentials
aws sts get-caller-identity --profile dev
```

---

### Named Profiles (critical for real workflows)

```bash
aws configure --profile dev
aws configure --profile prod
```

Usage:

```bash
aws ec2 describe-instances --profile dev
```

---

### Environment Variables (override config files)

```bash
export AWS_PROFILE=dev               # pick a profile for the whole shell
export AWS_REGION=us-east-1          # AWS_DEFAULT_REGION also works
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...         # only for temporary credentials
```

### Credential resolution order

1. Command-line options (`--profile`, `--region`)
2. Environment variables
3. Assume-role / web identity / SSO settings in the profile
4. `~/.aws/credentials` and `~/.aws/config`
5. Container credentials (ECS task role)
6. Instance metadata (EC2 instance profile)

---

## 4. Command Structure Deep Dive

### General Pattern

```bash
aws <service> <operation> \
  --param1 value \
  --param2 value
```

### Help System (very important)

```bash
aws help
aws ec2 help
aws ec2 run-instances help
```

---

## 5. Output Formats

| Format         | Use Case       |
| -------------- | -------------- |
| json (default) | scripting, jq  |
| yaml           | human-readable, nested data |
| table          | human-readable |
| text           | shell pipelines (tab-separated) |

Example:

```bash
aws ec2 describe-instances --output table
```

---

## 6. Filtering & Querying (JMESPath)

This is one of the **most important skills**.

### Example

```bash
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].InstanceId'
```

### Filter by tag

```bash
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=web-server"
```

`--filters` runs **server-side** (less data transferred). `--query` runs **client-side** on the response.

### Useful JMESPath patterns

```bash
# Several fields per instance, as a table
--query 'Reservations[].Instances[].[InstanceId,State.Name,PrivateIpAddress]' --output table

# Named fields (objects)
--query 'Reservations[].Instances[].{id:InstanceId,type:InstanceType}'

# Pull the Name tag
--query 'Reservations[].Instances[].Tags[?Key==`Name`].Value | []'

# Filter inside the query
--query 'Reservations[].Instances[?State.Name==`running`].InstanceId'
```

---

### Combine filter + query

```bash
aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].InstanceId'
```

---

## 7. Core Services Cheat Sheet

---

## EC2 (Compute)

### List instances

```bash
aws ec2 describe-instances
```

### Launch instance

```bash
aws ec2 run-instances \
  --image-id resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --count 1 \
  --instance-type t3.micro \
  --key-name my-key \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=cli-demo}]'
```

### Start / Stop

```bash
aws ec2 start-instances --instance-ids i-123
aws ec2 stop-instances --instance-ids i-123
```

---

## S3 (Storage)

### List buckets

```bash
aws s3 ls
```

### List contents

```bash
aws s3 ls s3://my-bucket
```

### Upload

```bash
aws s3 cp file.txt s3://my-bucket/
```

### Download

```bash
aws s3 cp s3://my-bucket/file.txt .
```

### Sync (important)

```bash
aws s3 sync ./local-dir s3://my-bucket/ --dryrun   # preview
aws s3 sync ./local-dir s3://my-bucket/
aws s3 sync ./local-dir s3://my-bucket/ --delete   # also delete remote files not present locally
```

### Make / remove a bucket

```bash
aws s3 mb s3://my-unique-bucket-name --region us-east-1
aws s3 rb s3://my-unique-bucket-name --force       # deletes all objects first!
```

---

## IAM (Identity)

### List users

```bash
aws iam list-users
```

### List roles

```bash
aws iam list-roles
```

---

## STS (Identity Context)

### Who am I (use constantly)

```bash
aws sts get-caller-identity
```

---

## CloudWatch (Monitoring)

### List metrics

```bash
aws cloudwatch list-metrics
```

---

## 8. Pagination & Limits

AWS APIs return results in pages. **The CLI follows the pages for you by default** and returns everything.

### Only the first page

```bash
--no-paginate
```

### Limit total results / resume

```bash
aws s3api list-objects-v2 --bucket my-bucket --max-items 100
# output includes "NextToken": "...". Continue with:
aws s3api list-objects-v2 --bucket my-bucket --max-items 100 --starting-token <NextToken>
```

### Smaller API calls (avoid timeouts on huge listings)

```bash
--page-size 100
```

---

## 9. Working with JSON Input

### Input from a JSON file

```bash
aws ec2 run-instances \
  --cli-input-json file://config.json
```

Any parameter can also read a file: `--user-data file://init.sh`, `--policy-document file://policy.json`.

---

### Generate skeleton

```bash
aws ec2 run-instances --generate-cli-skeleton > config.json   # edit, then use --cli-input-json
```

---

## 10. Debugging & Troubleshooting

### Enable debug output

```bash
aws ec2 describe-instances --debug
```

### Common issues

| Problem | Likely cause | Check |
| --- | --- | --- |
| `AccessDenied` / `UnauthorizedOperation` | IAM permissions | `aws sts get-caller-identity`, then the policy |
| `InvalidClientTokenId` | Bad or deleted access key | `aws configure list` |
| `ExpiredToken` | SSO/STS session expired | `aws sso login --profile <p>` |
| Resource "not found" | Wrong region or account | `--region`, `get-caller-identity` |
| `Unable to locate credentials` | No profile/env vars | `aws configure list` |
| Clock skew errors | System time drift (common in WSL) | `sudo hwclock -s` or restart WSL |

---

## 11. Useful Global Flags

| Flag           | Purpose            |
| -------------- | ------------------ |
| --profile      | choose credentials |
| --region       | override region    |
| --output       | format             |
| --query        | filter output      |
| --debug        | verbose logging    |
| --no-cli-pager | disable pager      |

---

## 12. Practical Workflow Patterns

### Pattern 1: Discover → Filter → Act

```bash
# Find running instances tagged env=dev
ids=$(aws ec2 describe-instances \
  --filters Name=tag:env,Values=dev Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].InstanceId' --output text)

# Act on them (text output is whitespace-separated, so leave $ids unquoted)
[ -n "$ids" ] && aws ec2 stop-instances --instance-ids $ids
```

---

### Pattern 2: Pipe into shell

```bash
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].InstanceId' \
  --output text
```

---

### Pattern 3: Combine with jq (advanced)

```bash
aws ec2 describe-instances | jq -r '.Reservations[].Instances[].InstanceId'
```

### Pattern 4: Wait for state changes

```bash
aws ec2 start-instances --instance-ids i-0123456789abcdef0
aws ec2 wait instance-running --instance-ids i-0123456789abcdef0
```

---

## 13. Autocomplete (Highly Recommended)

```bash
# add to ~/.bashrc
complete -C "$(command -v aws_completer)" aws
```

Or use the interactive auto-prompt: `aws --cli-auto-prompt` (or `export AWS_CLI_AUTO_PROMPT=on-partial`).

---

## 14. Security Best Practices

* Never hardcode credentials or commit `~/.aws/` contents
* Prefer short-lived credentials:
  * IAM Identity Center (SSO) for humans
  * IAM roles for EC2/ECS/Lambda (instance profiles, task roles)
  * `sts assume-role` for cross-account access
* Use least privilege, and enable MFA on any IAM user that still has keys
* Rotate or delete unused access keys (`aws iam list-access-keys`)

---

## 15. Underlying Concepts You Should Understand

To fully master AWS CLI, you need:

### AWS Concepts

* Regions vs Availability Zones
* IAM (users, roles, policies)
* Resource identifiers (ARNs)

### CLI Concepts

* JSON structure navigation
* JMESPath queries
* Shell piping

### API Concepts

* Idempotency
* Pagination
* Rate limiting
