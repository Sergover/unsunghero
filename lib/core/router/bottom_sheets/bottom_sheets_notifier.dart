import 'package:flutter/material.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/bottom_sheets/widgets/quick_settings_modal.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_share_modal.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/connection/widget/connection_health_sheet.dart';
import 'package:hiddify/features/log/overview/logs_modals.dart';
import 'package:hiddify/features/profile/add/add_profile_dialog.dart';
import 'package:hiddify/features/profile/add/add_profile_modal.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_modal.dart';
import 'package:hiddify/utils/link_parsers.dart';

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'bottom_sheets_notifier.g.dart';

@riverpod
class BottomSheetsNotifier extends _$BottomSheetsNotifier {
  @override
  void build() {}

  Future<T?> _show<T>({required Widget child, required bool isScrollControlled}) async {
    final context = rootNavKey.currentContext;
    if (context == null) return null;
    // ref.read(popupCountNotifierProvider.notifier).increase();
    // showModalBottomSheet also gives the dimmed layer behind the sheet its screen reader label and hint
    return await showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      constraints: BottomSheetConst.boxConstraints,
      isScrollControlled: isScrollControlled,
      builder: (context) => ClipRRect(
        borderRadius: BottomSheetConst.borderRadius,
        child: Material(
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: child,
          ),
        ),
      ),
    ).then((value) {
      // ref.read(popupCountNotifierProvider.notifier).decrease();
      return value;
    });
  }

  /// The host the deep link would actually fetch from, for the confirmation
  /// message. [url] is the deep link itself (`hiddify://import/?url=...`), so
  /// its own host is always `import` — unwrap it to the subscription link first.
  String _deepLinkHost(String url) {
    final target = LinkParser.parse(url)?.url ?? url;
    final host = Uri.tryParse(target)?.host ?? '';
    return host.isNotEmpty ? host : target;
  }

  static bool _isOurHost(String host) {
    final h = host.toLowerCase();
    return h == 'unsunghero.bot' || h.endsWith('.unsunghero.bot') || h == 'voin.one' || h.endsWith('.voin.one');
  }

  /// Turns the protection on when a profile is there and nothing is running yet.
  Future<void> _connectIfIdle() async {
    if (ref.read(activeProfileProvider).valueOrNull == null) return;
    if (ref.read(connectionNotifierProvider).valueOrNull case Disconnected()) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }

  Future<void> showAddProfile({String? url, bool triggeredByDeepLink = false}) async {
    if (url != null && triggeredByDeepLink) {
      final host = _deepLinkHost(url);
      // Our own access links need no question: the page the bot opens is ours. Anything else
      // asks first (Zero-click SSRF).
      var isConfirmed = _isOurHost(host);
      if (!isConfirmed) {
        final t = ref.watch(translationsProvider).requireValue;
        isConfirmed = await ref
            .read(dialogNotifierProvider.notifier)
            .showConfirmation(
              title: t.dialogs.confirmation.addProfileByDeepLinkWarning.title,
              message: t.dialogs.confirmation.addProfileByDeepLinkWarning.message(host: host),
            );
      }
      if (isConfirmed) {
        await _show(isScrollControlled: true, child: AddProfileModal(url: url));
        // one tap on the page: the access is added and the protection goes on
        await _connectIfIdle();
      }
    } else if (url == null) {
      // the four ways to add a profile, as a card in the middle of the screen
      final context = rootNavKey.currentContext;
      if (context == null) return;
      ref.read(addProfilePageNotifierProvider.notifier).goOptions();
      await showDialog<void>(context: context, builder: (_) => const AddProfileDialog());
    } else {
      await _show(isScrollControlled: true, child: AddProfileModal(url: url));
    }
  }

  Future<void> showProfilesOverview() async => await _show(isScrollControlled: true, child: const ProfilesModal());

  Future<void> showQuickSettings() async => await _show(isScrollControlled: false, child: const QuickSettingsModal());

  Future<void> showLogsShare() async => await _show(isScrollControlled: false, child: const LogsShareModal());

  Future<void> showLogsRecent() async => await _show(isScrollControlled: false, child: const LogsRecentModal());

  Future<void> showConnectionHealth() async =>
      await _show(isScrollControlled: true, child: const ConnectionHealthSheet());

  Future<void> showAppListShare({
    required List<String> added,
    required List<String> removed,
    required Map<String, AppPackageInfo> apps,
  }) async => await _show(
    isScrollControlled: true,
    child: AppListShareModal(added: added, removed: removed, apps: apps),
  );
}
