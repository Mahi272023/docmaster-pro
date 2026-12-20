import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Thrown for problems the user can fix (bad page range, empty password...).
class OpError implements Exception {
  final String message;
  OpError(this.message);
  @override
  String toString() => message;
}

class PdfOps {
  /// "1-3,5" -> [0,1,2,4]. Throws OpError on bad input.
  static List<int> parseRange(String s, int n) {
    final out = <int>{};
    for (final part in s.split(',')) {
      final m = RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+))?\s*$').firstMatch(part);
      if (m == null) throw OpError('Use page numbers like 1-3,5');
      final a = int.parse(m.group(1)!);
      final b = int.parse(m.group(2) ?? m.group(1)!);
      if (a < 1 || b > n || a > b) throw OpError('Choose pages from 1 to $n');
      for (var i = a; i <= b; i++) {
        out.add(i - 1);
      }
    }
    return out.toList()..sort();
  }

  static Future<PdfDocument> _open(File f) async {
    try {
      return PdfDocument(inputBytes: await f.readAsBytes());
    } catch (_) {
      throw OpError('Could not open ${f.uri.pathSegments.last}. It may be damaged or password-protected.');
    }
  }

  static Future<int> pageCount(File f) async {
    final d = await _open(f);
    final n = d.pages.count;
    d.dispose();
    return n;
  }

  static void _copyPages(PdfDocument src, PdfDocument out, Iterable<int> pages) {
    for (final i in pages) {
      final page = src.pages[i];
      out.pageSettings.size = page.size;
      out.pages.add().graphics.drawPdfTemplate(page.createTemplate(), Offset.zero);
    }
  }

  static Future<List<int>> merge(List<File> files) async {
    if (files.length < 2) throw OpError('Choose two or more PDFs to merge');
    final out = PdfDocument();
    out.pageSettings.margins.all = 0;
    for (final f in files) {
      final src = await _open(f);
      _copyPages(src, out, List.generate(src.pages.count, (i) => i));
      src.dispose();
    }
    final bytes = await out.save();
    out.dispose();
    return bytes;
  }

  static Future<List<int>> extract(File f, String range) async {
    final src = await _open(f);
    final idx = parseRange(range, src.pages.count);
    final out = PdfDocument();
    out.pageSettings.margins.all = 0;
    _copyPages(src, out, idx);
    final bytes = await out.save();
    src.dispose();
    out.dispose();
    return bytes;
  }

  static Future<List<int>> deletePages(File f, String range) async {
    final doc = await _open(f);
    final idx = parseRange(range, doc.pages.count);
    if (idx.length >= doc.pages.count) {
      doc.dispose();
      throw OpError('At least one page must remain');
    }
    for (final i in idx.reversed) {
      doc.pages.removeAt(i);
    }
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }

  static Future<List<int>> watermark(File f, String text) async {
    if (text.trim().isEmpty) throw OpError('Enter the watermark text');
    final doc = await _open(f);
    for (var i = 0; i < doc.pages.count; i++) {
      final page = doc.pages[i];
      final sz = page.size;
      final font = PdfStandardFont(PdfFontFamily.helvetica, math.min(sz.width, sz.height) / 8,
          style: PdfFontStyle.bold);
      final m = font.measureString(text);
      final g = page.graphics;
      g.save();
      g.setTransparency(0.25);
      g.translateTransform(sz.width / 2, sz.height / 2);
      g.rotateTransform(-45);
      g.drawString(text, font,
          brush: PdfBrushes.gray, bounds: Rect.fromLTWH(-m.width / 2, -m.height / 2, m.width, m.height));
      g.restore();
    }
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }

  static Future<List<int>> pageNumbers(File f) async {
    final doc = await _open(f);
    final n = doc.pages.count;
    final font = PdfStandardFont(PdfFontFamily.helvetica, 10);
    for (var i = 0; i < n; i++) {
      final page = doc.pages[i];
      final s = 'Page ${i + 1} of $n';
      final w = font.measureString(s).width;
      page.graphics.drawString(s, font,
          brush: PdfBrushes.dimGray,
          bounds: Rect.fromLTWH((page.size.width - w) / 2, page.size.height - 28, w, 14));
    }
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }

  static Future<List<int>> protect(File f, String password) async {
    if (password.length < 4) throw OpError('Use a password of at least 4 characters');
    final doc = await _open(f);
    doc.security.algorithm = PdfEncryptionAlgorithm.aesx256Bit;
    doc.security.userPassword = password;
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }

  static Future<List<int>> compress(File f) async {
    final doc = await _open(f);
    doc.compressionLevel = PdfCompressionLevel.best;
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }

  static Future<List<int>> imagesToPdf(List<File> images) async {
    if (images.isEmpty) throw OpError('Choose at least one image');
    final doc = PdfDocument();
    doc.pageSettings.size = PdfPageSize.a4;
    doc.pageSettings.margins.all = 20;
    for (final f in images) {
      final bmp = PdfBitmap(await f.readAsBytes());
      final page = doc.pages.add();
      final c = page.getClientSize();
      final s = math.min(c.width / bmp.width, c.height / bmp.height);
      final w = bmp.width * s, h = bmp.height * s;
      page.graphics.drawImage(bmp, Rect.fromLTWH((c.width - w) / 2, (c.height - h) / 2, w, h));
    }
    final bytes = await doc.save();
    doc.dispose();
    return bytes;
  }
}
