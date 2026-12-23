import json


def reply(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body),
    }


def groups_of(event):
    claims = event["requestContext"]["authorizer"]["jwt"]["claims"]
    # API Gateway passes the group list as text, for example "[Admin Recruiter]"
    return claims.get("cognito:groups", "").strip("[]").split()


def handler(event, context):
    if not {"Recruiter", "Admin"} & set(groups_of(event)):
        return reply(403, {"message": "Forbidden"})
    return reply(200, {"message": "Hello, recruiter"})
