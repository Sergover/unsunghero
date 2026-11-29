import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The access link (the subscription), the one thing a person sets up: paste a new one, scan it,
/// or refresh the one in use. The profile list itself stays out of sight.
class AccessLinkTile extends HookConsumerWidget {
  const AccessLinkTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final profile = ref.watch(activeProfileProvider).valueOrNull;
    final updating = profile != null && ref.watch(updateProfileNotifierProvider(profile.id)).isLoading;
    final l10n = MaterialLocalizations.of(context);

    Future<void> paste() async {
      final text = await Clipboard.getData(Clipboard.kTextPlain).then((value) => value?.text ?? '');
      await ref.read(addProfileNotifierProvider.notifier).addClipboard(text);
    }

    Future<void> scan() async {
      final text = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
      if (text == null) return;
      await ref.read(addProfileNotifierProvider.notifier).addClipboard(text);
    }

    final remote = profile is RemoteProfileEntity ? profile : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.vpn_key_rounded),
          title: Text(t.pages.home.accessLink),
          subtitle: Text(
            profile == null
                ? t.pages.home.noAccessLink
                : '${profile.name} · ${l10n.formatMediumDate(profile.lastUpdate)} ${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(profile.lastUpdate))}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: paste,
                icon: const Icon(Icons.content_paste_rounded, size: 18),
                label: Text(t.pages.home.paste),
              ),
              if (!PlatformUtils.isDesktop)
                OutlinedButton.icon(
                  onPressed: scan,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                  label: Text(t.common.qrCode),
                ),
              if (remote != null)
                OutlinedButton.icon(
                  onPressed: updating
                      ? null
                      : () => ref.read(updateProfileNotifierProvider(remote.id).notifier).updateProfile(remote),
                  icon: updating
                      ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.sync_rounded, size: 18),
                  label: Text(t.pages.home.refresh),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }
}
