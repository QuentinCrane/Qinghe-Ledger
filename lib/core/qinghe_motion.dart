import 'dart:ui';

import 'package:flutter/material.dart';

/// Central motion language for Qinghe Ledger.
///
/// Keep all structural transitions on the same durations and curves so page,
/// section, filter and data changes feel related rather than individually
/// animated.
abstract final class QingheMotion {
  static const Duration instant = Duration(milliseconds: 130);
  static const Duration small = Duration(milliseconds: 205);
  static const Duration section = Duration(milliseconds: 285);
  static const Duration page = Duration(milliseconds: 340);
  static const Duration pageReverse = Duration(milliseconds: 320);
  static const Duration data = Duration(milliseconds: 460);

  // Material 3 inspired curves. Keeping forward and reverse motion balanced
  // avoids the abrupt acceleration that previously made back navigation feel
  // like it was dropping frames even when the frame rate was stable.
  static const Curve enter = Cubic(.20, 0, 0, 1);
  static const Curve emphasized = Cubic(.20, 0, 0, 1);
  static const Curve exit = Cubic(.40, 0, .60, 1);

  static bool disabled(BuildContext context, {bool appReducedMotion = false}) {
    return appReducedMotion || MediaQuery.disableAnimationsOf(context);
  }

  static Duration resolve(
    BuildContext context,
    Duration value, {
    bool appReducedMotion = false,
  }) {
    return disabled(context, appReducedMotion: appReducedMotion)
        ? Duration.zero
        : value;
  }

  static double lerp(double begin, double end, double progress) {
    return lerpDouble(
          begin,
          end,
          progress.clamp(0.0, 1.0).toDouble(),
        ) ??
        end;
  }
}

/// A lightweight horizontal push used by all normal Material routes.
///
/// The previous implementation faded two full-screen routes at the same time.
/// That forced expensive offscreen compositing on chart-heavy pages and was the
/// main reason the reverse animation looked uneven. This transition only moves
/// composited layers and lets the framework snapshot routes when possible.
class QinghePageTransitionsBuilder extends PageTransitionsBuilder {
  const QinghePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst || MediaQuery.disableAnimationsOf(context)) return child;

    final primary = CurvedAnimation(
      parent: animation,
      curve: QingheMotion.enter,
      reverseCurve: QingheMotion.exit,
    );
    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: QingheMotion.enter,
      reverseCurve: QingheMotion.exit,
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(.045, 0),
        end: Offset.zero,
      ).animate(primary),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-.012, 0),
        ).animate(secondary),
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

/// Route with one timing profile across the app.
///
/// QinghePageRoute defaults are close, but using one explicit duration keeps
/// forward and back navigation consistent on every platform.
class QinghePageRoute<T> extends MaterialPageRoute<T> {
  QinghePageRoute({
    required WidgetBuilder builder,
    RouteSettings? settings,
    bool maintainState = true,
    bool fullscreenDialog = false,
  }) : super(
          builder: builder,
          settings: settings,
          maintainState: maintainState,
          fullscreenDialog: fullscreenDialog,
        );

  @override
  Duration get transitionDuration => QingheMotion.page;

  @override
  Duration get reverseTransitionDuration => QingheMotion.pageReverse;
}

/// Fade-through for same-level content such as analytics sections.
class QingheSectionSwitcher extends StatelessWidget {
  const QingheSectionSwitcher({
    super.key,
    required this.child,
    this.alignment = Alignment.topCenter,
    this.duration = QingheMotion.section,
    this.offset = const Offset(0, .025),
    this.animateSize = false,
    this.appReducedMotion = false,
  });

  final Widget child;
  final Alignment alignment;
  final Duration duration;
  final Offset offset;
  final bool animateSize;
  final bool appReducedMotion;

