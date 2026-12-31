from pathlib import Path
from release_version import PACKAGE_VERSION, DISPLAY_VERSION
r=lambda p:Path(p).read_text()
assert 'version: '+PACKAGE_VERSION in r('pubspec.yaml') and DISPLAY_VERSION in r('lib/main.dart')
assert 'openCodeProviderV698' in r('native/MainActivity.kt') and 'providerPackages' in r('native/QrActionsV698.java')
assert 'codePreviewV698' in r('native/MainActivity.kt') and 'previewAllowed' in r('native/QrActionsV698.java')
assert 'detectCompactV698' in r('native/PdfLayoutV669.kt') and 'compatibleV698' in r('native/OpenFormLayoutV697.java')
assert 'FormFieldsV698.marker' in r('native/OfficeDocuments.java') and 'formFieldsV698' in r('native/OfficeEditorV679.java')
assert 'chooseFormFieldV698' in r('lib/office_editor_v679.dart') and 'PdfFontStyleV698.fromName' in r('native/PdfLayoutV669.kt')
assert 'V698RegressionTest' in r('.github/workflows/build-apk.yml')
print('V698 source PASS')
