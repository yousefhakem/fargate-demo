# Application Load Balancer: the single public entry point.
# listener (port 80) -> target group -> healthy tasks

resource "aws_lb" "main" {
  name               = var.project
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id
}

resource "aws_lb_target_group" "app" {
  name     = var.project
  port     = var.container_port
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  # Fargate tasks have no EC2 instance, each task gets its own network
  # interface, so targets are registered by IP address.
  target_type = "ip"

  # How long the ALB keeps sending in-flight requests to a task that is
  # being removed. Default is 300s; 15s keeps deploys fast for a demo.
  deregistration_delay = 15

  health_check {
    path                = "/health"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  # Production: add a 443 listener with an ACM certificate and make
  # this one redirect to HTTPS. Needs a domain, so it is skipped here.
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
