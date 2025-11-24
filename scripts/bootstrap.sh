#!/usr/bin/env bash
set -euo pipefail

# S3 + DynamoDB Backend Bootstrap Script for Terraform State
# Usage: ./scripts/bootstrap.sh <region>

AWS_REGION="${1:-us-east-1}"

echo "==> Fetching AWS Account ID..."
ACCOUNT_ID=$(aws sts get-caller-identity --query "Account" --output text)
if [ -z "$ACCOUNT_ID" ]; then
    echo "ERROR: Unable to get AWS Account ID. Check your AWS credentials."
    exit 1
fi

BUCKET_NAME="tfstate-${ACCOUNT_ID}-${AWS_REGION}"
DYNAMODB_TABLE="terraform-state-lock"

echo "==> Setting up Terraform state backend resources:"
echo "    Account ID:     ${ACCOUNT_ID}"
echo "    Region:         ${AWS_REGION}"
echo "    S3 Bucket:      ${BUCKET_NAME}"
echo "    DynamoDB Table: ${DYNAMODB_TABLE}"

# 1. Create S3 Bucket
if aws s3api head-bucket --bucket "${BUCKET_NAME}" 2>/dev/null; then
    echo "==> S3 Bucket ${BUCKET_NAME} already exists."
else
    echo "==> Creating S3 Bucket ${BUCKET_NAME}..."
    if [ "${AWS_REGION}" = "us-east-1" ]; then
        aws s3api create-bucket \
            --bucket "${BUCKET_NAME}" \
            --region "${AWS_REGION}"
    else
        aws s3api create-bucket \
            --bucket "${BUCKET_NAME}" \
            --region "${AWS_REGION}" \
            --create-bucket-configuration LocationConstraint="${AWS_REGION}"
    fi

    echo "==> Enabling versioning on ${BUCKET_NAME}..."
    aws s3api put-bucket-versioning \
        --bucket "${BUCKET_NAME}" \
        --versioning-configuration Status=Enabled

    echo "==> Enabling server-side encryption on ${BUCKET_NAME}..."
    aws s3api put-bucket-encryption \
        --bucket "${BUCKET_NAME}" \
        --server-side-encryption-configuration '{
            "Rules": [{
                "ApplyServerSideEncryptionByDefault": {
                    "SSEAlgorithm": "AES256"
                }
            }]
        }'

    echo "==> Blocking public access on ${BUCKET_NAME}..."
    aws s3api put-public-access-block \
        --bucket "${BUCKET_NAME}" \
        --public-access-block-configuration '{
            "BlockPublicAcls": true,
            "IgnorePublicAcls": true,
            "BlockPublicPolicy": true,
            "RestrictPublicBuckets": true
        }'
fi

# 2. Create DynamoDB Table
if aws dynamodb describe-table --table-name "${DYNAMODB_TABLE}" --region "${AWS_REGION}" 2>/dev/null; then
    echo "==> DynamoDB Table ${DYNAMODB_TABLE} already exists."
else
    echo "==> Creating DynamoDB Table ${DYNAMODB_TABLE}..."
    aws dynamodb create-table \
        --table-name "${DYNAMODB_TABLE}" \
        --attribute-definitions AttributeName=LockID,AttributeType=S \
        --key-schema AttributeName=LockID,KeyType=HASH \
        --billing-mode PAY_PER_REQUEST \
        --region "${AWS_REGION}"

    echo "==> Waiting for DynamoDB table to become ACTIVE..."
    aws dynamodb wait table-exists --table-name "${DYNAMODB_TABLE}" --region "${AWS_REGION}"
fi

echo ""
echo "=================================================================="
echo "Backend resources ready!"
echo "S3 Bucket:      ${BUCKET_NAME}"
echo "DynamoDB Table: ${DYNAMODB_TABLE}"
echo "Region:         ${AWS_REGION}"
echo "=================================================================="
