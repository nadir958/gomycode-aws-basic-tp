#!/usr/bin/env bash
set -e

REGION="${AWS_REGION:-eu-west-1}"
VPC_CIDR="10.0.0.0/16"
SUBNET_CIDR="10.0.1.0/24"
BUCKET_NAME="gomycode-tp-s3-$(date +%s)"
KEY_NAME="gomycode-tp-key"
MY_IP="$(curl -s https://checkip.amazonaws.com)/32"

echo "1. Creating VPC..."
VPC_ID=$(aws ec2 create-vpc --cidr-block "$VPC_CIDR" --region "$REGION" --query 'Vpc.VpcId' --output text)
aws ec2 modify-vpc-attribute --vpc-id "$VPC_ID" --enable-dns-hostnames '{"Value":true}' --region "$REGION"

echo "2. Creating Public Subnet..."
SUBNET_ID=$(aws ec2 create-subnet --vpc-id "$VPC_ID" --cidr-block "$SUBNET_CIDR" --region "$REGION" --query 'Subnet.SubnetId' --output text)
aws ec2 modify-subnet-attribute --subnet-id "$SUBNET_ID" --map-public-ip-on-launch --region "$REGION"

echo "3. Creating & Attaching Internet Gateway..."
IGW_ID=$(aws ec2 create-internet-gateway --region "$REGION" --query 'InternetGateway.InternetGatewayId' --output text)
aws ec2 attach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID" --region "$REGION"

echo "4. Configuring Route Table..."
RTB_ID=$(aws ec2 create-route-table --vpc-id "$VPC_ID" --region "$REGION" --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id "$RTB_ID" --destination-cidr-block 0.0.0.0/0 --gateway-id "$IGW_ID" --region "$REGION"
aws ec2 associate-route-table --subnet-id "$SUBNET_ID" --route-table-id "$RTB_ID" --region "$REGION"

echo "5. Creating Security Group (SSH from $MY_IP)..."
SG_ID=$(aws ec2 create-security-group --group-name "gomycode-ec2-sg" --description "Allow SSH" --vpc-id "$VPC_ID" --region "$REGION" --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" --protocol tcp --port 22 --cidr "$MY_IP" --region "$REGION"

echo "6. Creating IAM Role & Instance Profile for EC2 -> S3..."
aws iam create-role --role-name EC2S3AccessRole --assume-role-policy-document file://iam/ec2-s3-trust-policy.json
aws iam put-role-policy --role-name EC2S3AccessRole --policy-name EC2S3Policy --policy-document file://iam/ec2-s3-policy.json
aws iam create-instance-profile --instance-profile-name EC2S3InstanceProfile
aws iam add-role-to-instance-profile --instance-profile-name EC2S3InstanceProfile --role-name EC2S3AccessRole
sleep 10

echo "7. Creating S3 Bucket: $BUCKET_NAME..."
aws s3 mb "s3://${BUCKET_NAME}" --region "$REGION"

echo "8. Launching EC2 Instance..."
AMI_ID=$(aws ssm get-parameters --names /aws/service/ami-amazon-linux-latest/amzn2-ami-hvm-x86_64-gp2 --region "$REGION" --query 'Parameters[0].Value' --output text)
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type t2.micro \
  --key-name "$KEY_NAME" \
  --security-group-ids "$SG_ID" \
  --subnet-id "$SUBNET_ID" \
  --iam-instance-profile Name=EC2S3InstanceProfile \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' --output text)

echo "Done! VPC=$VPC_ID, Subnet=$SUBNET_ID, SG=$SG_ID, Bucket=$BUCKET_NAME, Instance=$INSTANCE_ID"
