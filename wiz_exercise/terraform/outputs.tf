output "vpc_id" {
  value = aws_vpc.wiz.id
}

output "public_subnet_ids" {
  value = [for s in aws_subnet.public : s.id]
}

output "private_subnet_ids" {
  value = [for s in aws_subnet.private : s.id]
}

output "eks_nodes_sg_id" {
  value = aws_security_group.eks_nodes.id
}

output "mongo_sg_id" {
  value = aws_security_group.mongo.id
}

output "mongo_public_ip" {
  value = aws_instance.mongo.public_ip
}

output "mongo_public_dns" {
  value = aws_instance.mongo.public_dns
}