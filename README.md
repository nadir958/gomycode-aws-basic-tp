# Basic AWS Infrastructure Setup with EC2 and S3 Interaction

Mes fichiers, notes et captures d'écran pour le TP AWS (`eu-north-1`).

## Structure
- `iam/ec2-s3-trust-policy.json` : Trust policy pour autoriser EC2 à assumer le rôle IAM
- `iam/ec2-s3-policy.json` : Permissions S3 (`s3:ListBucket`, `s3:GetObject`, `s3:PutObject`)
- `scripts/setup-aws-infra.sh` : Script AWS CLI pour reproduire l'infrastructure
- `scripts/ec2-s3-test.sh` : Commandes exécutées en SSH depuis l'instance EC2 pour tester l'accès S3
- `screenshots/` : Captures d'écran de l'exécution sur AWS

---

## 1. VPC & Réseau (`eu-north-1`)
- **VPC** : `gomycode-tp-vpc` (`vpc-018e727008f1d7841`, CIDR `10.0.0.0/16`)
- **Public Subnet** : `gomycode-tp-public-subnet` (`subnet-04ca59427f0989100`, CIDR `10.0.1.0/24`, auto-assign public IP activé)
- **Internet Gateway** : `gomycode-tp-igw` (`igw-0af8b243bc3ae0fdf`) attaché au VPC
- **Route Table** : `gomycode-tp-public-rt` (`rtb-01cd15f13cc0d6d89`, route `0.0.0.0/0 -> igw-0af8b243bc3ae0fdf`, associée au subnet public)

![VPC & Route Table](screenshots/01-vpc-route-table.png)

## 2. Security Group & IAM Role
- **Security Group** : `gomycode-ec2-sg` (`sg-0b51a0adf937da8b3`) autorisant SSH (port `22`)
- **IAM Role** : `EC2S3AccessRole` (`arn:aws:iam::233207006253:role/EC2S3AccessRole`) avec la policy `AmazonS3FullAccess`

![IAM Role](screenshots/02-iam-role.png)

## 3. Déploiement EC2 & Interaction S3
- **Instance EC2** : `gomycode-tp-ec2` (`i-02105dfbd707877b0`, `t3.micro`, Amazon Linux 2023) dans `gomycode-tp-public-subnet` avec `gomycode-ec2-sg` et `EC2S3AccessRole`
- **Bucket S3** : `gomycode-tp-s3-nadir-2026` (`eu-north-1`)
- Commandes exécutées depuis l'instance EC2 (sans `aws configure`) :
```bash
aws s3 ls
echo "Test data for S3" > mytestfile.txt
aws s3 cp mytestfile.txt s3://gomycode-tp-s3-nadir-2026/
aws s3 ls s3://gomycode-tp-s3-nadir-2026/
aws s3 cp s3://gomycode-tp-s3-nadir-2026/mytestfile.txt downloaded_file.txt && cat downloaded_file.txt
```

![EC2 S3 CLI](screenshots/03-ec2-s3-cli.png)

## 4. CloudWatch Monitoring
- **CloudWatch > Metrics > EC2 > Per-Instance Metrics** pour `i-02105dfbd707877b0` (`CPUUtilization`, `NetworkIn`, `NetworkOut`) :

![CloudWatch Metrics](screenshots/04-cloudwatch-metrics.png)
