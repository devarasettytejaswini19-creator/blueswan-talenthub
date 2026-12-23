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

# Build a small made-up resume as a real PDF
python3 - <<'PY'
lines = ["Asha Demo - Junior Cloud Engineer",
         "Skills: Python, AWS, Terraform, Docker, Linux, SQL",
         "Experience: Cloud Intern, Example Labs, 6 months",
         "Certification: AWS Certified Cloud Practitioner"]
text = "BT /F1 12 Tf 50 750 Td 18 TL " + " ".join(f"({l}) Tj T*" for l in lines) + " ET"
objs = ["<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
        f"<< /Length {len(text)} >>\nstream\n{text}\nendstream",
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>"]
pdf, offsets = "%PDF-1.4\n", []
for n, obj in enumerate(objs, 1):
    offsets.append(len(pdf))
    pdf += f"{n} 0 obj\n{obj}\nendobj\n"
xref = len(pdf)
pdf += f"xref\n0 {len(objs) + 1}\n0000000000 65535 f \n"
pdf += "".join(f"{o:010d} 00000 n \n" for o in offsets)
pdf += f"trailer\n<< /Size {len(objs) + 1} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n"
open("/tmp/resume.pdf", "w").write(pdf)
open("/tmp/fake.pdf", "w").write("this is not a pdf")
PY

upload() {
  FORM=$(curl -s -X POST -H "Authorization: $CAND" "$API/me/resume-url") FILE="$1" python3 - <<'PY'
import json, os, subprocess
form = json.loads(os.environ["FORM"])
cmd = ["curl", "-s", "-o", "/dev/null"]
for name, value in form["fields"].items():
    cmd += ["--form-string", f"{name}={value}"]
subprocess.run(cmd + ["-F", f"file=@{os.environ['FILE']}", form["url"]])
PY
}
analyze() { curl -s -w "  [%{http_code}]" -X POST -H "Authorization: $1" "$API/me/analyze"; echo; }

upload /tmp/fake.pdf
echo "Fake PDF (expect 400):"; analyze "$CAND"
upload /tmp/resume.pdf
echo "Real resume (expect 200):"; analyze "$CAND"
echo "Recruiter (expect 403):"; analyze "$REC"
echo "Saved profile (expect 200):"
curl -s -w "  [%{http_code}]" -H "Authorization: $CAND" "$API/me/profile"; echo
