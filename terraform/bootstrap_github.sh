#!/bin/bash
# Run once in CloudShell. Lets this one GitHub repo deploy without access keys.
set -euo pipefail
REPO=devarasettytejaswini19-creator/blueswan-talenthub
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
PROVIDER=arn:aws:iam::$ACCOUNT:oidc-provider/token.actions.githubusercontent.com

# GitHub's numeric IDs are part of the sign-in name for newer repositories
read -r OWNER_ID REPO_ID < <(curl -sf https://api.github.com/repos/$REPO |
  python3 -c 'import json,sys; r=json.load(sys.stdin); print(r["owner"]["id"], r["id"])')
SUB="repo:${REPO%/*}@$OWNER_ID/${REPO#*/}@$REPO_ID"

aws iam get-open-id-connect-provider --open-id-connect-provider-arn $PROVIDER >/dev/null 2>&1 ||
  aws iam create-open-id-connect-provider --url https://token.actions.githubusercontent.com \
    --client-id-list sts.amazonaws.com >/dev/null

cat > /tmp/trust.json <<JSON
{"Version":"2012-10-17","Statement":[{
  "Effect":"Allow","Principal":{"Federated":"$PROVIDER"},
  "Action":"sts:AssumeRoleWithWebIdentity",
  "Condition":{"StringEquals":{
    "token.actions.githubusercontent.com:aud":"sts.amazonaws.com",
    "token.actions.githubusercontent.com:sub":[
      "$SUB:ref:refs/heads/main",
      "$SUB:environment:production"]}}}]}
JSON

# IAM is limited to the one Lambda role this project uses
cat > /tmp/iam.json <<JSON
{"Version":"2012-10-17","Statement":[
  {"Effect":"Allow",
   "Action":["iam:GetRole","iam:CreateRole","iam:DeleteRole","iam:TagRole","iam:UpdateRole",
             "iam:UpdateAssumeRolePolicy","iam:GetRolePolicy","iam:PutRolePolicy","iam:DeleteRolePolicy",
             "iam:ListRolePolicies","iam:ListAttachedRolePolicies","iam:ListInstanceProfilesForRole","iam:PassRole"],
   "Resource":"arn:aws:iam::$ACCOUNT:role/blueswan-api-role"},
  {"Effect":"Allow","Action":["iam:AttachRolePolicy","iam:DetachRolePolicy"],
   "Resource":"arn:aws:iam::$ACCOUNT:role/blueswan-api-role",
   "Condition":{"ArnEquals":{"iam:PolicyARN":"arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"}}}
]}
JSON

if aws iam get-role --role-name blueswan-github-deploy >/dev/null 2>&1; then
  aws iam update-assume-role-policy --role-name blueswan-github-deploy --policy-document file:///tmp/trust.json
else
  aws iam create-role --role-name blueswan-github-deploy --assume-role-policy-document file:///tmp/trust.json >/dev/null
fi
aws iam attach-role-policy --role-name blueswan-github-deploy --policy-arn arn:aws:iam::aws:policy/PowerUserAccess
aws iam put-role-policy --role-name blueswan-github-deploy --policy-name lambda-role-only --policy-document file:///tmp/iam.json

echo "Done. Save this as the GitHub secret AWS_ROLE_ARN:"
echo "arn:aws:iam::$ACCOUNT:role/blueswan-github-deploy"
