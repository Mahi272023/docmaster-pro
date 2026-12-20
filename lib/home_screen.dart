import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int tab) onOpen;
  const HomeScreen({super.key, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tiles = <(IconData, String, String, int)>[
      (Icons.document_scanner, 'Scan to PDF', 'Camera or gallery, auto-crop', 1),
      (Icons.build, 'PDF tools', 'Merge, split, lock, watermark', 2),
      (Icons.text_snippet, 'Image to text', 'English and Hindi OCR', 3),
      (Icons.folder, 'My files', 'Open, share, rename', 4),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('DocMaster Pro', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Scan, edit and convert documents. Your files stay on this phone.',
            style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [
            for (final t in tiles)
              Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onOpen(t.$4),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Icon(t.$1, size: 30, color: cs.primary),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(t.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        Text(t.$3, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                      ]),
                    ]),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
