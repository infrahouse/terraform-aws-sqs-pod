resource "aws_security_group" "consumer" {
  vpc_id      = data.aws_subnet.selected.vpc_id
  name_prefix = "${var.service_name}-consumer-"
  description = "Manage consumer traffic"
  tags = merge(
    {
      Name : "consumer"
    },
    local.default_module_tags
  )
}

# Within the VPC, every ICMP type is allowed, for troubleshooting.
resource "aws_vpc_security_group_ingress_rule" "icmp_vpc" {
  description       = "Allow all ICMP traffic from the VPC"
  security_group_id = aws_security_group.consumer.id
  from_port         = -1
  to_port           = -1
  ip_protocol       = "icmp"
  cidr_ipv4         = data.aws_vpc.selected.cidr_block
  tags = merge(
    {
      Name = "ICMP traffic from VPC"
    },
    local.default_module_tags
  )
}

# The rule that allowed every ICMP type from 0.0.0.0/0 becomes the VPC rule: an in-place update, not a replacement.
moved {
  from = aws_vpc_security_group_ingress_rule.icmp
  to   = aws_vpc_security_group_ingress_rule.icmp_vpc
}

# From the internet, only the ICMP types that path MTU discovery, ping and traceroute need.
# For ICMP, from_port is the ICMP type and to_port the ICMP code: -1 is every code of that type.
resource "aws_vpc_security_group_ingress_rule" "icmp_internet" {
  for_each          = local.icmp_internet_types
  description       = "Allow ICMP ${each.key} (type ${each.value}) from the internet"
  security_group_id = aws_security_group.consumer.id
  from_port         = each.value
  to_port           = -1
  ip_protocol       = "icmp"
  cidr_ipv4         = "0.0.0.0/0"
  tags = merge(
    {
      Name = "ICMP ${each.key}"
    },
    local.default_module_tags
  )
}

resource "aws_vpc_security_group_egress_rule" "default" {
  description       = "Allow all traffic"
  security_group_id = aws_security_group.consumer.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
  tags = merge(
    {
      Name = "Outgoing traffic"
    },
    local.default_module_tags
  )
}
