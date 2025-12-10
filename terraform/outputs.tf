output "bucket_name" {
  description = "Name of the created S3 bucket"
  value       = module.storage.bucket_name
}

output "glue_job_name" {
  description = "Glue Job name"
  value       = module.glue_job.job_name
}

output "athena_workgroup" {
  description = "Athena Workgroup name"
  value       = module.athena.workgroup_name
}

output "vw_gold_notebook_health_id" {
  description = "Named Query ID for vw_gold_notebook_health"
  value       = module.athena.vw_gold_notebook_health_id
}

output "vw_gold_printer_alerts_id" {
  description = "Named Query ID for vw_gold_printer_alerts"
  value       = module.athena.vw_gold_printer_alerts_id
}

output "athena_policy_arn" {
  description = "IAM policy ARN for Athena access (attach to your user/role)"
  value       = aws_iam_policy.athena_access.arn
}
