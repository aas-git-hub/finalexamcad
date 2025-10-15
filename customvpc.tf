# Question-1

# You are a DevOps Engineer working for a company that wants to automate infrastructure deployment using Terraform. You have been tasked with developing a Terraform configuration to create the following AWS services:
# 1.	VPC with a CIDR block of 10.0.0.0/16
# 2.	Two Subnets (one public, one private)
# 3.	EC2 Instance in the public subnet with an SSH key pair
# 4.	Security Group to allow SSH (port 22) and HTTP (port 80)
# 5.	KMS Key to Encrypt S3 Bucket
# 6.	S3 Bucket for storing logs with encryption enabled
# 7.	DynamoDB Table for session storage
# Task Requirements
# Write a Terraform configuration that does the following:
# ✅ Create a VPC with CIDR 10.0.0.0/16
# ✅ Create a Public Subnet (10.0.1.0/24) and a Private Subnet (10.0.2.0/24)
# ✅ Attach an Internet Gateway to the VPC and route public subnet traffic to the internet
# ✅ Create a Security Group allowing SSH (22) and HTTP (80)
# ✅ Launch an EC2 instance in the public subnet
# ✅ Create a kMS Key name "S3-KMS" to be used for S3 Bucket Encryption
# ✅ Create an S3 bucket named "exam-logs-<random_id>" with server-side encryption
# ✅ Create a DynamoDB table with a SessionId as the primary key
# Note: All Your Code Need to Push to a Github Project.
# Capture Screenshot of each resource as answer

provider "aws" {
  region = "ca-central-1"
}

resource "random_id" "random_id" {
  byte_length = 4
}

# VPC
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "main-vpc"
  }
}

# Public Subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "ca-central-1a"

  tags = {
    Name = "public-subnet"
  }
}

# Private Subnet
resource "aws_subnet" "private" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "ca-central-1a"

  tags = {
    Name = "private-subnet"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-igw"
  }
}

# Public Route Table
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# Associate Route Table with Public Subnet
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Security Group allowing SSH and HTTP
resource "aws_security_group" "web_sg" {
  name        = "web-sg"
  description = "Allow SSH and HTTP traffic"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "web-sg"
  }
}

# EC2 Key Pair variable (replace your key pair name)
variable "key_name" {
  description = "SSH key pair name"
  type        = string
  default     = "metroc-aws-cadkp"
}

# EC2 Instance in Public Subnet
resource "aws_instance" "web" {
  ami                         = "ami-03814457ed908d8f6"
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.web_sg.id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  tags = {
    Name = "web-instance"
  }
}

# KMS Key for S3 Encryption
resource "aws_kms_key" "s3_kms" {
  description             = "KMS key for S3 bucket encryption"
  deletion_window_in_days = 10

  tags = {
    Name = "S3-KMS"
  }
}

# S3 Bucket with server-side KMS encryption
resource "aws_s3_bucket" "log_bucket" {
  bucket = "exam-logs-${random_id.random_id.hex}"
  acl    = "private"

  versioning {
    enabled = true
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm     = "aws:kms"
        kms_master_key_id = aws_kms_key.s3_kms.id
      }
    }
  }

  tags = {
    Name = "log-bucket"
  }
}

# DynamoDB Table for session storage
resource "aws_dynamodb_table" "session_table" {
  name         = "session-table"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "SessionId"

  attribute {
    name = "SessionId"
    type = "S"
  }

  tags = {
    Name = "session-table"
  }
}
