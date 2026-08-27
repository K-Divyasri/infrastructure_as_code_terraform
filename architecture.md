# Architecture and design notes

This document explains what gets built and, more usefully, *why* it's built
that way.

## The picture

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
                                                 query with Athena (SQL)
```

Three Terraform modules, created in dependency order:

1. **data_lake** builds the S3 bucket(s) and the prefix layout.
2. **iam** builds a role scoped to read that specific bucket.
3. **glue_catalog** builds the database and the crawler, using the role and the
   bronze path.

## Why a medallion (bronze / silver / gold) layout

It's the standard way to organize a lake, and it maps to how data actually
matures:

- **bronze** — raw, as-it-landed data. Messy is fine here. The sample CSV in
  this project has a missing customer, a `?` where a price should be, a
  negative quantity, and inconsistent region casing — exactly the kind of thing
  a real raw feed contains.
- **silver** — cleaned and conformed. Types fixed, bad rows handled,
  deduplicated.
- **gold** — business-ready aggregates the rest of the org queries.

Keeping these as separate prefixes (rather than separate buckets) means one set
of bucket-level security settings covers everything, and you can still scope
crawlers and jobs to a single layer. This project only crawls bronze; promoting
data into silver and gold is the natural next step (see the README's "what I'd
add next").

## Why Glue, and why a crawler

A lake is just files until something gives them structure. The **Glue Data
Catalog** is a managed metastore — it holds table definitions (schema,
location, format) that query engines like Athena and Spark read. The
**crawler** is the thing that fills the catalog: it samples the files under the
bronze prefix, infers column names and types, and registers tables
automatically. That's "schema-on-read" — you don't define tables up front, you
let the data describe itself.

The crawler is left **on-demand** (no schedule) on purpose. On a free-tier
account you don't want a job quietly running every few hours; you want to
trigger it when you have new data. A cron schedule is one variable away
(`crawler_schedule`) if you want it.

## Why a dedicated IAM role

Glue can't read your S3 bucket just because it's in your account — it needs an
identity with permission, and it gets that by *assuming a role*. Two pieces
make that work:

- A **trust policy** that says "the Glue service is allowed to assume this
  role." Without it, nothing can use the role at all.
- **Permission policies** that say what the role can do once assumed. We attach
  AWS's managed `AWSGlueServiceRole` for the baseline Glue plumbing, and add a
  small inline policy granting **read-only** access to *only this project's
  bucket*.

The crawler never writes to the lake, so it gets no `PutObject`. Scoping to a
single bucket ARN (not `*`) means a mistake or a compromise can't reach
anything else in the account. That's least privilege in practice, and it's the
habit worth building early.

## Design trade-offs

- **Local state by default.** Simpler for a beginner to run immediately. The
  cost is that state isn't shared or locked across machines. The S3 backend
  block in `providers.tf` is the documented upgrade path, using native S3
  locking (`use_lockfile`) rather than the legacy DynamoDB table.
- **`force_destroy = true` on the buckets.** This lets `terraform destroy`
  delete buckets that still contain objects, which is what you want for a
  disposable demo. For real data you'd flip it to `false` so a destroy can't
  wipe a non-empty bucket by accident. It's a variable, so it's a one-line
  change.
- **SSE-S3 (AES256) encryption, not KMS.** SSE-S3 is free and needs zero key
  management. KMS gives you finer-grained control and audit, at a small cost and
  more setup — overkill for this project, but the right call for regulated data.
- **One bucket with prefixes, not three buckets.** Fewer moving parts and one
  security baseline to reason about. Separate buckets per layer make sense once
  layers need different access controls or lifecycle rules.
- **A separate Athena results bucket.** Query output is kept apart from source
  data so results never get mistaken for, or crawled as, real lake data.

## How `destroy` keeps it free

Every resource here is managed by Terraform and tagged `managed_by =
terraform`, so there are no orphaned, click-created resources to forget about.
`terraform destroy` walks the state and deletes everything it created — the
buckets (emptied first, thanks to `force_destroy`), the Glue database and
crawler, and the IAM role and policies. After a destroy, your account is back
to zero project resources, and the only thing left is the budget alert you set
up, quietly watching for anything you missed.
