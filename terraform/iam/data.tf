data "terraform_remote_state" "kubernetes_cluster" {
  backend = "s3"
  config = {
    region = "ca-central-1"
    bucket = "stollenaar-terraform-states"
    key    = "infrastructure/kubernetes/terraform.tfstate"
  }
}

data "terraform_remote_state" "aws_iam" {
  backend = "s3"
  config = {
    region = "ca-central-1"
    bucket = "stollenaar-terraform-states"
    key    = "infrastructure/aws/iam/terraform.tfstate"
  }
}

data "aws_iam_policy_document" "assume_policy_document" {
  statement {
    effect = "Allow"
    principals {
      identifiers = [data.terraform_remote_state.aws_iam.outputs.iam_users.vault_user.arn]
      type        = "AWS"
    }
    actions = ["sts:AssumeRole"]
  }
}


data "aws_caller_identity" "current" {}

locals {
  # SSM parameters this bot reads (terraform/kubernetes_copypastabotv2/main.tf env).
  ssm_parameters = [
    "/discord_tokens/copypastabotv2",
    "/reddit/username",
    "/reddit/password",
    "/reddit/client_id",
    "/reddit/client_secret",
    "/openai/api_key",
    "/ollama/copypastabot_api_key",
  ]
}

data "aws_iam_policy_document" "ssm_access_role_policy_document" {
  statement {
    sid    = "KMSDecryption"
    effect = "Allow"
    # The parameters are SecureStrings under the AWS-managed aws/ssm key: allow
    # decrypt only when SSM makes the call, never direct use of other KMS keys.
    actions   = ["kms:Decrypt"]
    resources = ["*"]
    condition {
      test     = "StringEquals"
      variable = "kms:ViaService"
      values   = ["ssm.ca-central-1.amazonaws.com"]
    }
  }
  statement {
    sid     = "SSMAccess"
    effect  = "Allow"
    actions = ["ssm:GetParameter", "ssm:GetParameters"]
    resources = [
      for p in local.ssm_parameters :
      "arn:aws:ssm:ca-central-1:${data.aws_caller_identity.current.account_id}:parameter${p}"
    ]
  }
}
