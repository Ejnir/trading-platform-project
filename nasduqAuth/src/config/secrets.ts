import { GetSecretValueCommand, SecretsManagerClient } from '@aws-sdk/client-secrets-manager';

export async function loadSecretsFromAws(): Promise<void> {
  const secretId = process.env.AUTH_SECRETS_MANAGER_SECRET_NAME?.trim();
  if (!secretId) return;

  const region = process.env.AWS_REGION ?? process.env.AWS_DEFAULT_REGION;
  if (!region) {
    throw new Error('AWS_REGION must be set when AUTH_SECRETS_MANAGER_SECRET_NAME is configured');
  }

  const client = new SecretsManagerClient({ region });
  try {
    const response = await client.send(new GetSecretValueCommand({ SecretId: secretId }));
    if (!response.SecretString) {
      throw new Error('The auth Secrets Manager secret must contain a JSON SecretString');
    }

    const values: unknown = JSON.parse(response.SecretString);
    if (!values || typeof values !== 'object' || Array.isArray(values)) {
      throw new Error('The auth Secrets Manager secret must be a JSON object');
    }

    for (const [key, value] of Object.entries(values)) {
      if (typeof value !== 'string' || !value.trim()) {
        throw new Error(`The auth secret value for ${key} must be a non-empty string`);
      }
      const envKey = key === 'APP_DB_PASSWORD' ? 'DB_PASSWORD'
        : key === 'APP_DB_USER' ? 'DB_USER'
          : key;
      process.env[envKey] = value;
    }
  } finally {
    client.destroy();
  }
}
