# test.keystore: TEST BUILDS ONLY

This key signs the test APKs that GitHub Actions builds, so each new test APK installs
over the old one and keeps your test worlds. It is public on purpose. **Never use it for
the Google Play release.** The real release key is created later and kept secret.

- alias: `sandboxtest`
- password: `testpass123`
