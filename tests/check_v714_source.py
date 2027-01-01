from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
r=lambda p:Path(p).read_text()
m=r('lib/main.dart'); n=r('native/MainActivity.kt'); j=r('native/ScanRecoveryV714.java'); w=r('.github/workflows/build-apk.yml')
assert f'TospikPDF {DISPLAY_VERSION}' in m and f'version: {PACKAGE_VERSION}' in r('pubspec.yaml')
for t in ['_offerScanRecoveryV714','_checkpointScanV714','_clearScanRecoveryV714','onDiscardV714','scan_recovery_v714.dart']: assert t in m,t
for t in ['noBackupFilesDir','scanRecoveryV714','ScanRecoveryV714.write']: assert t in n,t
for t in ['getFD().sync()','manifest.renameTo','MAX_MEDIA','SHA-256']: assert t in j,t
for t in ['V714ScanRecoveryTest','check_v714_source.py','v714_scan_recovery_test.dart']: assert t in w,t
print('V714 source wiring PASS (not Android execution)')
