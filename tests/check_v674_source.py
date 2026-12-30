from pathlib import Path
def read(n):return Path(n).read_text()
m=read('lib/main.dart');n=read('native/MainActivity.kt')
assert m.count("'eraseRegionsV674': draft.eraseRegionsV674")==2
assert n.count('ScanCleanupV674.apply(processed,')==2
assert m.count("'stampV674': draft.stampV674")==2 and n.count('ScanCleanupV674.stamp(processed,')==2
assert 'Photo.inpaint' in read('native/ScanCleanupV674.kt')
assert 'BarcodeScanning.getClient()' in n and 'readScanCodesV674' in m
assert 'OfficeDocuments.xlsxLayout' in read('native/ExtraTools.kt')
assert 'sink.table674(grid)' in n
assert 'table674(TableGridV674.Grid' in read('native/OfficeDocuments.java')
assert 'V6.8.5' in m and '1.4.70+73' in read('pubspec.yaml')
assert 'whiteboard' in read('native/ScanToneV49.java')
print('V6.7.4 integration checks PASS (not Android execution)')
