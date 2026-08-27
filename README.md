# Serverless Data Lake on AWS: provisioned with Terraform

A small but complete AWS data lake, defined entirely as code. One `terraform
apply` stands up an encrypted, versioned S3 bucket with a bronze/silver/gold
layout, a Glue Data Catalog database, a crawler that infers schema from the
raw files, and a least-privilege IAM role for Glue to use. One `terraform
destroy` removes every piece of it. No clicking around the AWS console, and
nothing left running to surprise you on the next bill.

## Architecture

```
                          terraform apply
                                │
        ┌───────────────────────┼────────────────────────┐
        ▼                       ▼                         ▼
┌───────────────┐       ┌───────────────┐        ┌─────────────────┐
│   IAM (role)  │       │  S3 data lake │        │   Glue catalog  │
│               │       │   (bucket)    │        │                 │
│ glue.amazon   │       │ ┌───────────┐ │        │ ┌─────────────┐ │
│ aws.com can   │       │ │  bronze/  │◀┼────────┼─│   crawler   │ │
│ assume; read- │──────▶│ │  silver/  │ │ scans  │ │  (bronze)   │ │
│ only on lake  │ role  │ │  gold/    │ │ bronze │ └──────┬──────┘ │
└───────────────┘       │ └───────────┘ │        │        ▼        │
                        └───────────────┘        │ ┌─────────────┐ │
                                                 │ │  database   │ │
                                                 │ │ (tables)    │ │
                                                 │ └─────────────┘ │
                                                 └─────────────────┘
                                                          │
                                                          ▼
                                                 query with Athena
```

The data flows in one direction: the lake is created first, IAM scopes its
permissions to that exact bucket, and Glue uses the IAM role plus the bronze
prefix as its crawl target. See [architecture.md](architecture.md) for the
reasoning behind each piece.

## What this proves

- Writing real, modular Terraform: three reusable modules wired through
  inputs and outputs, not one giant file.
- Modeling a lake the way teams actually do it: medallion layers, schema-on-read
  via a crawler, a catalog you can query.
- Security defaults that matter: encryption at rest, public access fully
  blocked, versioning on, and an IAM role that can only *read* the one bucket
  it needs.
- Using variables and outputs properly, tagging everything, and keeping state
  and secrets out of git.
- Treating infrastructure as disposable: spin it up to demo, tear it down to
  stay free.

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.10
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) v2, configured with credentials
- An AWS account (everything here fits comfortably in the free tier)

New to all of this? [DEPLOY.md](DEPLOY.md) walks through installing the tools,
setting a budget alert, and pushing the repo to GitHub, step by step.

## Run it

```bash
# 1. Set your values
cp terraform.tfvars.example terraform.tfvars
#    edit terraform.tfvars if you like (region, project name)

# 2. Download providers and initialize
terraform init

# 3. Preview what will be created
terraform plan

# 4. Build it
terraform apply
```

After `apply`, Terraform prints the bucket names, the Glue database and
crawler names, the role ARN, and a short "next steps" message. To turn the
sample data into queryable tables:

```bash
# Use the crawler name from the output
aws glue start-crawler --name datalake_demo_dev_db-bronze-crawler
aws glue get-tables    --database-name datalake_demo_dev_db
```

Then query the tables in the Athena console.

### Tear it down

```bash
terraform destroy
```

## Cost and free-tier safety

Everything in this project is free-tier friendly: S3 storage is a few
kilobytes, the Glue Data Catalog's first million objects are free, and the
crawler is on-demand (no schedule) so it only runs when you ask it to. The
real risk with any cloud project isn't this stack, it's forgetting it exists.

**Run `terraform destroy` when you're done.** And set an AWS Budgets alert
before you deploy anything, DEPLOY.md shows how. That habit is worth more
than any single config flag.

## How it's structured

```
├── providers.tf            # versions, provider config, commented S3 backend
├── variables.tf            # typed, documented input variables
├── main.tf                 # wires the three modules together
├── outputs.tf              # bucket/db/role names + a "next steps" message
├── terraform.tfvars.example
├── modules/
│   ├── data_lake/          # S3 bucket(s), encryption, versioning, prefixes
│   ├── glue_catalog/       # Glue database + crawler
│   └── iam/                # Glue role + least-privilege policies
├── sample_data/            # the CSV that seeds the bronze layer
├── scripts/                # optional boto3 helper to upload more data
└── walkthrough.ipynb       # a narrated, runnable deploy walkthrough
```

Each module is self-contained and documented in its own README. The root
config is deliberately thin: it just passes the right outputs from one module
into the next.

- **data_lake** is the only module that talks to S3. It hands back the bucket
  ARN and the bronze path.
- **iam** takes that bucket ARN and builds a role scoped to read it.
- **glue_catalog** takes the role ARN and the bronze path and sets up the
  crawler.

Provider configuration lives only in the root, which is the recommended way to
write reusable modules.

## What I'd add next

- A `silver`/`gold` ETL job (Glue or Lambda) that promotes cleaned data
  between layers, plus a crawler for each.
- An Athena workgroup and named queries managed as code instead of by hand.
- Lifecycle rules to expire old object versions so versioning never grows
  unbounded.
- Remote state in S3 with native locking (the backend block in providers.tf is
  ready to uncomment) so the project is team-safe.
- A second environment (`staging`) via a tfvars file to show the config scales.
