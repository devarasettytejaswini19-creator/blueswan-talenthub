import json
import os

import boto3
from botocore.config import Config

REGION = os.environ["AWS_REGION"]
BUCKET = os.environ["RESUME_BUCKET"]
MAX_BYTES = 2 * 1024 * 1024

s3 = boto3.client(
    "s3",
    region_name=REGION,
    endpoint_url=f"https://s3.{REGION}.amazonaws.com",
    config=Config(signature_version="s3v4", s3={"addressing_style": "virtual"}),
)


def reply(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body),
    }


def claims_of(event):
    return event["requestContext"]["authorizer"]["jwt"]["claims"]


def groups_of(event):
    # API Gateway passes the group list as text, for example "[Admin Recruiter]"
    return set(claims_of(event).get("cognito:groups", "").strip("[]").split())


def resume_upload_form(event):
    # The file name comes from the login, so a candidate cannot overwrite others
    key = f"resumes/{claims_of(event)['sub']}/resume.pdf"
    form = s3.generate_presigned_post(
        Bucket=BUCKET,
        Key=key,
        Fields={"Content-Type": "application/pdf"},
        Conditions=[
            {"Content-Type": "application/pdf"},
            ["content-length-range", 1, MAX_BYTES],
        ],
        ExpiresIn=300,
    )
    return reply(200, form)


def handler(event, context):
    route = event["routeKey"]
    groups = groups_of(event)

    if route == "GET /recruiter/ping" and groups & {"Recruiter", "Admin"}:
        return reply(200, {"message": "Hello, recruiter"})
    if route == "POST /me/resume-url" and "Candidate" in groups:
        return resume_upload_form(event)
    return reply(403, {"message": "Forbidden"})
