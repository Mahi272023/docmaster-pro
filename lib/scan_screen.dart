import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'pdf_ops.dart';
import 'storage.dart';
import 'ui.dart';

class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  Future<void> _scan(BuildContext context) async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormat: DocumentFormat.pdf,
        mode: ScannerMode.full, // crop, rotate, filters, clean-up
        pageLimit: 30,
        isGalleryImport: true,
      ),
    );
    try {
      final result = await scanner.scanDocument();
      final uri = result.pdf?.uri;
      if (uri == null) return;
      final path = uri.startsWith('file:') ? Uri.parse(uri).toFilePath() : uri;
      final saved = await saveFile('Scan-${stamp()}.pdf', await File(path).readAsBytes());
      if (context.mounted) showMsg(context, 'Saved ${saved.uri.pathSegments.last}', openFile: saved);
    } catch (e) {
      // Closing the scanner with the back button is not an error.
      final text = e.toString().toLowerCase();
      if (context.mounted && !text.contains('cancel')) {
        showMsg(context, 'Could not scan this document. Try again.');
      }
    } finally {
      scanner.close();
    }
  }

  Future<void> _photosToPdf(BuildContext context) async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 90);
    if (picked.isEmpty || !context.mounted) return;
    try {
      final bytes = await withProgress(context, 'Creating PDF…', () => PdfOps.imagesToPdf(picked.map((x) => File(x.path)).toList()));
      if (bytes == null) return;
      final saved = await saveFile('Photos-${stamp()}.pdf', bytes);
      if (context.mounted) showMsg(context, 'Saved ${saved.uri.pathSegments.last}', openFile: saved);
    } on OpError catch (e) {
      if (context.mounted) showMsg(context, e.message);
    } catch (_) {
      if (context.mounted) showMsg(context, 'Could not create the PDF from these images.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Scan to PDF', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: Icon(Icons.document_scanner, color: cs.primary),
            title: const Text('Scan document'),
            subtitle: const Text('Detects edges, crops and cleans up. Up to 30 pages.'),
            onTap: () => _scan(context),
          ),
        ),
        Card(
          child: ListTile(
            leading: Icon(Icons.photo_library, color: cs.primary),
            title: const Text('Photos to PDF'),
            subtitle: const Text('Pick images from your gallery, one page each.'),
            onTap: () => _photosToPdf(context),
          ),
        ),
      ],
    );
  }
}
