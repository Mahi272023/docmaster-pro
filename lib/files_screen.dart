import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'storage.dart';
import 'ui.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});
  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  List<File> _files = [];
  String _q = '';
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    filesRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    filesRevision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final f = await listSavedFiles();
    if (mounted) setState(() {
      _files = f;
      _loaded = true;
    });
  }

  Future<void> _rename(File f) async {
    final ext = p.extension(f.path);
    final name = await askText(context,
        title: 'Rename', label: 'File name', initial: p.basenameWithoutExtension(f.path), action: 'Rename');
    if (name == null) return;
    final clean = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '').trim();
    if (clean.isEmpty) {
      if (mounted) showMsg(context, 'Enter a valid file name');
      return;
    }
    final target = File(p.join(p.dirname(f.path), '$clean$ext'));
    if (await target.exists()) {
      if (mounted) showMsg(context, 'A file with that name already exists');
      return;
    }
    await f.rename(target.path);
    filesRevision.value++;
  }

  Future<void> _delete(File f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete file?'),
        content: Text(p.basename(f.path)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await f.delete();
      filesRevision.value++;
    }
  }

  IconData _icon(String path) {
    switch (p.extension(path).toLowerCase()) {
      case '.pdf':
        return Icons.picture_as_pdf;
      case '.txt':
        return Icons.text_snippet;
      default:
        return Icons.insert_drive_file;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _files.where((f) => p.basename(f.path).toLowerCase().contains(_q.toLowerCase())).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search files', border: OutlineInputBorder()),
          onChanged: (v) => setState(() => _q = v),
        ),
      ),
      Expanded(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : shown.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_q.isEmpty ? 'No files yet. Scan a document or use a PDF tool and it will appear here.' : 'No file matches that name.', textAlign: TextAlign.center)))
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.builder(
                      itemCount: shown.length,
                      itemBuilder: (_, i) {
                        final f = shown[i];
                        return ListTile(
                          leading: Icon(_icon(f.path)),
                          title: Text(p.basename(f.path), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${prettySize(f.lengthSync())} · ${f.lastModifiedSync().toString().substring(0, 16)}'),
                          onTap: () => OpenFilex.open(f.path),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'share') shareFile(f);
                              if (v == 'rename') _rename(f);
                              if (v == 'delete') _delete(f);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'share', child: Text('Share or save to phone')),
                              PopupMenuItem(value: 'rename', child: Text('Rename')),
                              PopupMenuItem(value: 'delete', child: Text('Delete')),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
      ),
    ]);
  }
}
