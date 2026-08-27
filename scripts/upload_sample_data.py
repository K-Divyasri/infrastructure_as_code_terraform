#!/usr/bin/env python3
"""Upload the sample data to the bronze layer of the lake.

You usually DON'T need this: Terraform already uploads sample_sales.csv on
`apply` (see modules/data_lake/main.tf, the aws_s3_object.sample_sales
resource). This script is here for when you want to push more files into the
lake without re-running Terraform — for example, dropping a folder of CSVs
into bronze to give the crawler more to chew on.

Usage:
    python scripts/upload_sample_data.py --bucket <bucket-name>
    python scripts/upload_sample_data.py --bucket <bucket-name> --prefix bronze/sales

It reads your AWS credentials the same way the AWS CLI does (env vars or
~/.aws/credentials). It will refuse to run if boto3 isn't installed or creds
aren't configured, and it tells you how to fix that.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

# sample_data sits next to this scripts/ folder.
DEFAULT_SOURCE = Path(__file__).resolve().parent.parent / "sample_data"


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Upload sample data to the lake's bronze layer.")
    parser.add_argument("--bucket", required=True, help="Target S3 bucket name (see `terraform output data_lake_bucket`).")
    parser.add_argument("--prefix", default="bronze/sales", help="Key prefix to upload under (default: bronze/sales).")
    parser.add_argument("--source", default=str(DEFAULT_SOURCE), help="Local folder of files to upload (default: ./sample_data).")
    return parser.parse_args()


def main() -> int:
    args = parse_args()

    # Import boto3 lazily so the script gives a friendly message instead of a
    # raw ImportError if the user hasn't installed it.
    try:
        import boto3
        from botocore.exceptions import BotoCoreError, ClientError, NoCredentialsError
    except ImportError:
        print("boto3 is not installed. Run:  pip install boto3", file=sys.stderr)
        return 1

    source = Path(args.source)
    if not source.exists():
        print(f"Source folder not found: {source}", file=sys.stderr)
        return 1

    files = [p for p in source.glob("*.csv") if p.is_file()]
    if not files:
        print(f"No .csv files found in {source}", file=sys.stderr)
        return 1

    s3 = boto3.client("s3")
    prefix = args.prefix.strip("/")

    try:
        for path in files:
            key = f"{prefix}/{path.name}"
            print(f"Uploading {path.name} -> s3://{args.bucket}/{key}")
            s3.upload_file(str(path), args.bucket, key)
    except NoCredentialsError:
        print("No AWS credentials found. Configure them with `aws configure` first.", file=sys.stderr)
        return 1
    except (BotoCoreError, ClientError) as exc:
        print(f"Upload failed: {exc}", file=sys.stderr)
        return 1

    print(f"Done. Uploaded {len(files)} file(s).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
