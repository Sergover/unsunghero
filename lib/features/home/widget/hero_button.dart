import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// The UnsungHero palette of the home page.
abstract final class HeroColors {
  static const cream = Color(0xFFF5F1E8);
  static const navy = Color(0xFF1C2B4A);
  static const gold = Color(0xFFD9A93A);
  static const night = Color(0xFF101217);
  static const dusk = Color(0xFF23262E);
  static const haze = Color(0xFF6F727E);
  static const red = Color(0xFFFF453A);
}

/// What the button shows, one value per look.
enum HeroLook { loading, disconnected, connecting, waiting, noProxies, connected, hotReloading, disconnecting, failed }

/// One look per status the core reports.
HeroLook heroLookOf(AsyncValue<ConnectionStatus> status) => switch (status) {
  AsyncError() => HeroLook.failed,
  AsyncValue(valueOrNull: Disconnected(connectionFailure: _?)) => HeroLook.failed,
  AsyncValue(valueOrNull: Disconnected()) => HeroLook.disconnected,
  AsyncValue(valueOrNull: Connecting()) => HeroLook.connecting,
  AsyncValue(valueOrNull: Waiting()) => HeroLook.waiting,
  AsyncValue(valueOrNull: NoAvailableProxies()) => HeroLook.noProxies,
  AsyncValue(valueOrNull: HotReloading()) => HeroLook.hotReloading,
  AsyncValue(valueOrNull: Connected()) => HeroLook.connected,
  AsyncValue(valueOrNull: Disconnecting()) => HeroLook.disconnecting,
  _ => HeroLook.loading,
};

extension HeroLookX on HeroLook {
  /// The light around the hero is out: the page is dark and its text white.
  bool get isDark => !{HeroLook.connected, HeroLook.hotReloading}.contains(this);
  bool get isOn => this == HeroLook.connected || this == HeroLook.hotReloading;
  bool get isBusy =>
      {HeroLook.connecting, HeroLook.waiting, HeroLook.disconnecting, HeroLook.hotReloading}.contains(this);
}

/// The hero in a white circle: tap to connect or disconnect. While connected, gold rays turn
/// slowly round it and a gold ring breathes, the protective field.
class HeroConnectionButton extends HookConsumerWidget {
  const HeroConnectionButton({super.key, this.size = 240});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final status = ref.watch(connectionNotifierProvider);
    final look = heroLookOf(status);
    final reduce = ref.watch(Preferences.reduceAnimations);

    final onTap = switch (status) {
      AsyncData(value: Disconnected()) || AsyncError() => () => _connect(ref),
      AsyncData(value: Connected() || Waiting() || NoAvailableProxies() || Connecting() || HotReloading()) =>
        () => ref.read(connectionNotifierProvider.notifier).toggleConnection(),
      _ => null,
    };
    final failure = switch (status) {
      AsyncError(:final ConnectionFailure error) => error,
      AsyncValue(valueOrNull: Disconnected(connectionFailure: final failure?)) => failure,
      _ => null,
    };

    final spin = useAnimationController(duration: const Duration(seconds: 28));
    final pulse = useAnimationController(duration: const Duration(milliseconds: 2600));
    useEffect(() {
      if (look.isOn && !reduce) {
        spin.repeat();
        pulse.repeat(reverse: true);
      } else {
        spin.stop();
        pulse.stop();
        if (look.isOn) pulse.value = 1;
      }
      return null;
    }, [look.isOn, reduce]);

    final label = switch (look) {
      HeroLook.loading => "",
      HeroLook.disconnected => t.pages.home.off,
      HeroLook.connecting => t.connection.connecting,
      HeroLook.waiting => t.connection.waiting,
      HeroLook.noProxies => t.connection.noAvailableProxies,
      HeroLook.connected => t.pages.home.protected,
      HeroLook.hotReloading => t.connection.hotReloading,
      HeroLook.disconnecting => t.connection.disconnecting,
      HeroLook.failed => t.connection.failed,
    };
    final textColor = look.isDark ? Colors.white : HeroColors.navy;
    final hintColor = look.isDark ? Colors.white.withValues(alpha: .78) : HeroColors.navy.withValues(alpha: .7);

