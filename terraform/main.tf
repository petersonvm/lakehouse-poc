terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# S3 storage module
module "storage" {
  source             = "./modules/s3"
  bucket_base_name   = var.bucket_base_name
  etl_rules_src_path = "${path.root}/../src/etl_rules.json"
  glue_script_src_path = "${path.root}/../src/main.py"
  aws_region         = var.aws_region
}

# IAM role for Glue
module "iam" {
  source       = "./modules/iam"
  bucket_arn   = module.storage.bucket_arn
  bucket_name  = module.storage.bucket_name
}

# Glue Job
module "glue_job" {
  source            = "./modules/glue_job"
  job_name          = "Medallion-Polyglot-Ingestor"
  role_arn          = module.iam.glue_role_arn
  script_s3_path    = module.storage.scripts_main_py_s3_path
  temp_s3_path      = module.storage.temp_prefix_s3_uri
  config_s3_path    = "s3://${module.storage.bucket_name}/config/etl_rules.json"
  iceberg_warehouse_path = module.storage.silver_prefix_s3_uri
  depends_on = [module.glue_catalog]
}

# Athena Workgroup and Named Queries
module "athena" {
  source            = "./modules/athena"
  workgroup_name    = "medallion-wg"
  output_location   = "s3://${module.storage.bucket_name}/temp/"
  database_name     = module.glue_catalog.database_name
}

# Glue Catalog (Database only for Iceberg)
module "glue_catalog" {
  source           = "./modules/glue_catalog"
  database_name    = "medallion_poc"
}
