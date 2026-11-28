# Terminal-only bootstrap for the labs account (STAT-36 Step B).
#   aws sso login --profile stator-labs && gh auth login
#   make plan                   # read-only drift check
#   make apply                  # state bucket, OIDC provider, boundary and CI roles in labs
#   make cutover                # points GitHub repo variables at the labs roles (after OIDC probe passes)

AWS_PROFILE ?= stator-labs
REPO        ?= stator-labs/stator

.PHONY: apply plan cutover
apply:
	@AWS_PROFILE='$(AWS_PROFILE)' REPO='$(REPO)' ./bootstrap.sh apply

plan:
	@AWS_PROFILE='$(AWS_PROFILE)' REPO='$(REPO)' ./bootstrap.sh plan

cutover:
	@AWS_PROFILE='$(AWS_PROFILE)' REPO='$(REPO)' ./bootstrap.sh cutover
