import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../infra/testable_editor.dart';

// What's typed over several nodes, as a keyboard sends it: the whole of its
// text each time, in which the nodes are one piece.
void main() {
  Future<void> type(WidgetTester tester, String text) async {
    for (final letter in text.split('')) {
      final was = TextEditingValue.fromJSON(
        tester.testTextInput.editingState!.cast<String, dynamic>(),
      );
      final (start, end) = (was.selection.start, was.selection.end);
      final now = TextEditingValue(
        text: was.text.replaceRange(start, end, letter),
        selection: TextSelection.collapsed(offset: start + letter.length),
      );
      // The keyboard goes by its own text until the editor gives it another.
      tester.testTextInput.editingState = now.toJSON();
      tester.testTextInput.updateEditingValue(now);
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
    }
  }

  Future<TestableEditor> open(
    WidgetTester tester,
    List<Node> nodes,
    Selection selection,
  ) async {
    final editor = tester.editor;
    nodes.forEach(editor.addNode);
    await editor.startTesting();
    await editor.updateSelection(selection);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    return editor;
  }

  for (final backwards in [false, true]) {
    for (final letters in ['xyz', '500']) {
      testWidgets(
          '$letters over the end of a line, one, and the start of the next'
          '${backwards ? ', backwards' : ''}', (tester) async {
        final selection = Selection(
          start: Position(path: [0], offset: 4),
          end: Position(path: [2], offset: 2),
        );
        final editor = await open(
          tester,
          [
            for (final text in ['abc 500', 'middle', '10 after'])
              paragraphNode(text: text),
          ],
          backwards ? selection.reversed : selection,
        );
        await type(tester, letters);
        expect(editor.documentRootLen, 1);
        expect(
          editor.nodeAtPath([0])!.delta!.toPlainText(),
          'abc $letters after',
        );
        expect(
          editor.selection,
          Selection.collapsed(Position(path: [0], offset: 7)),
        );
        await editor.dispose();
      });
    }
  }
}
