# Android Release Signing

## Overview

BhandaarX Android release builds use a dedicated PKCS12 signing keystore instead of the default debug signing key. Signing credentials are supplied through temporary environment variables.

## Signing requirements

- Flutter SDK, Android SDK and JDK.
- Authorised BhandaarX release keystore.
- Key alias: `bhandaarx-release`.

| Variable | Purpose |
| --- | --- |
| `BHANDAARX_KEYSTORE_PATH` | Absolute keystore path |
| `BHANDAARX_KEYSTORE_PASSWORD` | Keystore password |

## Security requirements

- Keep the keystore outside the repository.
- Maintain an encrypted backup.
- Store the password securely.
- Never commit signing credentials or expose them in logs.
- Restrict access to authorised release maintainers.

Release preparation rejects missing signing credentials. Debug preparation does not require the release key.

## Build a signed APK on Windows

Run from the repository's `mobile` directory.

~~~powershell
$env:BHANDAARX_KEYSTORE_PATH = Join-Path $env:USERPROFILE ".bhandaarx-signing/bhandaarx-release.p12"

$password = Read-Host "Keystore password" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($password)

try {
    $env:BHANDAARX_KEYSTORE_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    $password.Dispose()
}

try {
    flutter build apk --release --dart-define=SHOW_PUBLIC_REGISTRATION=false

    if ($LASTEXITCODE -ne 0) {
        throw "Release APK build failed."
    }
}
finally {
    Remove-Item Env:BHANDAARX_KEYSTORE_PASSWORD -ErrorAction SilentlyContinue
    Remove-Item Env:BHANDAARX_KEYSTORE_PATH -ErrorAction SilentlyContinue
}
~~~

APK output: `mobile/build/app/outputs/flutter-apk/app-release.apk`

Cloud beta release builds automatically connect to https://bhandaarx-api.onrender.com/api. Custom server addresses and local HTTP connections are restricted to debug builds. Public registration is disabled by default in release builds.

## Signature verification

Run from the `mobile` directory.

~~~powershell
$apksigner = Get-ChildItem "$env:LOCALAPPDATA/Android/Sdk/build-tools" -Recurse -Filter apksigner.bat |
    Select-Object -First 1

& $apksigner.FullName verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
~~~

Confirm that verification succeeds and the SHA-256 certificate fingerprint matches the authorised signing certificate.

## Release validation checklist

- Run Flutter static analysis and automated tests.
- Verify missing-credentials protection.
- Confirm normal debug development remains unaffected.
- Verify the APK signature.
- Test on a physical Android device.
- Verify the intended API endpoint.

## Distribution limitations

Local HTTP connections are supported in debug builds only. Cloud beta distribution requires successful APK signature verification, physical device testing and backend functionality validation. Public distribution requires HTTPS backend deployment, production network configuration and further release validation.

Preserve the dedicated signing key for future directly distributed APK updates.
