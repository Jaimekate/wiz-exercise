data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "wiz" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "wiz-vpc"
  }
}

resource "aws_internet_gateway" "wiz" {
  vpc_id = aws_vpc.wiz.id

  tags = {
    Name = "wiz-igw"
  }
}

# Public subnets (2 AZs)
resource "aws_subnet" "public" {
  count                   = 2
  vpc_id                  = aws_vpc.wiz.id
  cidr_block              = cidrsubnet(aws_vpc.wiz.cidr_block, 8, count.index + 1)
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "wiz-public-${count.index + 1}"
  }
}

# Private subnets (2 AZs)
resource "aws_subnet" "private" {
  count             = 2
  vpc_id            = aws_vpc.wiz.id
  cidr_block        = cidrsubnet(aws_vpc.wiz.cidr_block, 8, count.index + 101)
  availability_zone = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "wiz-private-${count.index + 1}"
  }
}

# Public route table -> Internet Gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.wiz.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.wiz.id
  }

  tags = {
    Name = "wiz-rt-public"
  }
}

resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# NAT Gateway for private subnets (costs money while it exists)
resource "aws_eip" "nat" {
  domain = "vpc"
  tags = {
    Name = "wiz-nat-eip"
  }
}

resource "aws_nat_gateway" "wiz" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "wiz-nat"
  }

  depends_on = [aws_internet_gateway.wiz]
}

# Private route table -> NAT Gateway
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.wiz.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.wiz.id
  }

  tags = {
    Name = "wiz-rt-private"
  }
}

resource "aws_route_table_association" "private" {
  count          = 2
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}