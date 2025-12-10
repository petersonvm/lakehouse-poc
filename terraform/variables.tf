variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "bucket_base_name" {
  description = "Base name for the S3 bucket; uniqueness enforced per account/region"
  type        = string
}
