variable "job_name" {
  description = "Name of the Glue Job"
  type        = string
}

variable "role_arn" {
  description = "IAM role ARN for the Glue Job"
  type        = string
}

variable "script_s3_path" {
  description = "S3 URI to the Glue script (main.py)"
  type        = string
}

variable "temp_s3_path" {
  description = "S3 URI to the Glue temp directory"
  type        = string
}

variable "config_s3_path" {
  description = "S3 URI to the ETL rules JSON used by the job"
  type        = string
}

variable "extra_default_arguments" {
  description = "Additional default arguments for the Glue job"
  type        = map(string)
  default     = {}
}

variable "iceberg_warehouse_path" {
  description = "S3 URI for Iceberg warehouse (typically silver zone)"
  type        = string
}
