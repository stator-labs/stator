# One SCP on the labs OU. SCPs never apply to the management account or to service-linked roles.
# Deny-list style: AWS's FullAWSAccess policy stays attached and these statements carve out of it.

locals {
  # Global services that answer from us-east-1 whatever region the caller picked.
  global_actions = [
    "account:*", "budgets:*", "ce:*", "cloudfront:*", "health:*", "iam:*", "organizations:*",
    "pricing:*", "route53:*", "route53domains:*", "s3:GetBucketLocation", "s3:ListAllMyBuckets",
    "sso:*", "sts:*", "support:*", "trustedadvisor:*", "waf:*", "wafv2:*",
  ]

  # Reserved capacity and savings plans: a one-click, one-to-three-year commitment.
  commitment_actions = [
    "dynamodb:PurchaseReservedCapacityOfferings", "ec2:AcceptReservedInstancesExchangeQuote",
    "ec2:PurchaseCapacityBlock", "ec2:PurchaseHostReservation", "ec2:PurchaseReservedInstancesOffering",
    "ec2:PurchaseScheduledInstances", "elasticache:PurchaseReservedCacheNodesOffering",
    "es:PurchaseReservedInstanceOffering", "memorydb:PurchaseReservedNodesOffering",
    "rds:PurchaseReservedDBInstancesOffering", "redshift:PurchaseReservedNodeOffering",
    "savingsplans:CreateSavingsPlan",
  ]

  labs_scp = {
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyOtherRegions"
        Effect    = "Deny"
        NotAction = local.global_actions
        Resource  = "*"
        Condition = { StringNotEquals = { "aws:RequestedRegion" = var.allowed_regions } }
      },
      {
        Sid      = "DenyCommitments"
        Effect   = "Deny"
        Action   = local.commitment_actions
        Resource = "*"
      },
      {
        Sid       = "DenyLargeInstances"
        Effect    = "Deny"
        Action    = "ec2:RunInstances"
        Resource  = "arn:aws:ec2:*:*:instance/*"
        Condition = { StringNotLike = { "ec2:InstanceType" = var.allowed_instance_types } }
      },
      {
        Sid      = "DenyLeavingOrganization"
        Effect   = "Deny"
        Action   = "organizations:LeaveOrganization"
        Resource = "*"
      },
      {
        # IAM role manager would create roles from AWS templates, outside OpenTofu,
        # outside /stator/workload/ and without the permissions boundary.
        Sid       = "DenyRoleManagerEnable"
        Effect    = "Deny"
        Action    = "iam:PutAccountProperties"
        Resource  = "*"
        Condition = { "ForAnyValue:StringEquals" = { "iam:AccountPropertyNamespaces" = "RoleManager" } }
      },
      {
        Sid       = "DenyTemplateRoles"
        Effect    = "Deny"
        Action    = "iam:*"
        Resource  = "*"
        Condition = { Null = { "iam:RoleTemplateARN" = "false" } }
      },
    ]
  }
}

resource "aws_organizations_policy" "labs" {
  name        = "runway-labs-guardrails"
  description = "Regions, commitments, instance types, org exit and role manager for the labs OU."
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode(local.labs_scp)
}

resource "aws_organizations_policy_attachment" "labs" {
  policy_id = aws_organizations_policy.labs.id
  target_id = aws_organizations_organizational_unit.labs.id
}

# IaC platform v2 guardrails (task 11), all on the labs OU and all free. None of them binds the
# management account, where nothing is reachable from CI.