    final field = size * 1.1; // how far the rays reach past the circle
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size + field,
          height: size + field,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // the light round the hero, always centred on him: small while off, wide while on
              AnimatedContainer(
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOut,
                width: look.isOn ? size * 4.2 : size * 2.6,
                height: look.isOn ? size * 4.2 : size * 2.6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: look.isOn
                        ? const [
                            HeroColors.cream,
                            HeroColors.cream,
                            Color(0xFFD9D3C4),
                            HeroColors.haze,
                            Color(0x00101217),
                          ]
                        : const [
                            HeroColors.cream,
                            Color(0xFFE6E0D2),
                            HeroColors.haze,
                            HeroColors.dusk,
                            Color(0x00101217),
                          ],
                    stops: look.isOn ? const [0, .3, .55, .8, 1] : const [0, .22, .5, .78, 1],
                  ),
                ),
              ),
              if (look.isOn) ...[
                RotationTransition(
                  turns: spin,
                  child: CustomPaint(
                    size: Size.square(size + field),
                    painter: _RaysPainter(inner: size / 2 + 4, outer: (size + field) / 2),
                  ),
                ),
                AnimatedBuilder(
                  animation: pulse,
                  builder: (context, _) {
                    final a = .55 + .45 * Curves.easeInOut.transform(pulse.value);
                    return Container(
                      width: size + 32,
                      height: size + 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: HeroColors.gold.withValues(alpha: .6 * a), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: HeroColors.gold.withValues(alpha: .32 * a),
                            blurRadius: 44,
                            spreadRadius: 12,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              if (look.isBusy)
                SizedBox(
                  width: size + 12,
                  height: size + 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: look == HeroLook.disconnecting ? HeroColors.haze : HeroColors.gold,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              if (look == HeroLook.failed || look == HeroLook.noProxies)
                Container(
                  width: size + 12,
                  height: size + 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: HeroColors.red.withValues(alpha: .8), width: 3),
                  ),
                ),
              Semantics(
                button: true,
                label: look.isOn ? t.connection.disconnect : t.connection.connect,
                child: Material(
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 10,
                  shadowColor: HeroColors.navy.withValues(alpha: .35),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onTap,
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: Padding(
                        padding: EdgeInsets.all(size * .13),
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 300),
                          opacity: look.isOn ? 1 : (look.isBusy ? .8 : .55),
                          child: Assets.images.emblem.image(fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: textColor, fontWeight: FontWeight.w600),
        ),
        const Gap(14),
        // the one button people look for: it does the same as the hero
        FilledButton(
          key: const ValueKey("hero_action_button"),
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: look.isOn ? HeroColors.navy : HeroColors.gold,
            foregroundColor: look.isOn ? Colors.white : HeroColors.navy,
            padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 18),
            textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            shape: const StadiumBorder(),
          ),
          child: Text(switch (look) {
            HeroLook.connected || HeroLook.hotReloading => t.pages.home.turnOff,
            HeroLook.failed => t.connection.tapToRetry,
            HeroLook.disconnecting || HeroLook.connecting || HeroLook.waiting => t.connection.disconnect,
            _ => t.pages.home.turnOn,
          }),
        ),
        if (failure != null) ...[
          const Gap(10),
          GestureDetector(
            onTap: () => ref.read(dialogNotifierProvider.notifier).showCustomAlertFromErr(failure.present(t)),
            child: Text(
              t.connection.errorDetails,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: hintColor, decoration: TextDecoration.underline),
            ),
          ),
        ],
      ],
    );
  }

  /// Connects, or sends the user to add a profile when there is none.
  Future<void> _connect(WidgetRef ref) async {
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    if (ref.read(activeProfileProvider).valueOrNull == null) {
      await dialogs.showNoActiveProfile();
      ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
      return;
    }
    if (await dialogs.showExperimentalFeatureNotice()) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }
}

/// Gold rays from [inner] to [outer], fading out towards the edge.
class _RaysPainter extends CustomPainter {
  const _RaysPainter({required this.inner, required this.outer});
  final double inner;
  final double outer;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const n = 32;
    const rayWidth = 3 * math.pi / 180; // 3° of every 11.25°
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          HeroColors.gold.withValues(alpha: 0),
          HeroColors.gold.withValues(alpha: .38),
          HeroColors.gold.withValues(alpha: .34),
          HeroColors.gold.withValues(alpha: 0),
        ],
        stops: [inner / outer, (inner + 4) / outer, (inner + (outer - inner) * .45) / outer, 1],
      ).createShader(Rect.fromCircle(center: c, radius: outer));
    final rect = Rect.fromCircle(center: c, radius: outer);
    for (var i = 0; i < n; i++) {
      final start = i * 2 * math.pi / n;
      canvas.drawArc(rect, start, rayWidth, true, paint);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.inner != inner || old.outer != outer;
}
