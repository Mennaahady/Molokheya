import io
import os
import unittest
from unittest.mock import patch
from urllib.error import HTTPError
from tools.release_preflight import validate_billing_url, probe_billing, main

URL='https://europe-west1-project-id.cloudfunctions.net/billing'


class PreflightTests(unittest.TestCase):
    def test_accepts_a_public_https_function(self):
        self.assertEqual(validate_billing_url(URL), URL)

    def test_rejects_missing_local_placeholder_and_credential_urls(self):
        for url in ['', 'http://host.example.org', 'https://localhost/billing',
                    'https://127.0.0.1/billing', 'https://10.0.0.1/billing',
                    'https://example.com', 'https://billing.example.test',
                    'https://user:secret@public.domain/billing', URL+'?token=secret', URL+'#secret']:
            with self.subTest(url=url), self.assertRaises(ValueError):
                validate_billing_url(url)

    def test_an_expected_anonymous_method_gate_proves_the_route_exists(self):
        def opener(request, timeout):
            self.assertEqual(request.get_method(), 'GET')
            # Anonymous: the only header is the User-Agent Cloudflare insists on.
            self.assertEqual(dict(request.headers), {'User-agent': 'molokheya-release-preflight/1'})
            raise HTTPError(URL,405,'not allowed',{},io.BytesIO(b'{"error":"method_not_allowed"}'))
        probe_billing(URL, opener)

    def test_absent_private_or_unrelated_routes_fail(self):
        for status,body in [(404,b'{}'),(403,b'{}'),(405,b'{"error":"different_service"}')]:
            def opener(request, timeout):
                raise HTTPError(URL,status,'failed',{},io.BytesIO(body))
            with self.subTest(status=status), self.assertRaises(ValueError):
                probe_billing(URL, opener)

    def test_pending_legacy_review_blocks_before_any_network_probe(self):
        for value in [None, 'false', 'yes', '1']:
            env = {'BILLING_URL': URL}
            if value is not None:
                env['BILLING_LEGACY_REVIEW_COMPLETE'] = value
            with self.subTest(value=value), patch.dict(os.environ, env, clear=True), \
                    patch('sys.argv', ['release_preflight.py', '--probe', '--require-legacy-review']), \
                    patch('tools.release_preflight.probe_billing') as probe, \
                    patch('sys.stderr', new_callable=io.StringIO):
                self.assertEqual(main(), 1)
                probe.assert_not_called()

    def test_explicit_legacy_review_still_requires_valid_billing_configuration(self):
        for endpoint, expected in [(URL, 0), ('', 1)]:
            with self.subTest(endpoint=endpoint), patch.dict(os.environ, {
                    'BILLING_URL': endpoint, 'BILLING_LEGACY_REVIEW_COMPLETE': 'true'}, clear=True), \
                    patch('sys.argv', ['release_preflight.py', '--require-legacy-review']), \
                    patch('sys.stdout', new_callable=io.StringIO), \
                    patch('sys.stderr', new_callable=io.StringIO):
                self.assertEqual(main(), expected)


if __name__ == '__main__':
    unittest.main()
