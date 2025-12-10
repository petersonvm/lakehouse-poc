# AWS Serverless Data Lakehouse (Metadata-Driven) – Terraform

## Overview
- Deploys S3 storage (bronze/silver/config/scripts/temp), IAM Glue role, Glue Job, Glue Database + Crawler.
- Uploads local artifacts from `../src/etl_rules.json` and `../src/main.py` to the bucket.

## Prereqs
- AWS account with credentials configured (`aws configure`).
- Terraform >= 1.6; AWS provider >= 5.x.

## Variables
- `aws_region`: AWS region (default `us-east-1`).
- `bucket_base_name`: Base bucket name; final name is `<base>-<account>-<region>`.

## Quick Start (PowerShell)
```powershell
Set-Location "c:\dev\HP\wsas\Poc3\terraform"
$env:TF_VAR_aws_region = "us-east-1"
$env:TF_VAR_bucket_base_name = "wsas-medallion-poc"   # choose a unique base name
terraform init
terraform apply -auto-approve
```

## Outputs
- `bucket_name`: Created S3 bucket name.

## Glue Job
- Name: `Medallion-Polyglot-Ingestor`
- Script: `s3://<bucket>/scripts/main.py`
- Defaults:
  - `--TempDir`: `s3://<bucket>/temp/`
  - `--job-bookmark-option`: `job-bookmark-enable`
  - `--enable-glue-datacatalog`: `true`
  - `--config_s3_path`: `s3://<bucket>/config/etl_rules.json`

## Glue Catalog
- Database: `medallion_poc`
- Crawler: `Crawler-Silver-Telemetry` → `s3://<bucket>/silver/` with schema updates.

## Athena (Gold Layer)
- Workgroup: `medallion-wg` → Results to `s3://<bucket>/temp/`
- IAM Policy: `MedallionAthenaAccess` (attach to your user/role for console access)
  - After apply, note the `athena_policy_arn` output
  - In IAM Console: attach this policy to your IAM user or role

## Named Queries (Execute Manually)
Due to permission constraints during Terraform apply, execute these in Athena console under `medallion-wg`:

**View 1: vw_gold_notebook_health**
```sql
CREATE OR REPLACE VIEW vw_gold_notebook_health AS
SELECT m.event_timestamp, m.device_id, m.ram_bytes_total, s.model, s.os_name, s.cpu_model, s.secure_boot_status
FROM "medallion_poc"."silver_notebook_metrics" m
JOIN "medallion_poc"."silver_notebook_specs" s ON m.device_id = s.device_id
WHERE s.event_timestamp = (
  SELECT MAX(event_timestamp) FROM "medallion_poc"."silver_notebook_specs" s2 WHERE s2.device_id = m.device_id
);
```

**View 2: vw_gold_printer_alerts**
```sql
CREATE OR REPLACE VIEW vw_gold_printer_alerts AS
SELECT p.event_timestamp, p.device_id, p.model, c.color, c.remainingLevelPercent
FROM "medallion_poc"."silver_printers" p
JOIN "medallion_poc"."silver_printer_cartridges" c ON p.device_id = c.device_id AND p.event_timestamp = c.event_timestamp
WHERE c.remainingLevelPercent <= 20;
```

## Operate
```powershell
# Start crawler
aws glue start-crawler --name "Crawler-Silver-Telemetry" --region $env:TF_VAR_aws_region

# Start job run
aws glue start-job-run --job-name "Medallion-Polyglot-Ingestor" --region $env:TF_VAR_aws_region

# Attach Athena policy to your user (replace YOUR_USERNAME)
aws iam attach-user-policy --user-name YOUR_USERNAME --policy-arn $(terraform output -raw athena_policy_arn)
```

## Layout
- `terraform/main.tf`: Provider and module wiring
- `terraform/modules/s3`: Bucket, prefixes, and uploads
- `terraform/modules/iam`: Glue role, policies
- `terraform/modules/glue_job`: Glue job definition
- `terraform/modules/glue_catalog`: Database and crawler
