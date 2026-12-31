from release_version import PACKAGE_VERSION, DISPLAY_VERSION
from pathlib import Path
main=Path('lib/main.dart').read_text()
studio=Path('lib/studio_v57.dart').read_text()
native=Path('native/PdfToolsV45.kt').read_text()
form=Path('lib/professional_v65.dart').read_text()
workflow=Path('.github/workflows/build-apk.yml').read_text()
banner=Path('lib/showcase_v592.dart').read_text()
assert f'version: {PACKAGE_VERSION}' in Path('pubspec.yaml').read_text()
assert '_syncDeviceV676(offer:true)' in main and '_syncDeviceV676()' in main
assert 'TOSPIK_ALL_FILES_APPROVED' in workflow
assert "return _pickInputs(mime,multiple,startLocation:source=='device'?'default':source)" in main
assert 'toolVisualV597(tool,operation:true)' in banner and 'BoxFit.contain' in banner
assert 'if(!editingV672){setState(()=>editingV672=true);return;}' in studio
assert 'if(operation==\'ocr\'&&paths.isEmpty&&unchanged>0)' in main
assert 'mapOf("unchanged" to true' in native
assert 'setOf("1b","2b","3b")' in native
assert 'manualFormV672' in form and 'detectFormV672' in form
assert "scanProfile:id=='Fiş ve Fatura Bilgileri'?'Fiş ve Fatura Tara':null" in main
assert 'compressQualityV672' in main and '_compareFilesV685' in main
assert 'if(profile==\'Kitap Tara\')setState(()=>_bookTransitionV672=true)' in main
print('V6.7.2 source integration PASS (not device execution)')
