import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home/widget/hero_button.dart';
import 'package:hiddify/features/home/widget/status_card.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_delay_indicator.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The home page: the hero in the middle of a dark field, light around him while the protection
/// is on; the location and the speed under him; a gear in the corner for everything else.
class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final look = heroLookOf(ref.watch(connectionNotifierProvider));
    final hasProfile = ref.watch(hasAnyProfileProvider).valueOrNull ?? false;

    return Scaffold(
      backgroundColor: HeroColors.night,
      appBar: AppBar(
        backgroundColor: const Color(0xFF15171C),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            Assets.images.logo.svg(height: 24),
            const Gap(8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: t.common.appTitle),
                  const TextSpan(text: " "),
                  const WidgetSpan(child: AppVersionLabel(), alignment: PlaceholderAlignment.middle),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!hasProfile)
            Semantics(
              key: const ValueKey("profile_add_button"),
              label: t.pages.profiles.add,
              child: IconButton(
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
              ),
            ),
          PopupMenuButton<String>(
            tooltip: t.pages.settings.title,
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
            onSelected: (route) => context.goNamed(route),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'settings', child: Text(t.pages.settings.title)),
              PopupMenuItem(value: 'logs', child: Text(t.pages.logs.title)),
              PopupMenuItem(value: 'about', child: Text(t.pages.about.title)),
            ],
          ),
          const Gap(8),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // the field: dark at the edges, light round the hero; the light reaches further while
          // the protection is on
          RepaintBoundary(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                gradient: look.isOn
                    ? const RadialGradient(
                        center: Alignment(0, -.2),
                        radius: 1.05,
                        colors: [
                          HeroColors.cream,
                          HeroColors.cream,
                          Color(0xFFD9D3C4),
                          HeroColors.haze,
                          HeroColors.dusk,
                        ],
                        stops: [0, .36, .62, .86, 1],
                      )
                    : const RadialGradient(
                        center: Alignment(0, -.2),
                        radius: .55,
                        colors: [
                          HeroColors.cream,
                          Color(0xFFE6E0D2),
                          HeroColors.haze,
                          HeroColors.dusk,
                          HeroColors.night,
                        ],
                        stops: [0, .24, .52, .78, 1],
                      ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  HeroConnectionButton(size: constraints.maxWidth < 420 ? 180 : 200),
                                  const Gap(8),
                                  const ActiveProxyDelayIndicator(),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: StatusCard(look: look),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppVersionLabel extends HookConsumerWidget {
  const AppVersionLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final version = ref.watch(appInfoProvider).requireValue.presentVersion;
    if (version.isBlank) return const SizedBox();

    return Semantics(
      label: t.common.version,
      button: false,
      child: Container(
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          version,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
