#!/bin/bash
# Proves that deleted files and table data can be recovered
set -euo pipefail
export AWS_PAGER="" AWS_DEFAULT_REGION=ap-south-2
BUCKET=blueswan-resumes-$(aws sts get-caller-identity --query Account --output text)
TABLE=blueswan-candidates
COPY=$TABLE-restore-test
KEY=restore-test/sample.txt

echo "== 1. Backup settings"
echo "Resume bucket versioning: $(aws s3api get-bucket-versioning --bucket $BUCKET --query Status --output text)"
for T in blueswan-candidates blueswan-jobs blueswan-audit; do
  echo "$T point-in-time recovery: $(aws dynamodb describe-continuous-backups --table-name $T \
    --query ContinuousBackupsDescription.PointInTimeRecoveryDescription.PointInTimeRecoveryStatus --output text)"
done

echo "== 2. File restore (uses a test file, not a real resume)"
exists() { aws s3api head-object --bucket $BUCKET --key $KEY >/dev/null 2>&1; }
echo "important data" > /tmp/sample.txt
aws s3 cp /tmp/sample.txt s3://$BUCKET/$KEY --only-show-errors
aws s3 rm s3://$BUCKET/$KEY --only-show-errors
if exists; then echo "Delete failed"; exit 1; fi
echo "Deleted: yes"
MARKER=$(aws s3api list-object-versions --bucket $BUCKET --prefix $KEY \
  --query "DeleteMarkers[?IsLatest].VersionId | [0]" --output text)
aws s3api delete-object --bucket $BUCKET --key $KEY --version-id "$MARKER" >/dev/null
aws s3 cp s3://$BUCKET/$KEY /tmp/restored.txt --only-show-errors
cmp /tmp/sample.txt /tmp/restored.txt && echo "Restored and identical: yes"

echo "== 3. Table restore into a separate copy"
START=$(date +%s)
if ! aws dynamodb describe-table --table-name $COPY >/dev/null 2>&1; then
  aws dynamodb restore-table-to-point-in-time --source-table-name $TABLE \
    --target-table-name $COPY --use-latest-restorable-time >/dev/null
fi
while true; do
  STATUS=$(aws dynamodb describe-table --table-name $COPY --query Table.TableStatus --output text)
  [ "$STATUS" = "ACTIVE" ] && break
  echo "  $STATUS ... $(( ($(date +%s) - START) / 60 )) min"
  sleep 30
done
echo "Restore took $(( ($(date +%s) - START) / 60 )) min"
for T in $TABLE $COPY; do
  echo "$T items: $(aws dynamodb scan --table-name $T --select COUNT --query Count --output text)"
done
aws dynamodb delete-table --table-name $COPY >/dev/null
echo "Test copy deleted. Restore test finished."
