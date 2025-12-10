variable "workgroup_name" {
  description = "Athena Workgroup name"
  type        = string
}

variable "output_location" {
  description = "S3 URI for Athena query results"
  type        = string
}

variable "database_name" {
  description = "Glue/Athena database name (e.g., medallion_poc)"
  type        = string
}
