import 'package:flutter/widgets.dart';

/// The semantic meaning of a toast.
enum ToastType {
  /// A successful operation.
  success,

  /// A failed operation.
  error,

  /// A non-fatal, attention-worthy condition.
  warning,

  /// Neutral information.
  info,

  /// An informational toast with an action pill, such as "Sign up".
  guestPrompt,
}

/// Where the toast is anchored on screen.
enum ToastPosition {
  /// Anchor near the top of the screen and swipe upward to dismiss.
  top,

  /// Anchor near the bottom of the screen and swipe downward to dismiss.
  bottom,
}

/// Immutable global styling and timing defaults for toasts.
@immutable
class ToastConfig {
  /// Creates a toast configuration.
  const ToastConfig({
    this.position = ToastPosition.top,
    this.duration = const Duration(seconds: 4),
    this.animationDuration = const Duration(milliseconds: 260),
    this.curve = Curves.easeOutCubic,
    this.reverseCurve = Curves.easeInCubic,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
    this.enableBlur = false,
    this.blurSigma = 10,
    this.elevation = 8,
    this.successColor = const Color(0xFF059669),
    this.errorColor = const Color(0xFFDC2626),
    this.warningColor = const Color(0xFFD97706),
    this.infoColor = const Color(0xFF2563EB),
    this.guestPromptColor = const Color(0xFF7C3AED),
    this.backgroundColor = const Color(0xFF111827),
    this.textColor = const Color(0xFFFFFFFF),
    this.actionTextColor = const Color(0xFFFFFFFF),
    this.maxWidth = 420,
  });

  /// Screen edge used for the toast.
  final ToastPosition position;

  /// How long the toast stays visible before it dismisses itself.
  final Duration duration;

  /// Duration of the entry and exit animation.
  final Duration animationDuration;

  /// Curve used for the entry animation.
  final Curve curve;

  /// Curve used for the exit animation.
  final Curve reverseCurve;

  /// Corner radius of the toast surface.
  final BorderRadius borderRadius;

  /// Outer margins from the screen edge.
  final EdgeInsets margin;

  /// Inner padding of the toast surface.
  final EdgeInsets padding;

  /// Whether to blur content behind the toast.
  final bool enableBlur;

  /// Gaussian blur radius when [enableBlur] is true.
  final double blurSigma;

  /// Shadow elevation used for the toast surface.
  final double elevation;

  /// Accent color for [ToastType.success].
  final Color successColor;

  /// Accent color for [ToastType.error].
  final Color errorColor;

  /// Accent color for [ToastType.warning].
  final Color warningColor;

  /// Accent color for [ToastType.info].
  final Color infoColor;

  /// Accent color for [ToastType.guestPrompt].
  final Color guestPromptColor;

  /// Main background color of the toast surface.
  final Color backgroundColor;

  /// Message text color.
  final Color textColor;

  /// Action pill text color.
  final Color actionTextColor;

  /// Maximum width of the toast surface.
  final double maxWidth;

  /// Returns the accent color for [type].
  Color colorFor(ToastType type) {
    switch (type) {
      case ToastType.success:
        return successColor;
      case ToastType.error:
        return errorColor;
      case ToastType.warning:
        return warningColor;
      case ToastType.info:
        return infoColor;
      case ToastType.guestPrompt:
        return guestPromptColor;
    }
  }

  /// Returns a compact glyph used as the leading badge.
  String glyphFor(ToastType type) {
    switch (type) {
      case ToastType.success:
        return '✓';
      case ToastType.error:
        return '✕';
      case ToastType.warning:
        return '!';
      case ToastType.info:
        return 'i';
      case ToastType.guestPrompt:
        return '★';
    }
  }

  /// Creates a copy with the provided fields replaced.
  ToastConfig copyWith({
    ToastPosition? position,
    Duration? duration,
    Duration? animationDuration,
    Curve? curve,
    Curve? reverseCurve,
    BorderRadius? borderRadius,
    EdgeInsets? margin,
    EdgeInsets? padding,
    bool? enableBlur,
    double? blurSigma,
    double? elevation,
    Color? successColor,
    Color? errorColor,
    Color? warningColor,
    Color? infoColor,
    Color? guestPromptColor,
    Color? backgroundColor,
    Color? textColor,
    Color? actionTextColor,
    double? maxWidth,
  }) {
    return ToastConfig(
      position: position ?? this.position,
      duration: duration ?? this.duration,
      animationDuration: animationDuration ?? this.animationDuration,
      curve: curve ?? this.curve,
      reverseCurve: reverseCurve ?? this.reverseCurve,
      borderRadius: borderRadius ?? this.borderRadius,
      margin: margin ?? this.margin,
      padding: padding ?? this.padding,
      enableBlur: enableBlur ?? this.enableBlur,
      blurSigma: blurSigma ?? this.blurSigma,
      elevation: elevation ?? this.elevation,
      successColor: successColor ?? this.successColor,
      errorColor: errorColor ?? this.errorColor,
      warningColor: warningColor ?? this.warningColor,
      infoColor: infoColor ?? this.infoColor,
      guestPromptColor: guestPromptColor ?? this.guestPromptColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      textColor: textColor ?? this.textColor,
      actionTextColor: actionTextColor ?? this.actionTextColor,
      maxWidth: maxWidth ?? this.maxWidth,
    );
  }
}
