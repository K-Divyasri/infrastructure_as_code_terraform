# Deploying this project (and hosting it on GitHub)

This is the hands-on guide: install the tools, set up AWS safely, run the
Terraform, and put the repo on GitHub. It assumes Windows 11 with PowerShell,
but the Terraform commands are identical on macOS and Linux.

## 0. Set a budget alert FIRST

Before you create a single AWS resource, give yourself a safety net. This is
the one step people skip and regret.

1. Sign in to the AWS console and open **Billing and Cost Management → Budgets**.
2. Create a budget → **Zero spend budget** (or a small monthly cost budget,
   e.g. $1).
3. Enter your email for the alert.

Now if anything ever starts costing money, AWS emails you. Do this once and
forget about it.

## 1. Install the tools

**Terraform** — easiest via a package manager:

```powershell
# Windows (winget)
winget install HashiCorp.Terraform

# or Chocolatey
choco install terraform
```

Or download the zip from
<https://developer.hashicorp.com/terraform/install>, unzip it, and add the
folder to your PATH. Verify:

```powershell
terraform version   # expect v1.10 or newer
```

**AWS CLI v2**:

```powershell
winget install Amazon.AWSCLI
aws --version
```

## 2. Configure AWS credentials (safely)

Create an IAM user (or use IAM Identity Center) with programmatic access, then:

```powershell
aws configure
# AWS Access Key ID:     <paste>
# AWS Secret Access Key: <paste>
# Default region name:   us-east-1
# Default output format: json
```

Credential hygiene:

- Never paste keys into Terraform files or commit them. `aws configure` stores
  them in `~/.aws/credentials`, outside this repo.
- The `.gitignore` in this project already excludes `*.tfvars`, `*.tfstate`,
  and `.terraform/`, so state and secrets can't be committed by accident.
- Prefer a least-privilege user over your root account. Root keys should never
  be used day to day.

Confirm it works:

```powershell
aws sts get-caller-identity
```

## 3. Run the project

From the `project/` folder:

```powershell
copy terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars if you want a different region or project name

terraform init      # downloads the AWS + random providers
terraform plan      # shows exactly what will be created — read it
terraform apply     # type "yes" to build it
```

When it finishes, build the catalog tables and (optionally) tear everything
down:

```powershell
# names come from the apply output
aws glue start-crawler --name datalake_demo_dev_db-bronze-crawler
aws glue get-tables    --database-name datalake_demo_dev_db

terraform destroy   # removes everything — do this when you're done
```

## 4. Put it on GitHub

```powershell
cd project
git init
git add .
git commit -m "Serverless data lake provisioned with Terraform"
git branch -M main
git remote add origin https://github.com/<you>/<repo>.git
git push -u origin main
```

Before that first push, sanity-check what's staged:

```powershell
git status
```

You should NOT see `terraform.tfstate`, `terraform.tfvars`, or `.terraform/`.
If you do, stop — the `.gitignore` isn't being picked up (make sure you're
running git from inside `project/`).

### What makes this a good repo

- A README that explains the *why*, not just the commands.
- A `.gitignore` that keeps state and secrets out of history. The single worst
  mistake in an IaC repo is committing `terraform.tfstate` (it can contain
  secrets) — this repo blocks that by default.
- The provider lock file (`.terraform.lock.hcl`) **is** committed, so anyone
  cloning gets the same provider versions.
- CI that checks the code on every push (see below).

### CI: format and validate on every push

`.github/workflows/terraform.yml` runs `terraform fmt -check` and `terraform
validate` on GitHub's runners. It's static analysis only — no AWS credentials,
no cost — so it's safe on a public repo and catches formatting drift or invalid
config before anyone clones it. It works out of the box once the repo is on
GitHub; no setup required.

Run the same checks locally before you push:

```powershell
terraform fmt -recursive
terraform validate
```

## 5. Upgrade path: remote state on S3

Local state (the default here) lives in `terraform.tfstate` on your machine —
fine for solo learning, not for teams. To move state to S3 with native locking:

1. Create an S3 bucket for state (versioning on).
2. Uncomment the `backend "s3"` block in `providers.tf` and set the bucket name.
   It already uses `use_lockfile = true` (native S3 locking — the modern way;
   you do **not** need a DynamoDB table).
3. Run `terraform init -migrate-state`.

After that, `terraform.tfstate` no longer lives in your working directory, and
multiple people can collaborate without clobbering each other's state.
