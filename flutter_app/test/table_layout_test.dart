import 'package:danjays_blackjack_app/layout/table_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('landscape phone uses compact spacing', () {
    final layout = TableLayout.forSize(const Size(640, 360));
    expect(layout.isCompact, isTrue);
    expect(layout.contentPadding, 16);
    expect(layout.controlSpacing, 8);
  });

  test('large desktop window uses regular spacing', () {
    final layout = TableLayout.forSize(const Size(1280, 800));
    expect(layout.isCompact, isFalse);
    expect(layout.contentPadding, 24);
    expect(layout.controlSpacing, 12);
  });

  test('short resized desktop window stays compact', () {
    final layout = TableLayout.forSize(const Size(1100, 420));
    expect(layout.isCompact, isTrue);
  });

  test('unusable dimensions do not produce invalid spacing', () {
    final layout = TableLayout.forSize(const Size(0, 0));
    expect(layout.isCompact, isTrue);
    expect(layout.contentPadding, greaterThan(0));
  });
}
