"""Validate paid-release configuration without reading signing credentials."""
import argparse
import ipaddress
import json
import os
import sys
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen


def validate_billing_url(value):
    parts = urlsplit(value)
    host = parts.hostname or ''
    if (parts.scheme != 'https' or not host or parts.username or parts.password
            or parts.query or parts.fragment or parts.port not in (None, 443)
            or host == 'localhost' or host.endswith(('.test', '.example', '.invalid'))
            or host in ('example.com', 'example.org', 'example.net')):
        raise ValueError('Set BILLING_URL to the deployed HTTPS billing endpoint.')
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        address = None
    if address is not None and not address.is_global:
        raise ValueError('Release billing cannot use a local or private address.')
    return value


def probe_billing(value, opener=urlopen):
    """An anonymous GET must reach our method gate, not an absent function."""
    validate_billing_url(value)
    try:
        # Cloudflare answers Python's default User-Agent with error 1010 before
        # the request reaches the Worker, which would read as a missing gate.
        response = opener(Request(value, method='GET', headers={'User-Agent': 'molokheya-release-preflight/1'}), timeout=30)
    except HTTPError as response:
        if response.code == 405 and response.geturl() == value:
            body = response.read(4097)
            if len(body) <= 4096 and json.loads(body).get('error') == 'method_not_allowed':
                return
        raise ValueError('Billing endpoint did not return the expected method gate.') from None
    else:
        response.close()
        raise ValueError('Billing endpoint did not return the expected method gate.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--probe', action='store_true')
    parser.add_argument('--require-legacy-review', action='store_true')
    args = parser.parse_args()
    if (args.require_legacy_review
            and os.environ.get('BILLING_LEGACY_REVIEW_COMPLETE') != 'true'):
        print('Paid release blocked: complete the legacy trial/promo review and explicitly set BILLING_LEGACY_REVIEW_COMPLETE=true.', file=sys.stderr)
        return 1
    try:
        endpoint = validate_billing_url(os.environ.get('BILLING_URL', '').strip())
        if args.probe:
            probe_billing(endpoint)
    except Exception:
        # Do not echo URLs, query parameters, credential material or provider bodies.
        print('Paid release blocked: configure and validate the deployed HTTPS BILLING_URL.', file=sys.stderr)
        return 1
    print('Billing endpoint configuration passed. Store lifecycle testing remains a separate gate.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
