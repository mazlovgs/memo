from pathlib import Path
m=Path('lib/main.dart').read_text(); n=Path('native/MainActivity.kt').read_text(); p=Path('native/ExtraTools.kt').read_text(); e=Path('native/OfficeEditorV679.java').read_text(); a=Path('native/OfficeMediaV689.kt').read_text(); d=Path('lib/office_editor_v679.dart').read_text(); w=Path('.github/workflows/build-apk.yml').read_text()
assert "_v46Options['wordMode']??'smart688'" in m and "if(tool=='PDF -> PowerPoint') 'editable':_v46Options['editable']??true" in m
assert "[false,true],true)" in m and 'if(args["editable"]!=false)' in p
assert 'call.argument<String>("mode") ?: "smart688"' in n and 'require(!editable||hasText)' in n
assert 'wordRasterPages720' in e and '!p.containsKey("richPages")' in e
assert 'page_[0-9]+' in a and 'ppt/media/image[0-9]+' in a and 'Görsel belge · düzenlenebilir metin yok' in d
assert 'V719OfficeRepairTest' in w and 'check_v719_repair_source.py' in w
print('V719 repair source PASS (static only)')
