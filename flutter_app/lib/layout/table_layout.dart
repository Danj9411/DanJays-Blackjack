import 'package:flutter/widgets.dart';

/// Screen measurements shared by future casino screens.
///
/// This class does not select a visual design or change gameplay. Screens can
/// use these values to stay usable in resizable windows and mobile landscape.
@immutable
class TableLayout {
  const TableLayout._({
    required this.isCompact,
    required this.contentPadding,
    required this.controlSpacing,
  });

  final bool isCompact;
  final double contentPadding;
  final double controlSpacing;

  /// A compact layout fits narrower or shorter viewports, including landscape
  /// phones and small desktop windows. Both dimensions matter in landscape.
  factory TableLayout.forSize(Size size) {
    final width = size.width.isFinite ? size.width : 0.0;
    final height = size.height.isFinite ? size.height : 0.0;
    final compact = width < 700 || height < 500;
    return TableLayout._(
      isCompact: compact,
      contentPadding: compact ? 16.0 : 24.0,
      controlSpacing: compact ? 8.0 : 12.0,
    );
  }

  factory TableLayout.of(BuildContext context) =>
      TableLayout.forSize(MediaQuery.sizeOf(context));
}