locals {
  # The human admin. Identity Center puts its role under /aws-reserved/sso.amazonaws.com/, with a
  # region segment on some instances, so the pattern skips the path.
  admin_role_pattern = "arn:aws:iam::*:role/aws-reserved/sso.amazonaws.com/*AWSReservedSSO_stator-admin_*"

  protect_platform_scp = {
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "ProtectPlatformRoles"
        Effect = "Deny"
        Action = [
          "iam:AttachRolePolicy", "iam:CreateRole", "iam:DeleteRole", "iam:DeleteRolePermissionsBoundary",
          "iam:DeleteRolePolicy", "iam:DetachRolePolicy", "iam:PutRolePermissionsBoundary",
          "iam:PutRolePolicy", "iam:UpdateAssumeRolePolicy", "iam:UpdateRole",
        ]
        Resource  = "arn:aws:iam::*:role/stator/platform/*"
        Condition = { ArnNotLike = { "aws:PrincipalArn" = local.admin_role_pattern } }
      },
      {
        Sid    = "ProtectBoundaryAndPlatformPolicies"
        Effect = "Deny"
        Action = [
          "iam:CreatePolicyVersion", "iam:DeletePolicy", "iam:DeletePolicyVersion", "iam:SetDefaultPolicyVersion",
        ]
        Resource  = ["arn:aws:iam::*:policy/stator/stator-boundary", "arn:aws:iam::*:policy/stator/platform/*"]
        Condition = { ArnNotLike = { "aws:PrincipalArn" = local.admin_role_pattern } }
      },
      {
        Sid    = "ProtectOidcProvider"
        Effect = "Deny"
        Action = [
          "iam:AddClientIDToOpenIDConnectProvider", "iam:CreateOpenIDConnectProvider",
          "iam:DeleteOpenIDConnectProvider", "iam:RemoveClientIDFromOpenIDConnectProvider",
          "iam:TagOpenIDConnectProvider", "iam:UntagOpenIDConnectProvider",
          "iam:UpdateOpenIDConnectProviderThumbprint",
        ]
        Resource  = "*"
        Condition = { ArnNotLike = { "aws:PrincipalArn" = local.admin_role_pattern } }
      },
      {
        # Covers today's stator-tfstate-<account> and task 13's regional name.
        Sid    = "ProtectStateBucket"
        Effect = "Deny"
        Action = [
          "s3:DeleteBucket", "s3:DeleteBucketPolicy", "s3:PutBucketPolicy", "s3:PutBucketPublicAccessBlock",
          "s3:PutBucketVersioning", "s3:PutEncryptionConfiguration", "s3:PutLifecycleConfiguration",
        ]
        Resource  = "arn:aws:s3:::stator-tfstate-*"
        Condition = { ArnNotLike = { "aws:PrincipalArn" = local.admin_role_pattern } }
      },
    ]
  }

  # RCPs must use Principal "*" and Deny. Both conditions must hold, so AWS services and anything
  # in the org pass. No STS RCP yet: the GitHub OIDC principal is outside the org.
  s3_perimeter_rcp = {
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "DenyS3OutsideOrg"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = "*"
        Condition = {
          StringNotEqualsIfExists = { "aws:PrincipalOrgID" = aws_organizations_organization.this.id }
          BoolIfExists            = { "aws:PrincipalIsAWSService" = "false" }
        }
      },
      {
        Sid       = "DenyS3WithoutTls"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = "*"
        Condition = { BoolIfExists = { "aws:SecureTransport" = "false" } }
      },
    ]
  }

  # Same values as Lab 00's hardening.tf. Once this is attached, account-level changes to these
  # settings are refused, so Lab 00 only ever confirms them.
  ec2_declarative = {
    ec2_attributes = {
      instance_metadata_defaults = {
        http_tokens                 = { "@@assign" = "required" }
        http_put_response_hop_limit = { "@@assign" = "2" }
      }
      snapshot_block_public_access = { state = { "@@assign" = "block_all_sharing" } }
      image_block_public_access    = { state = { "@@assign" = "block_new_sharing" } }
    }
  }

  required_tags = ["project", "lab", "stack", "ephemeral"]
  tag_policy = {
    tags = { for k in local.required_tags : k => {
      tag_key                 = { "@@assign" = k }
      report_required_tag_for = { "@@assign" = ["ec2:ALL_SUPPORTED", "s3:bucket"] }
    } }
  }
}

resource "aws_organizations_policy" "protect_platform" {
  name        = "stator-protect-platform"
  description = "Only the stator-admin SSO role may change CI roles, the boundary, the OIDC provider or state bucket settings."
  type        = "SERVICE_CONTROL_POLICY"
  content     = jsonencode(local.protect_platform_scp)
}

resource "aws_organizations_policy" "s3_perimeter" {
  name        = "stator-s3-perimeter"
  description = "S3 in the labs OU answers only to principals in the org and to AWS services, over TLS."
  type        = "RESOURCE_CONTROL_POLICY"
  content     = jsonencode(local.s3_perimeter_rcp)
  depends_on  = [aws_organizations_organization.this]
}

resource "aws_organizations_policy" "ec2_baseline" {
  name        = "stator-ec2-baseline"
  description = "IMDSv2 required, no public EBS snapshots, no new public AMIs."
  type        = "DECLARATIVE_POLICY_EC2"
  content     = jsonencode(local.ec2_declarative)
  depends_on  = [aws_organizations_organization.this]
}

resource "aws_organizations_policy" "required_tags" {
  name        = "stator-required-tags"
  description = "project, lab, stack and ephemeral on every EC2 resource and S3 bucket. Stacks set tag_policy_compliance = error."
  type        = "TAG_POLICY"
  content     = jsonencode(local.tag_policy)
  depends_on  = [aws_organizations_organization.this]
}

resource "aws_organizations_policy_attachment" "labs_v2" {
  for_each = {
    protect_platform = aws_organizations_policy.protect_platform.id
    s3_perimeter     = aws_organizations_policy.s3_perimeter.id
    ec2_baseline     = aws_organizations_policy.ec2_baseline.id
    required_tags    = aws_organizations_policy.required_tags.id
  }
  policy_id = each.value
  target_id = aws_organizations_organizational_unit.labs.id
}
