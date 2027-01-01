from pathlib import Path
from release_version import DISPLAY_VERSION, PACKAGE_VERSION
read=lambda path: Path(path).read_text(encoding='utf-8')
assert f'version: {PACKAGE_VERSION}' in read('pubspec.yaml')
assert DISPLAY_VERSION in read('lib/main.dart')
editor=read('lib/office_editor_v679.dart'); native=read('native/MainActivity.kt'); draft=read('native/OfficeDraftV700.java'); office=read('native/OfficeEditorV679.java')
assert 'cropPictureV700' in editor and 'croppedPictureV700' in editor and 'checkpointV700' in editor
assert 'a:srcRect' in office and 'applyCropV700' in office and 'v.length!=7&&v.length!=11' in office
assert 'officeDraftV700' in native and 'File(noBackupFilesDir,"office_drafts_v700")' in native
assert 'SHA-256' in draft and 'file.getFD().sync()' in draft and 'temp.renameTo(target)' in draft
assert 'restoreDraftV700' in editor and '!widget.readOnlyPreview&&!widget.draftModeV688' in editor
assert 'strictIndex:true' in read('lib/main.dart') and "'op':'clear','sourcePath':item.path" in read('lib/main.dart')
assert 'findEditableV700' in editor and 'case "wrap"' in office and 'case "borders"' in office
assert 'validateArchiveV700' in office and 'verifySource(source,it)' in native
assert 'V700RegressionTest' in read('.github/workflows/build-apk.yml')
print('V700 source integration PASS (not Android/Flutter validation)')
