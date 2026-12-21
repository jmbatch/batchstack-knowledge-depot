# Terraform Cheat Sheet: Project Components & Commands

What a Terraform project is made of, the conventional files, the commands you'll run, and state basics.

Related: [install_terraform.md](install_terraform.md), [deploy_ec2_quickstart.md](deploy_ec2_quickstart.md), [terraform_awscli_relationship.md](terraform_awscli_relationship.md)

## What is a Terraform project?

A Terraform project (a **root module**) is a directory containing:

- Configuration files written in HCL (`*.tf`)
- Input variables that make the project reusable
- Outputs that expose useful results
- Providers that let Terraform talk to external systems
- Resources that describe infrastructure objects
- Modules that organize and reuse configuration
- State that tracks what Terraform believes exists

The core idea: **you describe the desired end state, and Terraform calculates the actions needed to reach it.**

That makes Terraform:

- Declarative, not imperative
- Based on a dependency graph (resources referencing each other are ordered automatically)
- Driven by state

## Parts of a project

| Component | What it is | Why it matters |
| --- | --- | --- |
| **HCL** | Terraform language syntax | Used to define infrastructure |
| **Provider** | Plugin for a platform/API | Lets Terraform manage AWS, vSphere, Proxmox, etc. |
| **Resource** | A real infrastructure object | VM, network, disk, DNS record, security group |
| **Data source** | Read-only lookup | Query existing infrastructure |
| **Variable** | Input to configuration | Makes code reusable and configurable |
| **Output** | Value exported from configuration | Shows or passes useful values |
| **Local** | Named local expression | Reduces duplication and simplifies logic |
| **Module** | Reusable package of Terraform code | Organizes and standardizes deployments |
| **State file** | Terraform's record of managed objects | Maps config to real resource IDs |
| **Backend** | Where state is stored | Local file or remote storage (S3, etc.) |
| **Plan** | Execution preview | Shows what Terraform will do |
| **Apply** | Actual execution | Creates, changes, or destroys resources |

## Common files and their purpose

Terraform loads **every** `*.tf` file in the directory as one configuration; filenames are only
conventions. The exceptions with special meaning: `terraform.tfvars` and `*.auto.tfvars` (auto-loaded
variable values) and `*_override.tf` (override files).

```text
project/
├── versions.tf        # terraform { required_version, required_providers, backend }
├── providers.tf       # provider "aws" { ... }
├── main.tf            # resources, data sources, module calls
├── variables.tf       # variable declarations (type, default, description, validation)
├── outputs.tf         # output values
├── locals.tf          # optional: local values
├── terraform.tfvars   # variable VALUES (auto-loaded; often environment-specific)
├── .terraform.lock.hcl  # provider version lock. Commit this.
└── modules/
    └── network/       # child module: same file conventions
```

### main.tf

Usually holds the main infrastructure objects: resources, data sources, module calls, sometimes locals and providers.

```hcl
data "vsphere_datacenter" "dc" {
  name = "dc01"
}

data "vsphere_datastore" "datastore" {
  name          = "ds01"
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_compute_cluster" "cluster" {
  name          = "cluster01"
  datacenter_id = data.vsphere_datacenter.dc.id
}

resource "vsphere_virtual_machine" "web01" {
  name             = "web-01"
  num_cpus         = 2
  memory           = 4096
  datastore_id     = data.vsphere_datastore.datastore.id
  resource_pool_id = data.vsphere_compute_cluster.cluster.resource_pool_id
  # ... guest_id, network_interface, disk, clone blocks omitted
}
```

### variables.tf

```hcl
variable "instance_type" {
  type        = string
  description = "EC2 instance size"
  default     = "t3.micro"

  validation {
    condition     = can(regex("^t3\\.", var.instance_type))
    error_message = "Only t3 instance types are allowed in this lab."
  }
}

variable "db_password" {
  type      = string
  sensitive = true          # redacted in plan/apply output (still stored in state!)
}
```

Ways to set values, lowest → highest precedence:
`default` in the declaration → `TF_VAR_name` env vars → `terraform.tfvars` → `*.auto.tfvars` (alphabetical)
→ `-var` / `-var-file` on the command line (in the order given). If nothing sets a variable with no default, Terraform prompts.

### outputs.tf

```hcl
output "public_ip" {
  value       = aws_instance.web.public_ip
  description = "Public IP of the web server"
}
```

### locals

```hcl
locals {
  common_tags = {
    Project     = "batchstack"
    Environment = var.env
  }
}

resource "aws_instance" "web" {
  # ...
  tags = merge(local.common_tags, { Name = "web-01" })
}
```

### Modules

```hcl
module "network" {
  source   = "./modules/network"            # or "terraform-aws-modules/vpc/aws" from the registry
  # version = "~> 5.0"                       # registry modules only
  cidr     = "10.10.0.0/16"
}

# use its outputs
subnet_id = module.network.public_subnet_id
```

## Meta-arguments

```hcl
resource "aws_instance" "web" {
  count = 3                                  # web[0], web[1], web[2]
  # for_each = toset(["a", "b"])             # web["a"], web["b"]  (stable keys; usually preferred)
  depends_on = [aws_iam_role_policy.app]     # explicit ordering when there's no reference

  lifecycle {
    create_before_destroy = true
    prevent_destroy       = false
    ignore_changes        = [tags["LastScanned"]]
  }
}
```

## Commands

| Command | What it does |
| --- | --- |
| `terraform init` | Download providers/modules, configure the backend (`-upgrade` to bump within constraints) |
| `terraform fmt -recursive` | Format all files |
| `terraform validate` | Syntax and type checks (no API calls) |
| `terraform plan` | Preview changes (`-out=tfplan` to save) |
| `terraform apply` | Apply changes (`apply tfplan` applies exactly the saved plan) |
| `terraform destroy` | Destroy everything in state |
| `terraform output [-json]` | Show outputs |
| `terraform show` | Human-readable state or saved plan |
| `terraform state list` | List resources in state |
| `terraform state show <addr>` | Details of one resource |
| `terraform state mv` / `rm` | Rename / forget resources (prefer `moved {}` / `removed {}` blocks) |
| `terraform import <addr> <id>` | Adopt an existing resource (or use an `import {}` block, 1.5+) |
| `terraform apply -replace=<addr>` | Force-recreate one resource (replaces `taint`) |
| `terraform plan -target=<addr>` | Limit to one resource (for emergencies, not routine use) |
| `terraform workspace new/select/list` | Multiple state instances of one config |
| `terraform console` | Evaluate expressions interactively |
| `terraform graph \| dot -Tpng > graph.png` | Visualize the dependency graph |

## State

- `terraform.tfstate` maps your config to real resource IDs. **Don't edit it by hand** and **don't commit it**: it can contain secrets.
- For teams, use a **remote backend** with locking:

```hcl
terraform {
  backend "s3" {
    bucket       = "my-tf-state-bucket"
    key          = "lab/ec2-demo/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true      # S3-native locking (Terraform 1.10+); older setups use a DynamoDB table
  }
}
```

## .gitignore for Terraform

```gitignore
.terraform/
*.tfstate
*.tfstate.*
crash.log
*.tfvars          # if they contain secrets; commit example.tfvars instead
override.tf
override.tf.json
*_override.tf
tfplan
# DO commit .terraform.lock.hcl
```
