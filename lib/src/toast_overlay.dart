import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import 'toast_config.dart';

/// Animated overlay widget used by [ApiOverlayToast].
///
/// Exposed so tests and advanced callers can attach a
/// [GlobalKey<AnimatedToastOverlayState>] and call
/// [AnimatedToastOverlayState.dismiss] directly.
class AnimatedToastOverlay extends StatefulWidget {
  /// Creates an animated toast overlay.
  const AnimatedToastOverlay({
    super.key,
    required this.type,
    required this.message,
    required this.config,
    required this.onDismissed,
    this.actionLabel,
    this.onAction,
  });

  /// Semantic toast type.
  final ToastType type;

  /// Message shown in the toast.
  final String message;

  /// Styling and timing configuration.
  final ToastConfig config;

  /// Called after the exit animation completes.
  final VoidCallback onDismissed;

  /// Optional action pill label.
  final String? actionLabel;

  /// Called when the action pill is tapped.
  final VoidCallback? onAction;

  @override
  AnimatedToastOverlayState createState() => AnimatedToastOverlayState();
}

/// State for [AnimatedToastOverlay].
class AnimatedToastOverlayState extends State<AnimatedToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    final top = widget.config.position == ToastPosition.top;
    final begin = top ? const Offset(0, -0.35) : const Offset(0, 0.35);
    _controller = AnimationController(
      vsync: this,
      duration: widget.config.animationDuration,
    );
    final curved = CurvedAnimation(
      parent: _controller,
      curve: widget.config.curve,
      reverseCurve: widget.config.reverseCurve,
    );
    _slide = Tween<Offset>(begin: begin, end: Offset.zero).animate(curved);
    _fade = Tween<double>(begin: 0, end: 1).animate(curved);
    unawaited(_controller.forward());
  }

  /// Plays the exit animation and notifies the manager.
  Future<void> dismiss() async {
    if (!mounted || _dismissing) return;
    _dismissing = true;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = widget.config.position == ToastPosition.top;
    final accent = widget.config.colorFor(widget.type);

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: widget.config.backgroundColor,
        borderRadius: widget.config.borderRadius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0x33000000),
            blurRadius: widget.config.elevation * 2,
            offset: Offset(0, widget.config.elevation / 2),
          ),
        ],
      ),
      child: Padding(
        padding: widget.config.padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: const BorderRadius.all(Radius.circular(14)),
              ),
              child: Center(
                child: Text(
                  widget.config.glyphFor(widget.type),
                  style: TextStyle(
                    color: widget.config.textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.message,
                style: TextStyle(
                  color: widget.config.textColor,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
            ),
            if (widget.actionLabel != null && widget.actionLabel!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: GestureDetector(
                  onTap: () {
                    widget.onAction?.call();
                    unawaited(dismiss());
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(999),
                      ),
                    ),
                    child: Text(
                      widget.actionLabel!,
                      style: TextStyle(
                        color: widget.config.actionTextColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (widget.config.enableBlur) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: widget.config.blurSigma,
          sigmaY: widget.config.blurSigma,
        ),
        child: surface,
      );
    }

    return Positioned(
      left: 0,
      right: 0,
      top: top ? widget.config.margin.top : null,
      bottom: top ? null : widget.config.margin.bottom,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Align(
            alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.config.maxWidth),
              child: ClipRRect(
                borderRadius: widget.config.borderRadius,
                child: GestureDetector(
                  onVerticalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    final shouldDismiss = top
                        ? velocity < -350
                        : velocity > 350;
                    if (shouldDismiss) unawaited(dismiss());
                  },
                  onHorizontalDragEnd: (details) {
                    final velocity = (details.primaryVelocity ?? 0).abs();
                    if (velocity > 350) unawaited(dismiss());
                  },
                  child: surface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
