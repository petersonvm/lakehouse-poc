variable "bucket_base_name" {
  description = "Base name for the S3 bucket"
  type        = string
}

variable "etl_rules_src_path" {
  description = "Local path to etl_rules.json"
  type        = string
}

variable "glue_script_src_path" {
  description = "Local path to Glue script main.py"
  type        = string
}

variable "aws_region" {
  description = "AWS region for name uniqueness"
  type        = string
  default     = "us-east-1"
}
