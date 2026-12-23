#!/bin/bash
# Run from the terraform folder after "terraform apply"
POOL=$(terraform output -raw user_pool_id)
CLIENT=$(terraform output -raw client_id)
API=$(terraform output -raw api_url)
read -s -p "Test password (10+ chars, upper, lower, number, symbol; no spaces or commas): " PASS; echo

for ROLE in Candidate Recruiter; do
  EMAIL="${ROLE,,}@example.com"
  aws cognito-idp admin-create-user --user-pool-id "$POOL" --username "$EMAIL" \
    --message-action SUPPRESS --region ap-south-2 >/dev/null 2>&1
  aws cognito-idp admin-set-user-password --user-pool-id "$POOL" --username "$EMAIL" \
    --password "$PASS" --permanent --region ap-south-2
  aws cognito-idp admin-add-user-to-group --user-pool-id "$POOL" --username "$EMAIL" \
    --group-name "$ROLE" --region ap-south-2
  TOKEN=$(aws cognito-idp initiate-auth --client-id "$CLIENT" --auth-flow USER_PASSWORD_AUTH \
    --auth-parameters "USERNAME=$EMAIL,PASSWORD=$PASS" --region ap-south-2 \
    --query AuthenticationResult.IdToken --output text)
  CODE=$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: $TOKEN" "$API/recruiter/ping")
  echo "$ROLE -> $CODE"
done
echo "No login -> $(curl -s -o /dev/null -w '%{http_code}' "$API/recruiter/ping")"
