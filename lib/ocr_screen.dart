import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'storage.dart';
import 'ui.dart';

class OcrScreen extends StatefulWidget {
  const OcrScreen({super.key});
  @override
  State<OcrScreen> createState() => _OcrScreenState();
}

class _OcrScreenState extends State<OcrScreen> {
  // ML Kit's Devanagari model reads Hindi; Latin reads English.
  TextRecognitionScript _script = TextRecognitionScript.latin;
  File? _image;
  String _text = '';
  bool _busy = false;

  Future<void> _pick(ImageSource src) async {
    final x = await ImagePicker().pickImage(source: src, imageQuality: 95);
    if (x == null) return;
    setState(() {
      _image = File(x.path);
      _text = '';
      _busy = true;
    });
    final recognizer = TextRecognizer(script: _script);
    try {
      final r = await recognizer.processImage(InputImage.fromFilePath(x.path));
      if (!mounted) return;
      setState(() => _text = r.text);
      if (r.text.trim().isEmpty) showMsg(context, 'No text found. Try a sharper, well-lit photo or switch the language.');
    } catch (_) {
      if (mounted) showMsg(context, 'Could not read text from this image.');
    } finally {
      recognizer.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveTxt() async {
    final f = await saveFile('Text-${stamp()}.txt', utf8.encode(_text));
    if (mounted) showMsg(context, 'Saved ${f.uri.pathSegments.last}');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Image to text', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        SegmentedButton<TextRecognitionScript>(
          segments: const [
            ButtonSegment(value: TextRecognitionScript.latin, label: Text('English')),
            ButtonSegment(value: TextRecognitionScript.devanagiri, label: Text('Hindi')),
          ],
          selected: {_script},
          onSelectionChanged: (s) => setState(() => _script = s.first),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton.icon(onPressed: _busy ? null : () => _pick(ImageSource.camera), icon: const Icon(Icons.photo_camera), label: const Text('Camera'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: _busy ? null : () => _pick(ImageSource.gallery), icon: const Icon(Icons.photo_library), label: const Text('Gallery'))),
        ]),
        if (_image != null) ...[
          const SizedBox(height: 12),
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(_image!, height: 200, fit: BoxFit.cover)),
        ],
        if (_busy) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        if (_text.isNotEmpty) ...[
          const SizedBox(height: 12),
          SelectableText(_text),
          const SizedBox(height: 8),
          Row(children: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _text));
                if (mounted) showMsg(context, 'Copied');
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
            ),
            TextButton.icon(onPressed: _saveTxt, icon: const Icon(Icons.save_alt), label: const Text('Save as text')),
          ]),
        ],
      ],
    );
  }
}
