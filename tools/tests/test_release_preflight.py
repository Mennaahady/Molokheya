import io
import unittest
from urllib.error import HTTPError
from tools.release_preflight import validate_billing_url, probe_billing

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
            self.assertEqual(dict(request.headers), {})
            raise HTTPError(URL,405,'not allowed',{},io.BytesIO(b'{"error":"method_not_allowed"}'))
        probe_billing(URL, opener)

    def test_absent_private_or_unrelated_routes_fail(self):
        for status,body in [(404,b'{}'),(403,b'{}'),(405,b'{"error":"different_service"}')]:
            def opener(request, timeout):
                raise HTTPError(URL,status,'failed',{},io.BytesIO(body))
            with self.subTest(status=status), self.assertRaises(ValueError):
                probe_billing(URL, opener)


if __name__ == '__main__':
    unittest.main()
