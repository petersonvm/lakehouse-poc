resource "aws_glue_job" "this" {
  name     = var.job_name
  role_arn = var.role_arn

  command {
    name            = "glueetl"
    script_location = var.script_s3_path
    python_version  = "3"
  }

  glue_version   = "4.0"
  worker_type    = "G.1X"
  number_of_workers = 2

  default_arguments = merge(
    {
      "--TempDir"             = var.temp_s3_path
      "--job-bookmark-option" = "job-bookmark-enable"
      "--enable-glue-datacatalog" = "true"
      "--config_s3_path"      = var.config_s3_path
      "--datalake-formats"    = "iceberg"
      "--conf"                = "spark.sql.extensions=org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions --conf spark.sql.catalog.glue_catalog=org.apache.iceberg.spark.SparkCatalog --conf spark.sql.catalog.glue_catalog.warehouse=${var.iceberg_warehouse_path} --conf spark.sql.catalog.glue_catalog.catalog-impl=org.apache.iceberg.aws.glue.GlueCatalog --conf spark.sql.catalog.glue_catalog.io-impl=org.apache.iceberg.aws.s3.S3FileIO"
    },
    var.extra_default_arguments
  )

  execution_property {
    max_concurrent_runs = 1
  }
}

output "job_name" {
  value = aws_glue_job.this.name
}
