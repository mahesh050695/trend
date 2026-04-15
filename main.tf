provider "aws" {
  region = "ap-south-1"
}

# 🔍 Fetch latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# Get default VPC
data "aws_vpc" "default" {
  default = true
}

# Get subnets from default VPC
data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# Use existing Security Group
data "aws_security_group" "jenkins_sg" {
  filter {
    name   = "group-name"
    values = ["jenkins-sg"]
  }
  vpc_id = data.aws_vpc.default.id
}

# EC2 Instance
resource "aws_instance" "jenkins_server" {
  ami           = data.aws_ami.amazon_linux.id
  instance_type = "t3.medium"
  key_name      = "Task" # Ensure this key exists in your AWS Console [cite: 2]

  subnet_id = data.aws_subnets.default.ids[0]

  vpc_security_group_ids = [data.aws_security_group.jenkins_sg.id]

  # Increase disk space to avoid "Failed writing data to disk" errors
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOF
#!/bin/bash
set -ex  # Exit on error and log commands

# Update and install basic tools
dnf update -y
dnf install -y wget curl

# Install Java 21 (Corretto) [cite: 2]
dnf install -y java-21-amazon-corretto

# Install Jenkins with the correct 2023 GPG key [cite: 2]
wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
dnf install -y jenkins
systemctl enable jenkins
systemctl start jenkins

# Install Docker and fix permissions 
dnf install -y docker
systemctl enable docker
systemctl start docker
usermod -aG docker ec2-user
usermod -aG docker jenkins

# Install kubectl 
curl -o /usr/local/bin/kubectl https://s3.us-west-2.amazonaws.com/amazon-eks/1.28.3/2023-11-14/bin/linux/amd64/kubectl
chmod +x /usr/local/bin/kubectl

# Install eksctl [cite: 4]
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz" | tar xz -C /tmp
mv /tmp/eksctl /usr/local/bin

EOF

  tags = {
    Name = "Jenkins-Server"
  }
}

# Output Public IP
output "jenkins_public_ip" {
  value = aws_instance.jenkins_server.public_ip
}