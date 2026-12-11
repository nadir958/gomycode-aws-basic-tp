#!/usr/bin/env bash
set -e

# Commands to run inside the EC2 instance (via SSH) using the attached IAM Role
# No `aws configure` is needed.

# 1. List S3 buckets to confirm IAM Role credentials work
aws s3 ls

# 2. Create a test file
echo "Test data for S3" > mytestfile.txt

# 3. Upload the file to the S3 bucket (replace with your bucket name)
BUCKET_NAME="${1:-my-gomycode-tp-bucket}"
aws s3 cp mytestfile.txt "s3://${BUCKET_NAME}/"

# 4. List bucket contents to verify upload
aws s3 ls "s3://${BUCKET_NAME}/"

# 5. Download the file back to verify read access
aws s3 cp "s3://${BUCKET_NAME}/mytestfile.txt" downloaded_file.txt
cat downloaded_file.txt
