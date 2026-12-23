\# Blue Swan TalentHub: Requirements



\## Problem (assumed)

Manual resume screening is slow and inconsistent. Blue Swan needs one secure

place to store resumes, match them to jobs and track activity.



\## Roles

| Role | Can do | Cannot do |

|---|---|---|

| Candidate | Register, upload and delete own resume, view own details | See other candidates or match scores |

| Recruiter | Post jobs, run matching, view candidates and dashboard | Manage users, view audit logs |

| Admin | Manage users, view audit logs and monitoring, use HR chatbot | Edit audit records |



\## Must have

1\. Login with role-based access

2\. Private PDF resume upload

3\. AI extraction of skills, experience and certifications

4\. JD match percentage and missing skills

5\. Recruiter dashboard

6\. Audit log

7\. Backup and disaster recovery



\## Should have

\- HR chatbot for admins



\## Quality targets

\- Encryption in storage and in transit

\- Resume analyzed within 30 seconds

\- Recovery within 4 hours, at most 1 hour of data lost

\- Under $10 per month at demo scale



\## Assumptions

500 resumes a month, up to 10 recruiters, English PDFs only, 2 MB limit,

resumes deleted after 12 months, made-up demo data.



\## Out of scope

Interview scheduling, candidate emails, scanned-image resumes, automatic rejection.



\## Questions for Blue Swan

1\. How many resumes and recruiters do you expect?

2\. How long should resumes be kept, and who can delete them?

3\. Must the data stay in India?

4\. How quickly must the system recover?

5\. What is the monthly budget?

