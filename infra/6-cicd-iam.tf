# How GitHub Actions gets into AWS WITHOUT any stored access keys.
#
# GitHub signs a short-lived token for each workflow run that says
# "I am repo X, branch Y". AWS is told to trust GitHub's signature (the OIDC
# provider below), and the role's trust policy only accepts tokens from my
# repo's main branch. The run gets temporary credentials that expire on
# their own. Nothing long-lived exists to leak.

# One per AWS account. If `apply` says it already exists, the account has
# one from an earlier project: import it or remove this resource and use a
# data source instead.
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# What GitHub puts in the token's "sub" claim for this repo. Classic form is
# "repo:owner/name". Newer repos send an immutable form with numeric IDs,
# "repo:owner@id/name@id", so that someone who later registers a deleted
# username or repo name cannot impersonate it.
locals {
  github_sub_prefix = var.github_sub_prefix != "" ? var.github_sub_prefix : "repo:${var.github_repo}"
}

data "aws_iam_policy_document" "github_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # The important line: only this repo, only the main branch.
    # Without it, ANY GitHub repo in the world could assume this role.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${local.github_sub_prefix}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  name               = "${var.project}-github-deploy"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

# Least privilege: exactly what the pipeline does and nothing else.
data "aws_iam_policy_document" "github_deploy" {
  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"] # this action does not support resource-level scoping
  }

  statement {
    sid = "EcrPushToThisRepoOnly"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:CompleteLayerUpload",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
    ]
    resources = [aws_ecr_repository.app.arn]
  }

  statement {
    sid = "RegisterNewTaskDefinitionRevision"
    actions = [
      "ecs:DescribeTaskDefinition",
      "ecs:RegisterTaskDefinition",
    ]
    resources = ["*"] # these actions do not support resource-level scoping
  }

  statement {
    sid = "DeployToThisServiceOnly"
    actions = [
      "ecs:DescribeServices",
      "ecs:UpdateService",
    ]
    resources = [aws_ecs_service.app.id]
  }

  # Registering a task definition hands these two roles to ECS. PassRole
  # stops the pipeline from handing ECS some other, more powerful role.
  statement {
    sid       = "PassOnlyTheTaskRoles"
    actions   = ["iam:PassRole"]
    resources = [aws_iam_role.task_execution.arn, aws_iam_role.task.arn]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "github_deploy" {
  name   = "deploy"
  role   = aws_iam_role.github_deploy.id
  policy = data.aws_iam_policy_document.github_deploy.json
}
