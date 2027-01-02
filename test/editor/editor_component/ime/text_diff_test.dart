import 'package:appflowy_editor/src/editor/editor_component/service/ime/text_diff.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Diff', () {
    test('Diff()', () {
      final diff = Diff(0, 'elcome', 'welcome');

      const str = 'Diff[0, "elcome", "welcome"]';
      expect(diff.toString(), str);
    });

    test('getDiff', () {
      const oldText = 'elcome';
      const newText = 'Welcome';

      final diff = getDiff(oldText, newText, 0);
      expect(diff.toString(), 'Diff[0, "", "W"]');
    });

    test('getDiff for Chinese', () {
      const oldText = '一个';
      const newText = '一个两个';

      final diff = getDiff(oldText, newText, 0);
      expect(diff.toString(), 'Diff[2, "", "两个"]');
    });

    test('getTextEditingDeltas insertion', () {
      const oldValue = TextEditingValue(text: 'elcome');
      const newValue = TextEditingValue(text: 'Welcome');

      final deltas = getTextEditingDeltas(oldValue, newValue);
      expect(deltas.length, 1);
      expect(deltas.first is TextEditingDeltaInsertion, true);
    });

    test('getTextEditingDeltas insertion & deletion', () {
      const oldValue = TextEditingValue(text: 'elcome');
      const newValue = TextEditingValue(text: 'Welcom');

      final deltas = getTextEditingDeltas(oldValue, newValue);
      expect(deltas.length, 1);
      expect(deltas.first is TextEditingDeltaReplacement, true);
    });

    test('getTextEditingDeltas null oldValue', () {
      const newValue = TextEditingValue(text: 'Welcom');

      final deltas = getTextEditingDeltas(null, newValue);
      expect(deltas.length, 1);
      expect(deltas.first is TextEditingDeltaNonTextUpdate, true);
    });

    test('getTextEditingDeltas no change', () {
      const oldValue = TextEditingValue(text: 'Welcome');
      const newValue = TextEditingValue(text: 'Welcome');

      final deltas = getTextEditingDeltas(oldValue, newValue);
      expect(deltas.length, 1);
      expect(deltas.first is TextEditingDeltaNonTextUpdate, true);
    });

    test('getTextEditingDeltas over the whole selection', () {
      // "5" typed over "500\n10" looks as if only "00\n10" was deleted.
      const oldValue = TextEditingValue(
        text: 'a 500\n10 b',
        selection: TextSelection(baseOffset: 2, extentOffset: 8),
      );
      const newValue = TextEditingValue(
        text: 'a 5 b',
        selection: TextSelection.collapsed(offset: 3),
      );

      final deltas =
          getTextEditingDeltas(oldValue, newValue, replacesSelection: true);
      expect(deltas.length, 1);
      final delta = deltas.first as TextEditingDeltaReplacement;
      expect(delta.replacementText, '5');
      expect(delta.replacedRange, const TextRange(start: 2, end: 8));

      // Without that, it's the smallest change, as it was.
      expect(
        getTextEditingDeltas(oldValue, newValue).first
            is TextEditingDeltaDeletion,
        true,
      );
    });

    test('getSelectionDiff when something else changed', () {
      const oldValue = TextEditingValue(
        text: 'one two three',
        selection: TextSelection(baseOffset: 4, extentOffset: 7),
      );
      expect(
        getSelectionDiff(oldValue, const TextEditingValue(text: 'on x three')),
        null,
      );
      expect(
        getSelectionDiff(oldValue, const TextEditingValue(text: 'one three')),
        null,
      );
    });
  });
}
