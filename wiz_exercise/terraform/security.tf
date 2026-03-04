
resource "aws_security_group" "eks_nodes" {
  name        = "wiz-eks-nodes-sg"
  description = "Security group for EKS worker nodes"
  vpc_id      = aws_vpc.wiz.id

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "wiz-eks-nodes-sg"
  }
}

# SG for MongoDB EC2 instance
resource "aws_security_group" "mongo" {
  name        = "wiz-mongo-sg"
  description = "MongoDB SG: SSH public, Mongo restricted to EKS"
  vpc_id      = aws_vpc.wiz.id

  # SSH exposed to the public internet (required insecure config)
  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # MongoDB restricted to Kubernetes network (EKS nodes SG)
  ingress {
    description     = "MongoDB from EKS worker nodes only"
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = [aws_security_group.eks_nodes.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "wiz-mongo-sg"
  }
}