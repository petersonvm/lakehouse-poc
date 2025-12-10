# AWS Serverless Data Lakehouse (Medallion Architecture)

A **Metadata-Driven Data Lakehouse** built on AWS using Terraform, featuring Apache Iceberg for ACID transactions and time-travel capabilities.

## Architecture Overview

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Bronze    │───▶│   Silver    │───▶│    Gold     │───▶│   Athena    │
│  (Landing)  │    │ (Processed) │    │   (Views)   │    │  (Queries)  │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
       │                  │                  │                  │
       └──────────────────┴──────────────────┴──────────────────┘
                              Amazon S3 Bucket
```

### Components

| Component | AWS Service | Purpose |
|-----------|-------------|---------|
| Storage | Amazon S3 | Data lake storage with medallion zones |
| Processing | AWS Glue | Spark ETL with Iceberg support |
| Catalog | AWS Glue Data Catalog | Metadata management |
| Query | Amazon Athena | SQL analytics on Gold layer |
| Security | IAM | Role-based access control |

## Features

- **Metadata-Driven ETL**: Generic Glue job reads transformation rules from JSON config
- **Apache Iceberg**: ACID transactions, schema evolution, time-travel queries
- **Medallion Architecture**: Bronze → Silver → Gold data layers
- **Serverless**: No infrastructure to manage, pay-per-use pricing
- **Infrastructure as Code**: Fully managed via Terraform

## Project Structure

```
.
├── src/
│   ├── main.py              # Glue ETL script
│   └── etl_rules.json       # Metadata-driven transformation rules
├── terraform/
│   ├── main.tf              # Root module wiring
│   ├── variables.tf         # Input variables
│   ├── outputs.tf           # Output values
│   ├── athena_user_policy.tf # IAM policy for Athena access
│   └── modules/
│       ├── s3/              # S3 bucket and prefixes
│       ├── iam/             # Glue service role and policies
│       ├── glue_job/        # Glue job with Iceberg config
│       ├── glue_catalog/    # Glue database
│       └── athena/          # Athena workgroup and named queries
└── README.md
```

## Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.6
- Git

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/petersonvm/lakehouse-poc.git
cd lakehouse-poc
```

### 2. Configure Variables

```powershell
cd terraform
$env:TF_VAR_aws_region = "us-east-1"
$env:TF_VAR_bucket_base_name = "your-unique-bucket-name"
```

### 3. Deploy Infrastructure

```powershell
terraform init
terraform plan
terraform apply -auto-approve
```

### 4. Verify Outputs

```powershell
terraform output
```

Expected outputs:
- `bucket_name`: S3 bucket with medallion zones
- `glue_job_name`: Glue job name (`Medallion-Polyglot-Ingestor`)
- `athena_workgroup`: Athena workgroup (`medallion-wg`)
- `athena_policy_arn`: IAM policy for Athena access

## Usage

### Run the Glue Job

```powershell
aws glue start-job-run --job-name "Medallion-Polyglot-Ingestor" --region $env:TF_VAR_aws_region
```

### Query Gold Layer in Athena

Connect to Athena workgroup `medallion-wg` and run:

```sql
-- Notebook health view
CREATE OR REPLACE VIEW vw_gold_notebook_health AS
SELECT m.event_timestamp, m.device_id, m.ram_bytes_total, 
       s.model, s.os_name, s.cpu_model, s.secure_boot_status
FROM "medallion_poc"."silver_notebook_metrics" m
JOIN "medallion_poc"."silver_notebook_specs" s ON m.device_id = s.device_id
WHERE s.event_timestamp = (
  SELECT MAX(event_timestamp) 
  FROM "medallion_poc"."silver_notebook_specs" s2 
  WHERE s2.device_id = m.device_id
);

-- Printer alerts view
CREATE OR REPLACE VIEW vw_gold_printer_alerts AS
SELECT p.event_timestamp, p.device_id, p.model, c.color, c.remainingLevelPercent
FROM "medallion_poc"."silver_printers" p
JOIN "medallion_poc"."silver_printer_cartridges" c 
  ON p.device_id = c.device_id AND p.event_timestamp = c.event_timestamp
WHERE c.remainingLevelPercent <= 20;
```

## Glue Job Configuration

The Glue job is configured with Apache Iceberg support:

| Parameter | Value |
|-----------|-------|
| Glue Version | 4.0 (Spark 3.3, Python 3) |
| Worker Type | G.1X |
| Number of Workers | 2 |
| Datalake Format | Iceberg |
| Job Bookmarks | Enabled |

### Spark Configuration

```
spark.sql.extensions=org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions
spark.sql.catalog.glue_catalog=org.apache.iceberg.spark.SparkCatalog
spark.sql.catalog.glue_catalog.catalog-impl=org.apache.iceberg.aws.glue.GlueCatalog
spark.sql.catalog.glue_catalog.io-impl=org.apache.iceberg.aws.s3.S3FileIO
spark.sql.catalog.glue_catalog.warehouse=s3://<bucket>/silver/
```

## S3 Bucket Structure

```
s3://<bucket>/
├── config/
│   └── etl_rules.json      # Transformation metadata
├── scripts/
│   └── main.py             # Glue ETL script
├── bronze/                 # Raw data landing zone
├── silver/                 # Processed Iceberg tables
└── temp/                   # Glue temp files & Athena results
```

## Cleanup

To destroy all resources:

```powershell
cd terraform
terraform destroy -auto-approve
```

## License

MIT License

## Author

Data Engineering Team
