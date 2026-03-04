# --- EKS Cluster ---
resource "aws_eks_cluster" "wiz" {
  name     = "wiz-eks"
  role_arn = aws_iam_role.eks_cluster_role.arn

  vpc_config {
    subnet_ids              = aws_subnet.private[*].id
    endpoint_public_access  = true
    endpoint_private_access = false

    # optional: restrict API access later; for now keep it simple so your laptop can reach it
  }

  depends_on = [
    aws_iam_role_policy_attachment.eks_cluster_AmazonEKSClusterPolicy
  ]
}

# --- IAM for Node Group ---
data "aws_iam_policy_document" "eks_nodes_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_nodes_role" {
  name               = "wiz-eks-nodes-role"
  assume_role_policy = data.aws_iam_policy_document.eks_nodes_assume_role.json
}

resource "aws_iam_role_policy_attachment" "eks_nodes_AmazonEKSWorkerNodePolicy" {
  role       = aws_iam_role.eks_nodes_role.name
  policy_arn  = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "eks_nodes_AmazonEC2ContainerRegistryReadOnly" {
  role       = aws_iam_role.eks_nodes_role.name
  policy_arn  = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "eks_nodes_AmazonEKS_CNI_Policy" {
  role       = aws_iam_role.eks_nodes_role.name
  policy_arn  = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
}

# --- EKS Managed Node Group ---
resource "aws_eks_node_group" "wiz" {
  cluster_name    = aws_eks_cluster.wiz.name
  node_group_name = "wiz-ng"
  node_role_arn   = aws_iam_role.eks_nodes_role.arn
  subnet_ids      = aws_subnet.private[*].id

  scaling_config {
    desired_size = 1
    max_size     = 1
    min_size     = 1
  }

  instance_types = ["t3.small"]  # cheapest-ish that runs comfortably
  capacity_type  = "ON_DEMAND"

  remote_access {
    # Optional. We can omit SSH to nodes to keep it simple/cost-safe.
    # Leaving out by default.
  }

  # Attach your existing nodes SG to the node ENIs
  # In managed nodegroups, additional SGs are set via launch template.
  # To keep minimal: rely on the cluster security group + default.
  # We'll keep your mongo SG rule referencing eks_nodes SG for later,
  # and we can revisit node SG attachment after nodes exist.
  depends_on = [
    aws_iam_role_policy_attachment.eks_nodes_AmazonEKSWorkerNodePolicy,
    aws_iam_role_policy_attachment.eks_nodes_AmazonEC2ContainerRegistryReadOnly,
    aws_iam_role_policy_attachment.eks_nodes_AmazonEKS_CNI_Policy
  ]
}

output "eks_cluster_name" {
  value = aws_eks_cluster.wiz.name
}