import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const _night = Color(0xFF101217);
const _dusk = Color(0xFF23262E);
const _haze = Color(0xFF6F727E);
const _gold = Color(0xFFD9A93A);

/// The splash, from the tap until the app shows its first screen.
///
/// The platform's own launch image (the hero in a white circle on the night background) covers the
/// engine start; Flutter's very first frame is this same picture, drawn here, with the gold light
/// breathing round the hero while the app boots. It stays over the app ([cover]) until [remove], so
/// the home page never shows half built. Removed once.
abstract final class NativeSplash {
  static bool _removed = false;
  static final _showing = ValueNotifier(true);

  /// Draws the splash as the first frame, on every platform but web.
  static void preserve(WidgetsBinding binding) {
    if (kIsWeb) return;
    runApp(const _Splash());
  }

  /// The app, under the splash while it is up.
  static Widget cover(Widget app) => kIsWeb ? app : _SplashCover(child: app);

  /// Fades the splash out: the app is there.
  static void remove() {
    if (kIsWeb || _removed) return;
    _removed = true;
    _showing.value = false;
  }
}

/// The hero in a white circle on the dark field, a gold light breathing round him.
class _Splash extends StatefulWidget {
  const _Splash();

  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.1),
            radius: .7,
            colors: [_dusk, _night, _night],
            stops: [0, .6, 1],
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final a = .35 + .65 * Curves.easeInOut.transform(_pulse.value);
              return Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFFFFF),
                  boxShadow: [
                    BoxShadow(color: _gold.withValues(alpha: .18 * a), blurRadius: 90, spreadRadius: 30),
                    BoxShadow(color: _gold.withValues(alpha: .35 * a), blurRadius: 40, spreadRadius: 6),
                    BoxShadow(color: _haze.withValues(alpha: .25), blurRadius: 30, offset: const Offset(0, 14)),
                  ],
                ),
                child: child,
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Image.asset('assets/images/emblem.png', fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashCover extends StatefulWidget {
  const _SplashCover({required this.child});

  final Widget child;

  @override
  State<_SplashCover> createState() => _SplashCoverState();
}

class _SplashCoverState extends State<_SplashCover> {
  /// Out of the tree once faded, so it costs nothing afterwards.
  bool _gone = !NativeSplash._showing.value;

  @override
  Widget build(BuildContext context) {
    if (_gone) return widget.child;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          ValueListenableBuilder(
            valueListenable: NativeSplash._showing,
            builder: (context, showing, splash) => IgnorePointer(
              ignoring: !showing,
              child: AnimatedOpacity(
                opacity: showing ? 1 : 0,
                duration: const Duration(milliseconds: 350),
                onEnd: () => setState(() => _gone = true),
                child: splash,
              ),
            ),
            child: const _Splash(),
          ),
        ],
      ),
    );
  }
}
