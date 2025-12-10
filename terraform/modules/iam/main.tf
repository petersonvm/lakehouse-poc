resource "aws_iam_role" "glue_role" {
  name = "GlueServiceRole-MedallionPOC"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Principal = { Service = "glue.amazonaws.com" },
        Action   = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_managed" {
  role       = aws_iam_role.glue_role.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSGlueServiceRole"
}

data "aws_partition" "current" {}

resource "aws_iam_policy" "s3_access" {
  name        = "GlueS3Access-MedallionPOC"
  description = "Allow Glue job read/write to specific bucket"
  policy      = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid      = "BucketLevel",
        Effect   = "Allow",
        Action   = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ],
        Resource = var.bucket_arn
      },
      {
        Sid      = "ObjectLevel",
        Effect   = "Allow",
        Action   = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucketMultipartUploads",
          "s3:AbortMultipartUpload"
        ],
        Resource = "${var.bucket_arn}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "s3_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = aws_iam_policy.s3_access.arn
}

output "glue_role_arn" {
  value = aws_iam_role.glue_role.arn
}

output "glue_role_name" {
  value = aws_iam_role.glue_role.name
}
