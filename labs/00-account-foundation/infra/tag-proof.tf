# TEMPORARY (PR 60 proof, reverted before merge): a VPC without the stack tag.
# The plan must fail on the stator-required-tags policy. Nothing is applied.
provider "aws" {
  # checkov:skip=CKV_STATOR_1:Deliberately missing stack to prove the tag policy check.
  alias                 = "no_stack"
  region                = "us-west-2"
  tag_policy_compliance = "error"

  default_tags {
    tags = {
      project   = "stator"
      lab       = "00"
      ephemeral = "true"
    }
  }
}

resource "aws_vpc" "tag_proof" {
  # checkov:skip=CKV2_AWS_11:Temporary proof, never applied.
  # checkov:skip=CKV2_AWS_12:Temporary proof, never applied.
  provider   = aws.no_stack
  cidr_block = "10.250.0.0/24"
}
