resource "aws_athena_workgroup" "this" {
  name = var.workgroup_name

  configuration {
    result_configuration {
      output_location = var.output_location
    }
    enforce_workgroup_configuration = true
  }
}

# Named Query 1: vw_gold_notebook_health
resource "aws_athena_named_query" "vw_gold_notebook_health" {
  name        = "vw_gold_notebook_health"
  database    = var.database_name
  workgroup   = aws_athena_workgroup.this.name
  description = "Create or replace view for notebook health"
  query       = <<SQL
CREATE OR REPLACE VIEW vw_gold_notebook_health AS
SELECT m.event_timestamp, m.device_id, m.ram_bytes_total, s.model, s.os_name, s.cpu_model, s.secure_boot_status
FROM "${var.database_name}"."silver_notebook_metrics" m
JOIN "${var.database_name}"."silver_notebook_specs" s ON m.device_id = s.device_id
WHERE s.event_timestamp = (
  SELECT MAX(event_timestamp)
  FROM "${var.database_name}"."silver_notebook_specs" s2
  WHERE s2.device_id = m.device_id
);
SQL
}

# Named Query 2: vw_gold_printer_alerts
resource "aws_athena_named_query" "vw_gold_printer_alerts" {
  name        = "vw_gold_printer_alerts"
  database    = var.database_name
  workgroup   = aws_athena_workgroup.this.name
  description = "Create or replace view for printer alerts"
  query       = <<SQL
CREATE OR REPLACE VIEW vw_gold_printer_alerts AS
SELECT p.event_timestamp, p.device_id, p.model, c.color, c.remainingLevelPercent
FROM "${var.database_name}"."silver_printers" p
JOIN "${var.database_name}"."silver_printer_cartridges" c ON p.device_id = c.device_id AND p.event_timestamp = c.event_timestamp
WHERE c.remainingLevelPercent <= 20;
SQL
}

output "workgroup_name" {
  value = aws_athena_workgroup.this.name
}

output "vw_gold_notebook_health_id" {
  value = aws_athena_named_query.vw_gold_notebook_health.id
}

output "vw_gold_printer_alerts_id" {
  value = aws_athena_named_query.vw_gold_printer_alerts.id
}
