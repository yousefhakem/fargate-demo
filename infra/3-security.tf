# Security groups = stateful firewalls attached to a resource.
# Two layers: the internet can reach the load balancer, and ONLY the
# load balancer can reach the containers.

resource "aws_security_group" "alb" {
  name        = "${var.project}-alb"
  description = "Internet to load balancer"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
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

resource "aws_security_group" "tasks" {
  name        = "${var.project}-tasks"
  description = "Load balancer to containers"
  vpc_id      = aws_vpc.main.id

  # The source is the ALB's security group, not an IP range. Even though
  # the tasks have public IPs, nothing on the internet can connect to them.
  ingress {
    description     = "App port, from the ALB only"
    from_port       = var.container_port
    to_port         = var.container_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  # Outbound is open so the task can pull its image from ECR and
  # send logs to CloudWatch.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
