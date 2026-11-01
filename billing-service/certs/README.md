# Public Apple trust roots

These are public CA certificates, not developer-account credentials or private signing keys. On 1 November 2026, both bundled DER files were compared byte for byte with the links on [Apple PKI](https://www.apple.com/certificateauthority/). No account authentication was used. Evidence: `apple-public-root-verification.json` in the task artifact directory.

| File | Official download | SHA-256 |
| --- | --- | --- |
| AppleRootCA-G2.cer | https://www.apple.com/certificateauthority/AppleRootCA-G2.cer | c2b9b042dd57830e7d117dac55ac8ae19407d38e41d88f3215bc3a890444a050 |
| AppleRootCA-G3.cer | https://www.apple.com/certificateauthority/AppleRootCA-G3.cer | 63343abfb89a6a03ebb57e9b3f5fa7be7c4f5c756f3017b3a8c488c3653e9179 |

The official App Store Server library receives these roots for signed-data verification. Certificate provenance alone does not test a purchase, notification, revocation check, or store API integration. Those remain separate release gates.
