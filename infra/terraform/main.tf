locals {
  tags = {
    Project = var.project_name
  }
}

resource "aws_s3_bucket" "frontend" {
  bucket = "${var.project_name}-frontend"
  tags   = local.tags
}

resource "aws_s3_bucket_website_configuration" "frontend" {
  bucket = aws_s3_bucket.frontend.id
  index_document {
    suffix = "index.html"
  }
}
