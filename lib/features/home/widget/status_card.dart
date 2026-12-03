import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/utils/ip_utils.dart';
import 'package:hiddify/features/home/widget/hero_button.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/proxy/keep_top/country_names.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/utils/number_formatters.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The card under the hero, in two halves: the location (flag, country, IP) on the left, which
/// opens the server list; the live speed and the ping on the right.
class StatusCard extends HookConsumerWidget {
  const StatusCard({super.key, required this.look});

  final HeroLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final on = look.isOn;
    final card = on ? ref.watch(activeProxyCardProvider) : null;
    final server = card?.server;
    final hasIp = server?.hasIp ?? false;
    final code = hasIp ? server!.ipinfo.countryCode : null;
    final country = code == null || code.isEmpty ? null : (countryNames[code.toUpperCase()] ?? code);
    final profileName = ref.watch(activeProfileProvider).valueOrNull?.name;

    final (download, upload) = ref.watch(
      statsNotifierProvider.select((stats) {
        final s = stats.valueOrNull;
        return s == null ? (0, 0) : (s.downlink.toInt(), s.uplink.toInt());
      }),
    );
    final delay = on ? ref.watch(activeProxyNotifierProvider.select((p) => p.valueOrNull?.urlTestDelay ?? 0)) : 0;
    final hasDelay = on && ConnectionConst.isValidDelay(delay);

    final bg = on ? Colors.white : Colors.white.withValues(alpha: .10);
    final fg = on ? HeroColors.navy : Colors.white.withValues(alpha: .85);
    final muted = fg.withValues(alpha: .7);
    final line = on ? const Color(0xFFECE7DB) : Colors.white.withValues(alpha: .14);
    final titleStyle = theme.textTheme.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w600);
    final smallStyle = theme.textTheme.bodyMedium?.copyWith(color: muted);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: InkWell(
                onTap: on ? () => context.goNamed('proxies') : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 44,
                        child: code == null
                            ? DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: fg.withValues(alpha: on ? .08 : .18),
                                ),
                              )
                            : IPCountryFlag(countryCode: code, size: 44, radius: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              country ?? server?.name ?? profileName ?? t.pages.home.location,
                              style: titleStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              on
                                  ? (hasIp
                                        ? '${obscureIp(server!.ipinfo.ip)} · ${t.pages.home.secureChannel}'
                                        : t.pages.proxies.checkingIp)
                                  : t.pages.home.notConnected,
                              style: smallStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (on) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF34C759)),
                        ),
                        Icon(Icons.chevron_right_rounded, color: muted),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Text(t.pages.home.speed, style: titleStyle),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '↓ ${download.speed()}',
                            style: smallStyle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text('↑ ${upload.speed()}', style: smallStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    if (hasDelay)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(color: HeroColors.cream, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.network_check_rounded, size: 16, color: HeroColors.navy),
                            const SizedBox(width: 6),
                            Text('$delay ms', style: theme.textTheme.bodySmall?.copyWith(color: HeroColors.navy)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
