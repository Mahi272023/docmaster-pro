import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'pdf_ops.dart';
import 'storage.dart';
import 'ui.dart';

enum Tool { merge, extract, delete, watermark, numbers, protect, compress }

class _ToolInfo {
  final Tool tool;
  final String title;
  final String hint;
  final IconData icon;
  const _ToolInfo(this.tool, this.title, this.hint, this.icon);
}

const _tools = <_ToolInfo>[
  _ToolInfo(Tool.merge, 'Merge PDFs', 'Join files in order', Icons.merge_type),
  _ToolInfo(Tool.extract, 'Split / extract', 'Keep chosen pages', Icons.call_split),
  _ToolInfo(Tool.delete, 'Delete pages', 'Remove chosen pages', Icons.delete_sweep),
  _ToolInfo(Tool.watermark, 'Watermark', 'Text across every page', Icons.water_drop),
  _ToolInfo(Tool.numbers, 'Page numbers', 'Page 1 of N at the bottom', Icons.format_list_numbered),
  _ToolInfo(Tool.protect, 'Lock with password', 'AES-256 encryption', Icons.lock),
  _ToolInfo(Tool.compress, 'Compress', 'Smaller file where possible', Icons.compress),
];

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  Future<void> _run(BuildContext context, _ToolInfo t) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      allowMultiple: t.tool == Tool.merge,
      dialogTitle: t.tool == Tool.merge ? 'Choose PDFs in the order to join' : 'Choose a PDF',
    );
    if (picked == null || picked.files.isEmpty || !context.mounted) return;
    final files = picked.files.where((f) => f.path != null).map((f) => File(f.path!)).toList();
    if (files.isEmpty) return;

    String? arg;
    switch (t.tool) {
      case Tool.extract:
      case Tool.delete:
        final n = await PdfOps.pageCount(files.first).catchError((_) => 0);
        if (!context.mounted) return;
        arg = await askText(context,
            title: t.title, label: n > 0 ? 'Pages, e.g. 1-3,5 (this PDF has $n)' : 'Pages, e.g. 1-3,5', initial: '1');
        if (arg == null) return;
        break;
      case Tool.watermark:
        arg = await askText(context, title: t.title, label: 'Watermark text (Latin letters)', initial: 'CONFIDENTIAL');
        if (arg == null) return;
        break;
      case Tool.protect:
        arg = await askText(context, title: t.title, label: 'Password', obscure: true, action: 'Lock PDF');
        if (arg == null) return;
        break;
      default:
        break;
    }
    if (!context.mounted) return;

    final base = p.basenameWithoutExtension(files.first.path);
    try {
      final bytes = await withProgress<List<int>>(context, 'Working…', () {
        switch (t.tool) {
          case Tool.merge:
            return PdfOps.merge(files);
          case Tool.extract:
            return PdfOps.extract(files.first, arg!);
          case Tool.delete:
            return PdfOps.deletePages(files.first, arg!);
          case Tool.watermark:
            return PdfOps.watermark(files.first, arg!);
          case Tool.numbers:
            return PdfOps.pageNumbers(files.first);
          case Tool.protect:
            return PdfOps.protect(files.first, arg!);
          case Tool.compress:
            return PdfOps.compress(files.first);
        }
      });
      if (bytes == null) return;
      final saved = await saveFile('${t.tool.name}-$base.pdf', bytes);
      if (!context.mounted) return;
      final before = files.fold<int>(0, (s, f) => s + f.lengthSync());
      final extra = t.tool == Tool.compress ? ' (${prettySize(before)} to ${prettySize(bytes.length)})' : '';
      showMsg(context, 'Saved ${p.basename(saved.path)}$extra', openFile: saved);
    } on OpError catch (e) {
      if (context.mounted) showMsg(context, e.message);
    } catch (_) {
      if (context.mounted) showMsg(context, 'Could not finish. Check that the PDF opens and is not locked.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('PDF tools', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        for (final t in _tools)
          Card(
            child: ListTile(
              leading: Icon(t.icon, color: cs.primary),
              title: Text(t.title),
              subtitle: Text(t.hint),
              onTap: () => _run(context, t),
            ),
          ),
      ],
    );
  }
}
