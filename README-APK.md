# Signed release APK through GitHub Actions

One workflow, `.github/workflows/build.yml`, replaces the old `flutter.yml`: same web
build as before, plus a release-signed APK. Repo layout it expects:

```
.github/workflows/build.yml
mobile/            the Flutter project (pubspec.yaml, lib/, assets/)
```

## How the signing works
The workflow does not patch Gradle. It lets Flutter build the APK as usual, then:

1. strips whatever signature the build carried (`META-INF/*.RSA|SF|MF`),
2. `zipalign -p 4`,
3. `apksigner sign` with the release keystore and the four secrets,
4. `apksigner verify --print-certs` so the run log proves which key signed it.

The keystore is written to `$RUNNER_TEMP` and deleted in the same step, so it never
sits in the workspace or in an artifact.

## Four repository secrets (Settings -> Secrets and variables -> Actions)
| Secret | What it holds |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | the .jks file, base64 encoded, one line: `base64 -w0 cupcake-release.jks` |
| `KEYSTORE_PASSWORD` | store password |
| `KEY_PASSWORD` | key password |
| `KEY_ALIAS` | key alias |

If `ANDROID_KEYSTORE_BASE64` is missing the job fails on purpose rather than shipping
a debug-signed APK that cannot be updated later.

## Trigger and output
Actions -> "build" -> Run workflow. Artifacts: `cupcake-web` and `cupcake-apk`
(the signed file is `cupcake-release-signed.apk`). A tag push `v2.1.0` also attaches
the APK to a GitHub release.
