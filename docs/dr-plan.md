# Blue Swan TalentHub: Backup and Recovery Plan

Targets: recover within 4 hours (RTO), lose at most 1 hour of data (RPO).

| What | Protection | How to recover |
|---|---|---|
| Resume files | S3 versioning (old versions kept 30 days) | Remove the delete marker or copy back an older version |
| Candidates, jobs, audit tables | DynamoDB point-in-time recovery | Restore to a new table, check it, then copy items back |
| Infrastructure | Terraform code on GitHub, versioned state in S3 | `terraform apply` |
| Website | Files on GitHub | `terraform apply` |

## Test
Run `terraform/test_restore.sh`. Record the date, restore time and item counts here.

| Date | Table restore time | Items (original / copy) | File restore |
|---|---|---|---|
|  |  |  |  |

## Gaps
- Everything is in one region (Hyderabad). A region outage is not covered.
  Next step: copy backups to Mumbai.
- Cognito users are not backed up. If the user pool is lost, users must be
  recreated and get new IDs, so profiles would need re-linking.
