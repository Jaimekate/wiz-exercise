# Find an official Ubuntu 20.04 (focal) AMI in us-east-1
data "aws_ami" "ubuntu_20_04" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_key_pair" "mongo" {
  key_name   = "wiz-mongo-key"
  public_key = file("${path.module}/wiz-mongo-key.pub")
}

# Trust policy: allow EC2 to assume this role
data "aws_iam_policy_document" "mongo_ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# Overly permissive role for the Mongo VM (intentionally insecure)
resource "aws_iam_role" "mongo_ec2_role" {
  name               = "wiz-mongo-ec2-role"
  assume_role_policy = data.aws_iam_policy_document.mongo_ec2_assume_role.json
}

# Attach a very permissive policy (for the exercise)
resource "aws_iam_role_policy_attachment" "mongo_ec2_admin" {
  role       = aws_iam_role.mongo_ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

# Instance profile: what EC2 actually attaches
resource "aws_iam_instance_profile" "mongo" {
  name = "wiz-mongo-instance-profile"
  role = aws_iam_role.mongo_ec2_role.name
}

resource "aws_instance" "mongo" {
  ami                    = data.aws_ami.ubuntu_20_04.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.mongo.id]
  key_name               = aws_key_pair.mongo.key_name

  iam_instance_profile = aws_iam_instance_profile.mongo.name

  # Give it a public IP (it will anyway because subnet is map_public_ip_on_launch=true)
  associate_public_ip_address = true

  tags = {
    Name = "wiz-mongo-vm"
  }
}