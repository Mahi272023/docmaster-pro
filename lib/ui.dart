import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

void showMsg(BuildContext context, String msg, {File? openFile}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    action: openFile == null
        ? null
        : SnackBarAction(label: 'Open', onPressed: () => OpenFilex.open(openFile.path)),
  ));
}

Future<void> shareFile(File f) async {
  await Share.shareXFiles([XFile(f.path)], subject: p.basename(f.path));
}

/// Asks for one line of text. Returns null if cancelled.
Future<String?> askText(BuildContext context,
    {required String title, required String label, String initial = '', bool obscure = false, String action = 'Continue'}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        obscureText: obscure,
        decoration: InputDecoration(labelText: label),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(action)),
      ],
    ),
  );
}

/// Runs [job] behind a blocking progress dialog and returns its result.
Future<T?> withProgress<T>(BuildContext context, String label, Future<T> Function() job) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(children: [
          const CircularProgressIndicator(),
          const SizedBox(width: 20),
          Expanded(child: Text(label)),
        ]),
      ),
    ),
  );
  try {
    return await job();
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}
