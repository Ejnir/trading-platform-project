# AWS Secrets Manager for EC2 Compose services

The auth service, analyst mirror worker, and catalog sync job can load a JSON `SecretString` at process startup. Set the corresponding secret-name variable in the EC2 `.env` file and set `AWS_REGION`. Leave the secret-name variables blank for local development; existing local `.env` credentials remain the fallback.

## Secret JSON fields

Create separate secrets with these fields:

- Auth (`AUTH_SECRETS_MANAGER_SECRET_NAME`): `DB_PASSWORD`, `JWT_SECRET`. `DB_USER` may also be supplied if it differs from the Compose value.
- Analyst sync (`ANALYST_SYNC_SECRETS_MANAGER_SECRET_NAME`): `SOURCE_DB_PASSWORD`, `MIRROR_DB_PASSWORD`. Optionally include the matching `SOURCE_DB_USER` and `MIRROR_DB_USER` fields.
- Catalog sync (`CATALOG_SYNC_SECRETS_MANAGER_SECRET_NAME`): `API_KEY`, `DB_PASSWORD`. `API_URL` may be included if it is treated as sensitive/configuration. The service's API URL and DB host can otherwise remain regular configuration.

Example auth secret value:

```json
{
  "DB_PASSWORD": "<database-password>",
  "JWT_SECRET": "<at-least-32-random-bytes>"
}
```

All values must be non-empty strings. Secret values override same-named environment variables when a secret name is configured. Do not commit actual values to `.env`, source, or this document.

## IAM and EC2 requirements

The EC2 instance profile must allow `secretsmanager:GetSecretValue` on the exact secret ARNs used by these containers. If a customer-managed KMS key encrypts a secret, the role also needs `kms:Decrypt` on that key. The containers use the EC2 role through the AWS SDK default credential chain; do not put AWS access keys in Compose.

Because these services share one EC2 instance profile, IAM grants apply to the instance, not individually to each container. If container-level role isolation is required, use separate ECS task roles or separate compute instances.

This change only replaces application-level credentials. The local Compose PostgreSQL and analyst PostgreSQL setup services still require their bootstrap/admin passwords. For an RDS deployment, use an RDS-specific production Compose configuration and keep local database setup services out of that deployment.
