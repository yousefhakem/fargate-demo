# fargate-demo

A small containerized service deployed to AWS ECS Fargate, with all infrastructure in Terraform and deployments through GitHub Actions.

```
git push ──> GitHub Actions ──(OIDC)──> AWS
               test > build > push > deploy

internet ──> ALB ──> target group ──> 2 Fargate tasks (2 AZs) <── ECR
                                       └──> CloudWatch logs + alarms ──> SNS
```

## What is in here

| Path | What |
|---|---|
| `app/` | Minimal Node.js HTTP service with a health endpoint, JSON logs and graceful shutdown |
| `Dockerfile` | Alpine-based image, non-root user, commit SHA baked in |
| `infra/` | Terraform: VPC, security groups, ALB, ECR, ECS Fargate service, autoscaling, IAM, CloudWatch alarms |
| `.github/workflows/deploy.yml` | Test, build, push to ECR, rolling deploy to ECS, verify |

## Design decisions

- **No stored AWS credentials.** GitHub Actions assumes an IAM role through OIDC. The role's trust policy accepts only this repository's `main` branch, and its permissions are limited to one ECR repository and one ECS service.
- **Zero-downtime deploys with automatic rollback.** New tasks must pass load balancer health checks before old ones are stopped, and the ECS deployment circuit breaker rolls back a release that never becomes healthy. The pipeline then verifies the running task definition is the one it deployed, because a rolled-back service also reports as stable.
- **Images are tagged with the commit SHA**, and the app reports that SHA, so it is always clear what is running.
- **Terraform owns infrastructure, the pipeline owns releases.** The ECS service ignores changes to its task definition in Terraform, so an `apply` never rolls back a deployment.
- **Tasks run in public subnets** to avoid the cost of a NAT gateway. They accept traffic only from the load balancer's security group.

## What I would add for production

HTTPS with ACM and Route 53, private subnets with VPC endpoints or NAT, separate environments, `terraform plan` on pull requests, and secrets in Secrets Manager.

## Deploy it

```
cd infra
cp terraform.tfvars.example terraform.tfvars   # set github_repo
terraform init
terraform apply -target aws_ecr_repository.app
# build and push an image tagged "bootstrap" to the new ECR repository
terraform apply
```

Then set the repository variable `AWS_ROLE_ARN` to the `github_role_arn` output and push to `main`.

Tear down with `terraform destroy`.
