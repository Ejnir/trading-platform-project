"""Load optional JSON configuration from AWS Secrets Manager."""

from __future__ import annotations

import json
import os
from typing import Any


def load_secrets_from_aws(env_var: str) -> None:
    """Merge a named JSON secret into the process environment when configured."""
    secret_id = os.environ.get(env_var, "").strip()
    if not secret_id:
        return

    region = os.environ.get("AWS_REGION") or os.environ.get("AWS_DEFAULT_REGION")
    if not region:
        raise RuntimeError("AWS_REGION must be set when a Secrets Manager secret is configured")

    import boto3

    client = boto3.client("secretsmanager", region_name=region)
    response = client.get_secret_value(SecretId=secret_id)
    secret_string = response.get("SecretString")
    if not secret_string:
        raise RuntimeError(f"Secrets Manager secret {secret_id!r} must contain a JSON SecretString")

    try:
        values: Any = json.loads(secret_string)
    except json.JSONDecodeError as exc:
        raise RuntimeError(f"Secrets Manager secret {secret_id!r} is not valid JSON") from exc

    if not isinstance(values, dict):
        raise RuntimeError(f"Secrets Manager secret {secret_id!r} must be a JSON object")

    for key, value in values.items():
        if not isinstance(key, str) or not key or not isinstance(value, str) or not value.strip():
            raise RuntimeError("Secrets Manager secret values must be non-empty strings")
        os.environ[key] = value