  @override
  Widget build(BuildContext context) {
    final actualDuration = QingheMotion.resolve(
      context,
      duration,
      appReducedMotion: appReducedMotion,
    );
    final switcher = AnimatedSwitcher(
      duration: actualDuration,
      reverseDuration: QingheMotion.resolve(
        context,
        QingheMotion.small,
        appReducedMotion: appReducedMotion,
      ),
      switchInCurve: QingheMotion.enter,
      switchOutCurve: QingheMotion.exit,
      layoutBuilder: (currentChild, previousChildren) {
        if (!animateSize) {
          // Large analytics/settings sections can contain several charts. Do
          // not keep the outgoing section alive and repaint both trees during
          // the whole transition.
          return Align(
            alignment: alignment,
            child: currentChild ?? const SizedBox.shrink(),
          );
        }
        return Stack(
          alignment: alignment,
          children: <Widget>[
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        );
      },
      transitionBuilder: (transitionChild, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: const Interval(.12, 1, curve: QingheMotion.enter),
          reverseCurve: QingheMotion.exit,
        );
        return FadeTransition(
          opacity: Tween<double>(begin: .82, end: 1).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(begin: offset, end: Offset.zero)
                .animate(curved),
            child: RepaintBoundary(child: transitionChild),
          ),
        );
      },
      child: child,
    );
    if (!animateSize) return switcher;
    return AnimatedSize(
      duration: actualDuration,
      curve: QingheMotion.emphasized,
      alignment: alignment,
      child: switcher,
    );
  }
}

/// Height + opacity presence transition for optional sections and empty states.
class QingheAnimatedPresence extends StatelessWidget {
  const QingheAnimatedPresence({
    super.key,
    required this.visible,
    required this.child,
    this.duration = QingheMotion.section,
    this.axisAlignment = -1,
    this.appReducedMotion = false,
  });

  final bool visible;
  final Widget child;
  final Duration duration;
  final double axisAlignment;
  final bool appReducedMotion;

  @override
  Widget build(BuildContext context) {
    final actualDuration = QingheMotion.resolve(
      context,
      duration,
      appReducedMotion: appReducedMotion,
    );
    return AnimatedSwitcher(
      duration: actualDuration,
      reverseDuration: QingheMotion.resolve(
        context,
        QingheMotion.small,
        appReducedMotion: appReducedMotion,
      ),
      switchInCurve: QingheMotion.enter,
      switchOutCurve: QingheMotion.exit,
      transitionBuilder: (transitionChild, animation) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: QingheMotion.enter,
          reverseCurve: QingheMotion.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: SizeTransition(
            sizeFactor: curved,
            axisAlignment: axisAlignment,
            child: transitionChild,
          ),
        );
      },
      child: visible
          ? KeyedSubtree(key: const ValueKey('visible'), child: child)
          : const SizedBox.shrink(key: ValueKey('hidden')),
    );
  }
}

/// Interpolates money values rather than replacing the string in one frame.
class QingheAnimatedMoney extends StatelessWidget {
  const QingheAnimatedMoney({
    super.key,
    required this.cents,
    required this.formatter,
    this.style,
    this.signed = false,
    this.textAlign,
    this.duration = QingheMotion.section,
    this.appReducedMotion = false,
  });

  final int cents;
  final String Function(int cents, bool signed) formatter;
  final TextStyle? style;
  final bool signed;
  final TextAlign? textAlign;
  final Duration duration;
  final bool appReducedMotion;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: cents.toDouble(),
      ),
      duration: QingheMotion.resolve(
        context,
        duration,
        appReducedMotion: appReducedMotion,
      ),
      curve: QingheMotion.enter,
      builder: (context, value, _) => Text(
        formatter(value.round(), signed),
        maxLines: 1,
        overflow: TextOverflow.visible,
        textAlign: textAlign,
        style: style,
      ),
    );
  }
}

/// Shared selection surface used for compact segmented navigation.
class QingheAnimatedSelection extends StatelessWidget {
  const QingheAnimatedSelection({
    super.key,
    required this.selected,
    required this.child,
    this.selectedColor,
    this.borderRadius = 13,
    this.appReducedMotion = false,
  });

  final bool selected;
  final Widget child;
  final Color? selectedColor;
  final double borderRadius;
  final bool appReducedMotion;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: QingheMotion.resolve(
        context,
        QingheMotion.small,
        appReducedMotion: appReducedMotion,
      ),
      curve: QingheMotion.emphasized,
      decoration: BoxDecoration(
        color: selected
            ? (selectedColor ?? scheme.surfaceContainerLowest)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: selected
              ? scheme.primary.withValues(alpha: .14)
              : Colors.transparent,
        ),
      ),
      child: child,
    );
  }
}
