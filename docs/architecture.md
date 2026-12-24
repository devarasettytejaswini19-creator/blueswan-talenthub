# Blue Swan TalentHub: Architecture, Cost and Security

## Architecture

```mermaid
flowchart LR
  U[Candidate, Recruiter, Admin] -->|HTTPS| CF[CloudFront]
  CF --> WEB[(S3: website)]
  U -->|sign in| COG[Cognito]
  U -->|token| API[API Gateway HTTP API]
  API --> L[Lambda: blueswan-api]
  U -->|5-minute upload link| RES[(S3: resumes)]
  L --> RES
  L --> DB[(DynamoDB: candidates, jobs, audit)]
  L --> AI[Bedrock Nova Lite, Mumbai, APAC profile]
  L --> CW[CloudWatch alarms and dashboard]
  API --> CW
  CW --> SNS[SNS email alerts]
  GH[GitHub Actions] -->|short-lived sign-in| TF[Terraform, with approval]
  TF -->|deploys| AWS[AWS resources]
```

Resources are in Hyderabad (ap-south-2). CloudFront is global. AI calls go to Amazon Nova Lite from Mumbai and may be processed elsewhere in Asia-Pacific.

## Data flow

1. The user signs in with Cognito and receives a token.
2. API Gateway rejects requests without a valid token. Lambda then checks the role.
3. A candidate gets a short-lived link and uploads a PDF straight to private S3.
4. Lambda uses Nova Lite to extract skills, experience and certifications, and saves them. If the model call fails, keyword matching is used.
5. A recruiter posts a job. Lambda compares skills and returns match % and missing skills.
6. An Admin asks the HR assistant questions (made-up employee data).
7. Uploads, analyses, job posts, matches and HR questions are written to the audit log.

## Monthly cost estimate

Assumes 500 resumes, 10 recruiters and about 10,000 API requests a month.

| Service | Estimated cost (USD) | Note |
|---|---|---|
| EC2 | 0.00 | Not used (serverless) |
| S3 | 0.35 | Up to about 12 GB of resumes after a year |
| DynamoDB | 0.05 | On-demand, with point-in-time recovery |
| Lambda | 0.05 | Likely within the free tier |
| API Gateway | 0.02 | HTTP API |
| CloudFront | 0.00 | Within the free allowance |
| Cognito | 0.00 | Within the free allowance |
| CloudWatch and SNS | 0.00 | Within the free allowance |
| Bedrock | 0.20 | Nova Lite, estimate |
| **Total** | **about 0.50 to 0.70** | Target: under 10 |

These are approximate list prices and allowances, without tax. Confirm them in the AWS Pricing Calculator.
Bedrock assumes 3,000 input and 500 output tokens per resume at about $0.071 and $0.284 per million (third-party listing).

## Security review

**IAM and access**
- Three Cognito roles. API Gateway checks the token and Lambda checks the role.
- The app runs under its own IAM role. It is denied changing or deleting audit entries.
- GitHub uses short-lived credentials, and each deployment needs approval.

**Encryption**
- HTTPS for the website, API and uploads.
- Resumes and database tables are encrypted at rest.
- The resume bucket is private.

**Monitoring**
- Alarms for Lambda errors, throttles and API 5xx errors, with email alerts.
- Tested on 24-12-2026: a forced failure raised an alarm email.
- Audit log visible to Admins.

**Backup and recovery**
- S3 versioning and DynamoDB point-in-time recovery.
- Restore tested: table restored in 3 minutes. See `dr-plan.md`.

## Known gaps and next steps

| Gap | Next step |
|---|---|
| AI processing can leave India (Asia-Pacific) | Use made-up data only until this is approved |
| Deploy role is broader than least privilege | Restrict it to the project's resources |
| Root user used for setup | Use a separate admin user with MFA |
| No MFA for app users, no WAF | Add both |
| One region only | Copy backups to Mumbai |
| Cognito users not backed up | Plan how to recreate and re-link them |
| No self-registration, resume deletion or user management | Build next |
