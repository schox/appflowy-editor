import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:appflowy_editor/src/editor/block_component/table_block_component/util.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../infra/testable_editor.dart';

void main() async {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('table_view.dart', () {
    testWidgets('row height changing base on cell height', (tester) async {
      final tableNode = TableNode.fromList([
        ['', ''],
        ['', ''],
      ]);
      final editor = tester.editor..addNode(tableNode.node);

      await editor.startTesting();
      await tester.pumpAndSettle();

      var row0beforeHeight = tableNode.getRowHeight(0);
      var row1beforeHeight = tableNode.getRowHeight(1);
      expect(row0beforeHeight == row1beforeHeight, true);

      var cell10 = getCellNode(tableNode.node, 1, 0)!;
      await editor.updateSelection(
        Selection.single(
          path: cell10.childAtIndexOrNull(0)!.path,
          startOffset: 0,
        ),
      );
      await editor.ime.insertText('aaaaaaaaa');

      final transaction = editor.editorState.transaction;
      tableNode.updateRowHeight(0, transaction: transaction);
      await editor.editorState.apply(transaction);

      expect(tableNode.getRowHeight(0) != row0beforeHeight, false);
      expect(tableNode.getRowHeight(0), cell10.children.first.rect.height + 8);
      expect(tableNode.getRowHeight(1), row1beforeHeight);
      expect(tableNode.getRowHeight(1) < tableNode.getRowHeight(0), false);
      await editor.dispose();
    });

    testWidgets('row height changing base on column width', (tester) async {
      final tableNode = TableNode.fromList([
        ['', ''],
        ['', ''],
      ]);
      final editor = tester.editor..addNode(tableNode.node);

      await editor.startTesting();
      await tester.pumpAndSettle();

      var row0beforeHeight = tableNode.getRowHeight(0);
      var row1beforeHeight = tableNode.getRowHeight(1);
      expect(row0beforeHeight == row1beforeHeight, true);

      var cell10 = getCellNode(tableNode.node, 1, 0)!;
      await editor.updateSelection(
        Selection.single(
          path: cell10.childAtIndexOrNull(0)!.path,
          startOffset: 0,
        ),
      );
      await editor.ime.insertText('aaaaaaaaa');

      Transaction transaction = editor.editorState.transaction;
      tableNode.updateRowHeight(0, transaction: transaction);
      await editor.editorState.apply(transaction);

      expect(tableNode.getRowHeight(0) != row0beforeHeight, false);
      expect(tableNode.getRowHeight(0), cell10.children.first.rect.height + 8);

      transaction = editor.editorState.transaction;
      tableNode.setColWidth(1, 302.5, transaction: transaction);
      await editor.editorState.apply(transaction);

      await tester.pumpAndSettle(const Duration(milliseconds: 300));

      expect(tableNode.getRowHeight(0), row0beforeHeight);
      await editor.dispose();
    });

    testWidgets('a row measured again is no step in undo', (tester) async {
      final tableNode = TableNode.fromList([
        ['one', 'two'],
        ['three', 'four'],
      ]);
      final editor = tester.editor..addNode(tableNode.node);
      await editor.startTesting();
      await tester.pumpAndSettle();
      final before = tableNode.getRowHeight(0);

      await editor.updateSelection(
        Selection.single(path: [0, 0, 0], startOffset: 3),
      );
      await editor.ime.insertText(' with more words than one line holds' * 3);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(tableNode.getRowHeight(0), greaterThan(before));

      editor.editorState.undoManager.undo();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(editor.nodeAtPath([0, 0, 0])!.delta!.toPlainText(), 'one');
      expect(editor.editorState.undoManager.undoStack.isEmpty, true);
      expect(editor.editorState.undoManager.redoStack.isNonEmpty, true);
      await editor.dispose();
    });
  });
}
