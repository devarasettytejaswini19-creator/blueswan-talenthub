#!/bin/bash
# Run from the terraform folder after "terraform apply"
CLIENT=$(terraform output -raw client_id)
API=$(terraform output -raw api_url)
read -s -p "Test password (same as before): " PASS; echo

login() {
  aws cognito-idp initiate-auth --client-id "$CLIENT" --auth-flow USER_PASSWORD_AUTH \
    --auth-parameters "USERNAME=$1,PASSWORD=$PASS" --region ap-south-2 \
    --query AuthenticationResult.IdToken --output text
}
CAND=$(login candidate@example.com) || exit 1
REC=$(login recruiter@example.com) || exit 1

call() { curl -s -w "  [%{http_code}]" -H "Authorization: $1" -H "Content-Type: application/json" "${@:2}"; echo; }

# Refresh the candidate profile so it carries the email
curl -s -o /dev/null -X POST -H "Authorization: $CAND" "$API/me/analyze"

JOB='{"title":"Junior Cloud Engineer","description":"We need AWS, Terraform, Docker, Kubernetes and Python."}'
echo "Recruiter posts job (expect 201):"
RESULT=$(call "$REC" -X POST "$API/jobs" -d "$JOB"); echo "$RESULT"
ID=$(echo "$RESULT" | sed -n 's/.*"jobId": "\([^"]*\)".*/\1/p')
[ -n "$ID" ] || exit 1
echo "Run match (expect 200, Kubernetes missing):"; call "$REC" -X POST "$API/jobs/$ID/match"
echo "Candidate tries to match (expect 403):";      call "$CAND" -X POST "$API/jobs/$ID/match"
echo "No login (expect 401):";                      curl -s -w "  [%{http_code}]" -X POST "$API/jobs/$ID/match"; echo
