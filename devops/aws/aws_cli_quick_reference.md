# AWS CLI Quick Reference

The one-page version. Full explanations: [aws_cli_reference.md](aws_cli_reference.md). Install: [install_awscli.md](install_awscli.md).

## Help

```bash
aws help
aws <service> help
aws <service> <operation> help
```

## Identity (run this first, every time)

```bash
aws sts get-caller-identity
```

## Profiles

```bash
aws configure --profile dev            # access keys
aws configure sso                      # IAM Identity Center (SSO) profile, preferred
aws sso login --profile dev
aws configure list-profiles
aws ec2 describe-instances --profile dev
export AWS_PROFILE=dev                 # default profile for this shell
```

## S3

```bash
aws s3 ls
aws s3 ls s3://bucket/prefix/ --recursive --human-readable --summarize
aws s3 cp file.txt s3://bucket/
aws s3 cp s3://bucket/file.txt .
aws s3 sync ./dir s3://bucket/dir/ --dryrun      # preview first
aws s3 sync ./dir s3://bucket/dir/ --delete      # mirror (deletes extra remote files!)
aws s3 presign s3://bucket/file.txt --expires-in 3600
```

## EC2

```bash
aws ec2 describe-instances
aws ec2 start-instances --instance-ids i-0123456789abcdef0
aws ec2 stop-instances  --instance-ids i-0123456789abcdef0
aws ec2 wait instance-running --instance-ids i-0123456789abcdef0
```

## Querying (JMESPath) and filtering

```bash
# --filters is applied server-side; --query shapes the output client-side
aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=running \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,Tags[?Key==`Name`]|[0].Value]' \
  --output table
```

## Output

```bash
--output json|yaml|table|text
--no-cli-pager            # or: export AWS_PAGER=""
```

## Pagination

```bash
--max-items 10            # cap total results (returns a NextToken to continue)
--page-size 100           # items per underlying API call (avoids timeouts)
--no-paginate             # only the FIRST page (the CLI auto-paginates by default)
```

## Debugging

```bash
--debug
--region us-west-2        # override region for one command
```

## Suggested learning progression

1. **Identity first**: `sts get-caller-identity`
2. **S3 basics**: upload / download / sync
3. **EC2 read-only**: describe instances
4. **Filtering & queries**: extract IDs with `--query`
5. **Write operations**: start/stop instances
6. **JSON input automation**: `--generate-cli-skeleton` + `--cli-input-json`
7. **Infrastructure as code**: move repeatable work to Terraform ([../terraform/](../terraform/))
