import 'dart:ui';

import 'package:aves/model/settings/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Frosted glass surface used by the Snoop chrome (top bar, bottom navigation bar,
/// viewer overlays). It blurs whatever is painted underneath and adds a subtle
/// translucent gradient plus a hairline border, mimicking the iOS glass look.
/// Subtle branded backdrop (dark plum gradient + purple glow) so that the
/// frosted surfaces have something to refract even over empty areas.
class SnoopBackdrop extends StatelessWidget {
  const SnoopBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, .55],
          colors: [Color(0xFF170F2B), Color(0xFF0B0910)],
        ),
      ),
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1.1),
            radius: 1.2,
            colors: [Color(0x338028F8), Color(0x00000000)],
          ),
        ),
      ),
    );
  }
}

class SnoopGlass extends StatelessWidget {
  static const defaultRadius = BorderRadius.all(Radius.circular(20));
  static const _filter = ImageFilterConfig.blur(sigmaX: 24, sigmaY: 24);
  static final _identity = ImageFilter.matrix(Matrix4.identity().storage);

  final Widget child;
  final BorderRadius radius;
  final bool enabled;
  final Color? tint;

  const SnoopGlass({
    super.key,
    required this.child,
    this.radius = defaultRadius,
    this.enabled = true,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final allowBlur = context.select<Settings, bool>((v) => v.enableBlurEffect);
    final blurred = enabled && allowBlur;
    final overlay = tint ?? const Color(0xFFB79BFF);
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(
          color: Colors.white.withValues(alpha: .16),
          width: 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            overlay.withValues(alpha: .16),
            overlay.withValues(alpha: .05),
          ],
        ),
      ),
      child: child,
    );
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter.grouped(
        filter: blurred ? null : _identity,
        filterConfig: blurred ? _filter : null,
        child: content,
      ),
    );
  }
}