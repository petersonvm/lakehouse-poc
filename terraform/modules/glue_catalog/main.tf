resource "aws_glue_catalog_database" "this" {
  name = var.database_name
}

// Removed Crawler: Iceberg tables update the Glue Catalog via the job

output "database_name" {
  value = aws_glue_catalog_database.this.name
}
