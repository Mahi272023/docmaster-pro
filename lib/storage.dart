import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Bumped whenever a file is saved, renamed or deleted so lists can refresh.
final ValueNotifier<int> filesRevision = ValueNotifier<int>(0);

Future<Directory> appDir() async {
  final base = await getApplicationDocumentsDirectory();
  final d = Directory(p.join(base.path, 'DocMaster'));
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}

Future<File> saveFile(String name, List<int> bytes) async {
  final d = await appDir();
  var f = File(p.join(d.path, name));
  var i = 1;
  while (await f.exists()) {
    f = File(p.join(d.path, '${p.basenameWithoutExtension(name)}-${i++}${p.extension(name)}'));
  }
  final out = await f.writeAsBytes(bytes, flush: true);
  filesRevision.value++;
  return out;
}

Future<List<File>> listSavedFiles() async {
  final d = await appDir();
  final files = d.listSync().whereType<File>().toList();
  files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  return files;
}

String stamp() {
  final n = DateTime.now();
  String t(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${t(n.month)}${t(n.day)}-${t(n.hour)}${t(n.minute)}${t(n.second)}';
}

String prettySize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
}
