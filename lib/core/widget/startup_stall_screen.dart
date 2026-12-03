import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Shown instead of the app when the bootstrap stalls or fails before the first screen: the step
/// it stopped at, the error if any, and the in-memory log, with Copy and Share buttons, so the
/// report can leave a phone where nothing else of the app is reachable. No providers, no
/// translations: it must work when nothing else was set up.
class StartupStallScreen extends StatelessWidget {
  const StartupStallScreen({super.key, required this.step, required this.lines, this.error, this.version});

  /// the bootstrap step that was running
  final String step;
  final List<String> lines;
  final Object? error;
  final String? version;

  String get _report => [
    'UnsungHero startup report${version == null ? '' : ' ($version)'}',
    'stalled at: $step',
    if (error != null) 'error: $error',
    '',
    ...lines,
  ].join('\n');

  @override
  Widget build(BuildContext context) {
    const night = Color(0xFF101217);
    const cream = Color(0xFFF5F1E8);
    const navy = Color(0xFF1C2B4A);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(scaffoldBackgroundColor: night),
      home: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF15171C),
          title: const Text('UnsungHero'),
          actions: [
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _report));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied / Скопировано')));
                }
              },
            ),
            IconButton(
              tooltip: 'Share',
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: () => Share.share(_report, subject: 'UnsungHero startup report'),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: cream,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'The app could not start / Приложение не смогло запуститься',
                    style: TextStyle(color: navy, fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text('Stalled at: $step', style: const TextStyle(color: navy)),
                  if (error != null) ...[
                    const SizedBox(height: 4),
                    Text('$error', style: const TextStyle(color: Color(0xFFB3261E), fontSize: 13)),
                  ],
                  const SizedBox(height: 6),
                  const Text(
                    'Tap Share (top right) and send the report to help@unsunghero.bot. '
                    'Нажми «Поделиться» справа вверху и отправь отчёт на help@unsunghero.bot.',
                    style: TextStyle(color: navy, fontSize: 13),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SelectionArea(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: lines.length,
                  itemBuilder: (context, i) => Text(
                    lines[i],
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.white70),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
