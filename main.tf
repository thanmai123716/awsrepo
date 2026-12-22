terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.75.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.16.0"
    }
  }
}
provider "aws" {
  access_key = var.access_key
  secret_key = var.secret_key
  region     = var.region
}
 
resource "tls_private_key" "mykey" {
  algorithm = "RSA"
  rsa_bits  = 4096
}
 
resource "aws_key_pair" "generated_key" {
  key_name   = "thanmai-windows-key"
  public_key = tls_private_key.mykey.public_key_openssh
}
 
resource "local_file" "private_key" {
  content         = tls_private_key.mykey.private_key_pem
  filename        = "${path.module}/terraform-windows.pem"
  file_permission = "0400"
}
 
data "aws_ami" "windows" {
  most_recent = true
  owners      = ["amazon"]
 
  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
  }
}
 
resource "aws_security_group" "rdp_sg" {
  name        = "allow-rdp"
  description = "Allow RDP"
 
  ingress {
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
 
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
 
resource "aws_instance" "windows_server" {
  ami                    = data.aws_ami.windows.id
  instance_type          = "t3.micro"
  key_name               = aws_key_pair.generated_key.key_name
  vpc_security_group_ids = [aws_security_group.rdp_sg.id]
  get_password_data      = true
 
  tags = {
    Name = "thanmai-Windows-Server"
  }
}
 
output "instance_public_ip" {
  value = aws_instance.windows_server.public_ip
}
 
output "instance_id" {
  value = aws_instance.windows_server.id
}

resource "aws_iam_role" "ec2_role" {
  name = "thanmairole"
 
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
    }]
  })
}
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "thanmairole"
  role = aws_iam_role.ec2_role.name
}
 
 

 
 
 