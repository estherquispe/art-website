"""Contact form handler.

Invoked through CloudFront (POST /api/contact) -> Lambda function URL (AWS_IAM + OAC).
Validates the form and sends it to the site owner with Amazon SES.
"""

import base64
import json
import logging
import os
import re

import boto3
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

ses = boto3.client("sesv2")

SENDER = os.environ["SENDER"]  # e.g. "Art website <contact@example.com>"
RECIPIENT = os.environ["RECIPIENT"]
CONFIGURATION_SET = os.environ["CONFIGURATION_SET"]
ALLOWED_ORIGIN = os.environ["ALLOWED_ORIGIN"]  # e.g. "https://example.com"

MAX_NAME = 100
MAX_EMAIL = 254
MAX_MESSAGE = 5000

EMAIL_RE = re.compile(r"^[^@\s<>\"',;]+@[^@\s<>\"',;]+\.[A-Za-z]{2,}$")
CONTROL_CHARS = re.compile(r"[\x00-\x1f\x7f]")


def response(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json", "Cache-Control": "no-store"},
        "body": json.dumps(body),
    }


def single_line(value):
    """Remove line breaks and control characters (prevents header injection)."""
    return CONTROL_CHARS.sub(" ", value).strip()


def handler(event, context):
    http = event.get("requestContext", {}).get("http", {})
    if http.get("method") != "POST":
        return response(405, {"error": "Method not allowed"})

    # Browsers always send Origin on a POST from fetch(); reject other sites
    headers = {k.lower(): v for k, v in (event.get("headers") or {}).items()}
    if headers.get("origin") != ALLOWED_ORIGIN:
        return response(403, {"error": "Forbidden"})

    raw = event.get("body") or ""
    if event.get("isBase64Encoded"):
        raw = base64.b64decode(raw).decode("utf-8", errors="replace")
    try:
        data = json.loads(raw)
        if not isinstance(data, dict):
            raise ValueError
    except ValueError:
        return response(400, {"error": "Invalid request"})

    # Honeypot: a hidden field people never see. Bots fill it; pretend success.
    if str(data.get("website", "")).strip():
        logger.info("Honeypot filled, message dropped")
        return response(200, {"ok": True})

    name = single_line(str(data.get("name", "")))
    email = single_line(str(data.get("email", "")))
    message = str(data.get("message", "")).replace("\r\n", "\n").strip()

    if not name or len(name) > MAX_NAME:
        return response(400, {"error": "Please enter your name (up to 100 characters)."})
    if len(email) > MAX_EMAIL or not EMAIL_RE.match(email):
        return response(400, {"error": "Please enter a valid email address."})
    if not message or len(message) > MAX_MESSAGE:
        return response(400, {"error": "Please enter a message (up to 5000 characters)."})

    body = f"Name: {name}\nEmail: {email}\n\n{message}\n"

    try:
        ses.send_email(
            FromEmailAddress=SENDER,
            Destination={"ToAddresses": [RECIPIENT]},
            ReplyToAddresses=[email],
            ConfigurationSetName=CONFIGURATION_SET,
            Content={
                "Simple": {
                    "Subject": {"Data": f"New message from {name} (website)", "Charset": "UTF-8"},
                    "Body": {"Text": {"Data": body, "Charset": "UTF-8"}},
                }
            },
        )
    except ClientError as err:
        logger.error("SES send_email failed: %s", err.response["Error"].get("Code"))
        return response(502, {"error": "The message could not be sent. Please try again later."})

    # Do not log the message or the visitor's address (personal data)
    logger.info("Contact message sent")
    return response(200, {"ok": True})
