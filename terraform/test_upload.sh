#!/bin/bash
# Run from the terraform folder after "terraform apply"
CLIENT=$(terraform output -raw client_id)
API=$(terraform output -raw api_url)
BUCKET=$(terraform output -raw resume_bucket)
read -s -p "Test password (same as before): " PASS; echo

login() {
  aws cognito-idp initiate-auth --client-id "$CLIENT" --auth-flow USER_PASSWORD_AUTH \
    --auth-parameters "USERNAME=$1,PASSWORD=$PASS" --region ap-south-2 \
    --query AuthenticationResult.IdToken --output text
}
CAND=$(login candidate@example.com) || exit 1
REC=$(login recruiter@example.com) || exit 1

FORM=$(curl -s -X POST -H "Authorization: $CAND" "$API/me/resume-url")

upload() {  # $1 = file, $2 = content type
  FORM="$FORM" FILE="$1" TYPE="$2" python3 - <<'PY'
import json, os, subprocess
form = json.loads(os.environ["FORM"])
form["fields"]["Content-Type"] = os.environ["TYPE"]
cmd = ["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}"]
for name, value in form["fields"].items():
    cmd += ["--form-string", f"{name}={value}"]
cmd += ["-F", f"file=@{os.environ['FILE']}", form["url"]]
print(subprocess.run(cmd, capture_output=True, text=True).stdout)
PY
}

printf '%%PDF-1.4\n%% demo resume\n%%%%EOF\n' > /tmp/demo.pdf
head -c 3000000 /dev/zero > /tmp/big.pdf

echo "Good PDF              -> $(upload /tmp/demo.pdf application/pdf)   (expect 204)"
echo "3 MB file             -> $(upload /tmp/big.pdf application/pdf)   (expect 400)"
echo "Wrong file type       -> $(upload /tmp/demo.pdf text/plain)   (expect 403)"
echo "Recruiter asks upload -> $(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: $REC" "$API/me/resume-url")   (expect 403)"
KEY=$(aws s3api list-objects-v2 --bucket "$BUCKET" --prefix resumes/ --region ap-south-2 --query 'Contents[0].Key' --output text)
echo "Public URL            -> $(curl -s -o /dev/null -w '%{http_code}' "https://$BUCKET.s3.ap-south-2.amazonaws.com/$KEY")   (expect 403)"
echo "Stored in S3: $([ "$KEY" != "None" ] && echo yes || echo no)"
