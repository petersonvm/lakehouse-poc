# Optional: IAM policy for Athena access
# Attach this policy to your IAM user/role to enable named query creation

resource "aws_iam_policy" "athena_access" {
  name        = "MedallionAthenaAccess"
  description = "Allow Athena operations for medallion-wg workgroup and database"
  policy      = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid      = "AthenaQueryOperations",
        Effect   = "Allow",
        Action   = [
          "athena:CreateNamedQuery",
          "athena:GetNamedQuery",
          "athena:ListNamedQueries",
          "athena:DeleteNamedQuery",
          "athena:StartQueryExecution",
          "athena:GetQueryExecution",
          "athena:GetQueryResults",
          "athena:StopQueryExecution",
          "athena:GetWorkGroup"
        ],
        Resource = [
          "arn:aws:athena:${var.aws_region}:${data.aws_caller_identity.current.account_id}:workgroup/${module.athena.workgroup_name}"
        ]
      },
      {
        Sid      = "GlueCatalogAccess",
        Effect   = "Allow",
        Action   = [
          "glue:GetDatabase",
          "glue:GetTable",
          "glue:GetPartitions",
          "glue:GetDatabases",
          "glue:GetTables"
        ],
        Resource = [
          "arn:aws:glue:${var.aws_region}:${data.aws_caller_identity.current.account_id}:catalog",
          "arn:aws:glue:${var.aws_region}:${data.aws_caller_identity.current.account_id}:database/${module.glue_catalog.database_name}",
          "arn:aws:glue:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${module.glue_catalog.database_name}/*"
        ]
      },
      {
        Sid      = "S3AthenaResults",
        Effect   = "Allow",
        Action   = [
          "s3:GetBucketLocation",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:PutObject"
        ],
        Resource = [
          module.storage.bucket_arn,
          "${module.storage.bucket_arn}/*"
        ]
      }
    ]
  })
}

data "aws_caller_identity" "current" {}
