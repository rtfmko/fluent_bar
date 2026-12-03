part of '../fluent_bar_theme.dart';

class _CupertinoBarTheme extends FluentBarTheme {
  const _CupertinoBarTheme();

  @override
  Widget closeIcon(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const Icon(FluentBarIcons.cupertinoClose);

  @override
  BorderRadius borderRadius(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => BorderRadius.circular(16);

  @override
  BoxDecoration boxDecoration(BuildContext context, FluentBarType type, FluentBarTheme theme, {FluentBarThemeMode? themeMode}) {
    final bool dark = _dark(context, type, themeMode);

    return BoxDecoration(
      color: theme.backgroundColor(context, type, themeMode: themeMode),
      borderRadius: theme.borderRadius(context, type, themeMode: themeMode),
      boxShadow: <BoxShadow>[BoxShadow(color: dark ? FluentBarColors.black.withValues(alpha: 0.4) : FluentBarColors.systemGrey2.withValues(alpha: 0.5), blurRadius: 16, offset: const Offset(0, 6))],
    );
  }

  @override
  Color backgroundColor(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) {
    if (type.backgroundColor != null) return type.backgroundColor!;

    final bool dark = _dark(context, type, themeMode);
    return FluentBarColors.systemBackground(dark: dark).withValues(alpha: 0.85);
  }

  @override
  Widget defaultIcon(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode, double? overrideSize}) {
    if (type.icon != null) return type.icon!;

    final double effectiveSize = overrideSize ?? iconSize(context, type, themeMode: themeMode);

    if (type.kind == FluentBarType.success) return Icon(FluentBarIcons.cupertinoSuccess, size: effectiveSize);
    if (type.kind == FluentBarType.error) return Icon(FluentBarIcons.cupertinoError, size: effectiveSize);
    if (type.kind == FluentBarType.warning) return Icon(FluentBarIcons.cupertinoWarning, size: effectiveSize);
    return Icon(FluentBarIcons.cupertinoInfo, size: effectiveSize);
  }

  @override
  TextStyle titleStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) {
    final bool dark = _dark(context, type, themeMode);
    return TextStyle(
      color: FluentBarColors.label(dark: dark),
      fontWeight: FontWeight.w600,
      fontSize: 14,
    );
  }

  @override
  TextStyle messageStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) {
    final bool dark = _dark(context, type, themeMode);
    return TextStyle(color: FluentBarColors.secondaryLabel(dark: dark), fontSize: 13);
  }

  @override
  TextStyle actionStyle(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) {
    final bool dark = _dark(context, type, themeMode);
    return TextStyle(
      color: FluentBarColors.activeBlue(dark: dark),
      fontWeight: FontWeight.w600,
      fontSize: 14,
    );
  }

  @override
  EdgeInsets? actionInternalPadding(BuildContext context, FluentBarType type, {FluentBarThemeMode? themeMode}) => const EdgeInsets.symmetric(horizontal: 12, vertical: 6);
}
