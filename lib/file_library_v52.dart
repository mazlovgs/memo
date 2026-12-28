/// Logical archive folders. Moving a document changes only index metadata,
/// never its physical path, contents, or associated scan previews.
class FileFoldersV52 {
  final Set<String> names = {};
  final Map<String, String> _membership = {};

  static String fold(String value) =>
      value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().replaceAll('ı', 'i');

  bool create(String value) {
    final name = value.trim();
    if (name.isEmpty || name.length > 60 || name == '.' || name == '..' ||
        name.contains(RegExp(r'[/\\\x00-\x1f]')) ||
        names.any((existing) => fold(existing) == fold(name))) return false;
    return names.add(name);
  }

  String? folderOf(String path) => _membership[path];
  void move(Iterable<String> paths, String? folder) {
    if (folder != null && !names.contains(folder)) return;
    for (final path in paths) {
      if (folder == null) {
        _membership.remove(path);
      } else {
        _membership[path] = folder;
      }
    }
  }

  void renamePath(String oldPath, String newPath) {
    final folder = _membership.remove(oldPath);
    if (folder != null) _membership[newPath] = folder;
  }

  void removeFolder(String name) {
    names.remove(name);
    _membership.removeWhere((_, folder) => folder == name);
  }

  void load(dynamic raw, Set<String> validPaths) {
    if (raw is! Map) return;
    names.clear();
    _membership.clear();
    final list = raw['names'];
    if (list is List) {
      for (final name in list.whereType<String>()) { create(name); }
    }
    final members = raw['members'];
    if (members is Map) {
      for (final entry in members.entries) {
        final path = entry.key;
        final folder = entry.value;
        if (path is String && folder is String &&
            validPaths.contains(path) && names.contains(folder)) {
          _membership[path] = folder;
        }
      }
    }
  }

  Map<String, dynamic> toJson() => {
    'names': names.toList(),
    'members': Map<String, String>.of(_membership),
  };
}

/// Natural number comparison avoids page_11 sorting before page_2.
int naturalFileCompareV64(String a,String b){
  final pattern=RegExp(r'\d+|\D+');
  final x=pattern.allMatches(FileFoldersV52.fold(a)).map((m)=>m.group(0)!).toList();
  final y=pattern.allMatches(FileFoldersV52.fold(b)).map((m)=>m.group(0)!).toList();
  for(var i=0;i<(x.length<y.length?x.length:y.length);i++){
    final n=BigInt.tryParse(x[i]),m=BigInt.tryParse(y[i]);
    final cmp=n!=null&&m!=null?n.compareTo(m):x[i].compareTo(y[i]);
    if(cmp!=0)return cmp;
  }
  final cmp=x.length.compareTo(y.length);
  return cmp!=0?cmp:a.compareTo(b);
}
