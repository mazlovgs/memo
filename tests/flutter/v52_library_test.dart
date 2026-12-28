import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/file_library_v52.dart';
import 'package:tospik_pdf_app/app_strings.dart';

void main() {
  test('natural file sort places 2 before 10 and 11', () {
    final names=['Sayfa 11.jpg','Sayfa 2.jpg','Sayfa 1.jpg','Sayfa 10.jpg'];
    names.sort(naturalFileCompareV64);
    expect(names,['Sayfa 1.jpg','Sayfa 2.jpg','Sayfa 10.jpg','Sayfa 11.jpg']);
  });
  test('folders persist, validate names and preserve membership across rename', () {
    final library = FileFoldersV52();
    expect(library.create(' İş '), isTrue);
    expect(library.create('iş'), isFalse);
    expect(library.create('../wrong'), isFalse);
    expect(library.create(''), isFalse);
    expect(library.create('PDF'), isTrue);
    library.move(['/a.pdf','/b.pdf'], 'İş');
    library.move(['/a.pdf'], 'missing');
    expect(library.folderOf('/a.pdf'), 'İş');
    library.renamePath('/a.pdf', '/renamed.pdf');
    expect(library.folderOf('/a.pdf'), isNull);
    final restored = FileFoldersV52();
    restored.load(jsonDecode(jsonEncode(library.toJson())), {'/renamed.pdf','/b.pdf'});
    expect(restored.names, {'İş','PDF'});
    expect(restored.folderOf('/renamed.pdf'), 'İş');
    restored.move(['/renamed.pdf'], 'PDF');
    restored.removeFolder('İş');
    expect(restored.folderOf('/b.pdf'), isNull);
    expect(restored.folderOf('/renamed.pdf'), 'PDF');
    restored.move(['/renamed.pdf'], null);
    expect(restored.folderOf('/renamed.pdf'), isNull);
  });
  test('old indexes and malformed entries are accepted safely', () {
    final library = FileFoldersV52();
    library.load(null, {'/a.pdf'});
    expect(library.names, isEmpty);
    library.load({'names':['A',null,42,'../bad'],'members':{'/a.pdf':'A','/gone.pdf':'A','/b.pdf':42}}, {'/a.pdf','/b.pdf'});
    expect(library.names, {'A'});
    expect(library.folderOf('/a.pdf'), 'A');
    expect(library.folderOf('/gone.pdf'), isNull);
    expect(library.folderOf('/b.pdf'), isNull);
    expect(FileFoldersV52.fold('İMZA.PDF'), 'imza.pdf');
  });
  test('V5.2 folder, sorting and split labels exist in all three languages', () {
    for (final l in ['tr','en','de']) {
      final strings=AppStrings(l);
      for (final key in ['folders','new_folder','folder_name','folder_invalid','folders_empty','move_folder','no_folder','remove_folder','remove_folder_body','sort_files','sort_recent','sort_oldest','sort_name','sort_size','grid_layout','list_layout','split_desc_ranges','split_desc_fixed','split_desc_all','split_desc_extract','split_desc_remove','split_desc_size']) {
        expect(strings.get(key), isNot(key));
      }
    }
  });
}
