locals {
  bucket_name = "${var.bucket_base_name}-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "aws_s3_bucket" "this" {
  bucket = local.bucket_name
}

resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Ensure prefixes exist by creating zero-length objects with trailing slash
resource "aws_s3_object" "prefix_config" {
  bucket  = aws_s3_bucket.this.id
  key     = "config/"
  content = ""
}

resource "aws_s3_object" "prefix_scripts" {
  bucket  = aws_s3_bucket.this.id
  key     = "scripts/"
  content = ""
}

resource "aws_s3_object" "prefix_bronze" {
  bucket  = aws_s3_bucket.this.id
  key     = "bronze/"
  content = ""
}

resource "aws_s3_object" "prefix_silver" {
  bucket  = aws_s3_bucket.this.id
  key     = "silver/"
  content = ""
}

resource "aws_s3_object" "prefix_temp" {
  bucket  = aws_s3_bucket.this.id
  key     = "temp/"
  content = ""
}

# Upload local artifacts
resource "aws_s3_object" "etl_rules" {
  bucket = aws_s3_bucket.this.id
  key    = "config/etl_rules.json"
  source = var.etl_rules_src_path
  etag   = filemd5(var.etl_rules_src_path)
}

resource "aws_s3_object" "glue_script" {
  bucket = aws_s3_bucket.this.id
  key    = "scripts/main.py"
  source = var.glue_script_src_path
  etag   = filemd5(var.glue_script_src_path)
  content_type = "text/x-python"
}

output "bucket_name" {
  value = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}

output "scripts_main_py_s3_path" {
  value = "s3://${aws_s3_bucket.this.bucket}/scripts/main.py"
}

output "temp_prefix_s3_uri" {
  value = "s3://${aws_s3_bucket.this.bucket}/temp/"
}

output "silver_prefix_s3_uri" {
  value = "s3://${aws_s3_bucket.this.bucket}/silver/"
}
