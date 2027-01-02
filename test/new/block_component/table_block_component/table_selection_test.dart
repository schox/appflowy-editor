import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// A table's cells are stored a column at a time. With `deleteAcrossBlocks` set,
// a selection reaches them by where they are.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A line, a table of three rows and three columns whose cells say where they
  /// are, and a line.
  EditorState stateOf({bool selectsCells = true}) {
    final editorState = EditorState(
      document: Document(
        root: pageNode(
          children: [
            paragraphNode(text: 'above'),
            TableNode.fromList([
              for (var col = 0; col < 3; col++)
                [for (var row = 0; row < 3; row++) 'r${row}c$col'],
            ]).node,
            paragraphNode(text: 'below'),
          ],
        ),
      ),
    );
    if (selectsCells) editorState.deleteAcrossBlocks = (_, __) => false;
    return editorState;
  }

  Position inCell(int row, int col, int offset) =>
      Position(path: [1, col * 3 + row, 0], offset: offset);

  List<String> selected(EditorState editorState) => [
        for (final node in editorState.getNodesInSelection(
          editorState.selection!.normalized,
        ))
          if (node.delta case final delta?) delta.toPlainText(),
      ];

  test('from one cell to another is the block between them, whole', () {
    final editorState = stateOf();
    for (final (from, to) in [
      (inCell(0, 1, 2), inCell(1, 2, 1)),
      (inCell(1, 2, 1), inCell(0, 1, 2)),
    ]) {
      editorState.selection = Selection(start: from, end: to);
      expect(selected(editorState),
          unorderedEquals(['r0c1', 'r1c1', 'r0c2', 'r1c2']));
      expect(
        editorState.selection!.normalized,
        Selection(start: inCell(0, 1, 0), end: inCell(1, 2, 4)),
      );
    }
    // From the bottom left to the top right too, which is stored the other way.
    editorState.selection =
        Selection(start: inCell(1, 1, 0), end: inCell(0, 2, 4));
    expect(selected(editorState),
        unorderedEquals(['r0c1', 'r1c1', 'r0c2', 'r1c2']));
  });

  test('across the edge of a table is its cells row by row', () {
    final editorState = stateOf()
      ..selection = Selection(
        start: inCell(1, 1, 2),
        end: Position(path: [2], offset: 3),
      );
    expect(
      selected(editorState),
      ['r1c1', 'r1c2', 'r2c0', 'r2c1', 'r2c2', 'below'],
    );
    editorState.selection = Selection(
      start: Position(path: [0], offset: 2),
      end: inCell(1, 1, 2),
    );
    expect(selected(editorState),
        ['above', 'r0c0', 'r0c1', 'r0c2', 'r1c0', 'r1c1']);
  });

  test('without the function, it goes by how the cells are stored', () {
    final editorState = stateOf(selectsCells: false);
    final selection = Selection(start: inCell(0, 1, 2), end: inCell(0, 2, 1));
    editorState.selection = selection;
    expect(editorState.selection, selection);
    expect(
        selected(editorState), containsAll(['r0c1', 'r1c1', 'r2c1', 'r0c2']));
  });

  test('Backspace after Select all leaves an empty line', () async {
    final editorState = stateOf();
    final before = editorState.document.toJson();
    // It's done once a frame is drawn, and nothing is drawn here.
    unawaited(
      editorState.updateSelectionWithReason(
        Selection(
          start: Position(path: [0]),
          end: Position(path: [2], offset: 5),
        ),
        reason: SelectionUpdateReason.selectAll,
      ),
    );
    expect(backspaceCommand.execute(editorState), KeyEventResult.handled);
    await Future<void>.delayed(Duration.zero);
    expect(editorState.document.root.children.length, 1);
    expect(editorState.getNodeAtPath([0])!.delta!.toPlainText(), '');
    editorState.undoManager.undo();
    expect(editorState.document.toJson(), before);
  });

  test('the function is asked before such a selection is deleted', () async {
    final asked = <Selection>[];
    final editorState = stateOf()
      ..deleteAcrossBlocks = (_, selection) {
        asked.add(selection);
        return true;
      };
    final before = editorState.document.toJson();
    final selection =
        Selection(start: inCell(1, 1, 2), end: Position(path: [2], offset: 3));
    await editorState.deleteSelection(selection);
    expect(asked, [selection]);
    expect(editorState.document.toJson(), before);

    // Not within one cell, nor over ordinary lines.
    await editorState.deleteSelection(
      Selection(start: inCell(0, 0, 0), end: inCell(0, 0, 2)),
    );
    expect(asked.length, 1);
    expect(editorState.getNodeAtPath([1, 0, 0])!.delta!.toPlainText(), 'c0');
  });

  test('when it says no, the editor deletes as it does without it', () async {
    final documents = <Map<String, Object>>[];
    for (final selectsCells in [true, false]) {
      final editorState = stateOf(selectsCells: selectsCells);
      await editorState.deleteSelection(
        Selection(
          start: Position(path: [0], offset: 2),
          end: Position(path: [2], offset: 3),
        ),
      );
      documents.add(editorState.document.toJson());
    }
    expect(documents.first, documents.last);
  });
}
