from pathlib import Path
r=Path(__file__).resolve().parents[1]
a=(r/'lib/account_v58.dart').read_text()
n=(r/'native/MainActivity.kt').read_text()
v=(r/'native/AccountVaultV58.kt').read_text()
w=(r/'.github/workflows/build-apk.yml').read_text()
assert 'savePhoto' in a and '_restorePhoto' in a and 'accountPhotoV591' in n
assert 'tospik_photo_v591_' in v and 'SHA-256' in n and 'AES/GCM/NoPadding' in v
assert 'verificationRecentlySent' in a and 'TOO_MANY_ATTEMPTS_TRY_LATER' in a
assert 'firstName' in a and 'lastName' in a and 'password.text!=repeat.text' in a
assert 'assets/google_g.png' in a and (r/'assets/google_g.png').read_bytes().startswith(b'\x89PNG')
assert 'secrets.TOSPIK_FIREBASE_CONFIG' in w and 'secrets.TOSPIK_KEYSTORE_BASE64' in w
assert 'secrets.TOSPIK_KEYSTORE_PASSWORD' in w and '"$signer" sign' in w and 'env:TOSPIK_KEYSTORE_PASSWORD' in w
assert 'google-services.json' in (r/'.gitignore').read_text()
assert int((r/'pubspec.yaml').read_text().split('version: ')[1].split('+')[1].splitlines()[0]) >= 31
print('V5.9.1 source contracts PASS: isolated photos, registration, verification, Firebase config and permanent signing. Not Android runtime.')
