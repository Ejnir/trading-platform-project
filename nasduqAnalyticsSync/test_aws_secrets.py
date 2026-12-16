import os
import sys
import unittest
from types import SimpleNamespace
from unittest.mock import Mock, patch

from aws_secrets import load_secrets_from_aws


class AwsSecretsTests(unittest.TestCase):
    def test_secret_values_are_loaded_into_environment(self):
        fake_client = Mock()
        fake_client.get_secret_value.return_value = {
            "SecretString": '{"SOURCE_DB_PASSWORD":"source-pass","MIRROR_DB_PASSWORD":"mirror-pass"}'
        }
        fake_boto3 = SimpleNamespace(client=Mock(return_value=fake_client))
        with patch.dict(os.environ, {
            "TEST_SECRET_NAME": "/test/analyst-sync",
            "AWS_REGION": "us-east-1",
            "SOURCE_DB_PASSWORD": "",
        }, clear=True), patch.dict(sys.modules, {"boto3": fake_boto3}):
            load_secrets_from_aws("TEST_SECRET_NAME")
            self.assertEqual("source-pass", os.environ["SOURCE_DB_PASSWORD"])
            self.assertEqual("mirror-pass", os.environ["MIRROR_DB_PASSWORD"])
        fake_client.get_secret_value.assert_called_once_with(SecretId="/test/analyst-sync")

    def test_no_secret_name_keeps_local_environment_mode(self):
        with patch.dict(os.environ, {}, clear=True):
            load_secrets_from_aws("TEST_SECRET_NAME")


if __name__ == "__main__":
    unittest.main()
