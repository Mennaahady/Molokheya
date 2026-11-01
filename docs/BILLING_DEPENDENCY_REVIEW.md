# Dependency review: 1 November 2026

## Remediation applied

The original six package findings below are resolved by the scoped `rimraf -> glob@14.0.3` override in billing-service, price-sync and QA. This keeps the Firebase SDK and store adapters intact. All three installations report zero vulnerabilities. Three actual Windows consumer-compatibility checks pass for async glob cleanup, sync cleanup and literal paths, with fixture confinement and retained-file assertions. Billing 31 and collector 11 tests also pass after the update. This supersedes the earlier unresolved-audit status, not the limits of emulator/store verification.

The final production-dependency audit of billing-service reports zero critical/high and six moderate package findings. These are overlapping effects of two underlying advisories, not six independent vulnerabilities. The audit artifact is `billing-final-dependency-audit.json` in the task evidence directory. This review is not a clean-audit claim or a formal proof of non-exploitability.

Affected installed chain: `@google-cloud/firestore-api@0.2.0` uses `google-gax@5.0.8` and an older Google auth/metadata branch with `gaxios@7.1.3` and `gcp-metadata@8.1.4`. Gax/gaxios declare `rimraf@5`, which brings glob/minimatch. The parallel current Firestore branch uses newer Gax/auth dependencies. Firebase Admin is 14.5.0; runtime Node is 22.

- [Minimatch maintainer advisory](https://github.com/isaacs/minimatch/security/advisories/GHSA-g3hv-75wg-m249): attacker-controlled patterns can amplify preprocessing work. The maintainer lists a patch in 11.0.1; npm's audit range also flags this older transitive major.
- [Glob maintainer advisory](https://github.com/isaacs/node-glob/security/advisories/GHSA-3g3m-2fjr-6pw4): cancellation can reject while filesystem traversal continues. Patched versions are 14.0.2 and later.

Limited static assessment: no rimraf/glob call or import was found in the shipped JavaScript of the affected Gax/gaxios packages by the focused search. Our billing HTTP schema does not accept filesystem paths or glob patterns; Firestore document paths are constructed from authenticated ids and fixed collection names. This reduces apparent exposure to these particular issues but does not establish that every indirect runtime path is unreachable.

Compatible `npm audit fix` did not remove the findings. npm's `fixAvailable: true` metadata must not be mistaken for a demonstrated compatible repair. Do not force a Gax/auth downgrade or replace glob/rimraf with an incompatible major merely to turn the audit green. Recheck maintained upstream versions before release and document the release owner's disposition. The price-sync and QA dependency trees also retain moderate findings; their request/collector boundaries require their own assessment, not an automatic transfer of this billing conclusion.

Separately, the QA Firestore client's high gRPC finding was patched with its scoped 1.13.6 override and the local rules/HTTP checks passed. Billing's final tests: 31 unit/adversarial, 8 local HTTP and 13 Firestore/Storage rule tests. Those tests do not exercise real stores or certify third-party dependency security.
