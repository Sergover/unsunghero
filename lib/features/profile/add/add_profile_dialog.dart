import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/home/widget/hero_button.dart';
import 'package:hiddify/features/profile/add/add_profile_modal.dart';
import 'package:hiddify/features/profile/add/widgets/fix_btns.dart';
import 'package:hiddify/features/profile/add/widgets/loading.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// "Add profile" as a card in the middle of the screen: four big tiles with their full names
/// (clipboard, file, QR on a phone, by hand), the manual form in the same card.
class AddProfileDialog extends HookConsumerWidget {
  const AddProfileDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final isLoading = ref.watch(addProfileNotifierProvider).isLoading;
    final page = ref.watch(addProfilePageNotifierProvider);
    ref.listen(addProfileNotifierProvider, (previous, next) {
      if (next case AsyncData(value: final _?)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
        });
      }
    });
    final notifier = ref.read(addProfileNotifierProvider.notifier);

    return Dialog(
      backgroundColor: const Color(0xFF1B1E26),
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: isLoading
              ? const SizedBox(height: 220, child: ProfileLoading())
              : switch (page) {
                  AddProfilePages.manual => SizedBox(
                    height: 380,
                    child: Theme(
                      data: Theme.of(context).copyWith(brightness: Brightness.dark),
                      child: const AddProfileManual(),
                    ),
                  ),
                  AddProfilePages.options => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              t.pages.profiles.add,
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.white70),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                      const Gap(6),
                      Text(
                        t.pages.home.accessLinkMsg,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                      ),
                      const Gap(18),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _Tile(
                            key: const ValueKey('add_from_clipboard_button'),
                            icon: Icons.content_paste_rounded,
                            label: t.common.clipboard,
                            onTap: () async {
                              final text = await Clipboard.getData(Clipboard.kTextPlain).then((v) => v?.text ?? '');
                              notifier.addClipboard(text);
                            },
                          ),
                          _Tile(
                            key: const ValueKey('add_from_file_button'),
                            icon: Icons.insert_drive_file_rounded,
                            label: t.common.file,
                            onTap: () async {
                              final result = await pickProfileFile();
                              if (result == null) return;
                              final picked = result.files.single;
                              var bytes = picked.bytes;
                              if (bytes == null) {
                                final path = picked.path;
                                if (path == null) return;
                                final file = File(path);
                                if (!await file.exists()) return;
                                bytes = await file.readAsBytes();
                              }
                              if (picked.extension?.toLowerCase() == 'zip') {
                                notifier.addArchive(
                                  bytes,
                                  name: picked.name.replaceFirst(RegExp(r'\.zip$', caseSensitive: false), ''),
                                );
                              } else {
                                notifier.addClipboard(decodeTextBytes(bytes));
                              }
                            },
                          ),
                          if (!PlatformUtils.isDesktop)
                            _Tile(
                              key: const ValueKey('add_by_qr_code_button'),
                              icon: Icons.qr_code_scanner_rounded,
                              label: t.common.qrCode,
                              onTap: () async {
                                final text = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
                                if (text == null) return;
                                notifier.addClipboard(text);
                              },
                            ),
                          _Tile(
                            key: const ValueKey('add_manually_button'),
                            icon: Icons.add_rounded,
                            label: t.common.manually,
                            onTap: () => ref.read(addProfilePageNotifierProvider.notifier).goManual(),
                          ),
                        ],
                      ),
                    ],
                  ),
                },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HeroColors.cream,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 164,
          height: 124,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: HeroColors.navy),
              const Gap(10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: HeroColors.navy, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
