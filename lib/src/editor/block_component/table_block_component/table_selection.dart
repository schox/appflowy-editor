import 'package:appflowy_editor/appflowy_editor.dart';

// Fork patch 6: what a selection reaches in a table.
//
// A table's cells are stored a column at a time, so the nodes between two
// cells of one row are the rest of the first one's column and the start of the
// other's. Here a selection from one cell to another is the block of cells
// between the two, whole, and one that goes into or out of a table reaches its
// cells as they're read, row by row.

/// The table's cell that [node] is or is in, or null.
Node? tableCellOf(Node? node) {
  for (var at = node; at != null; at = at.parent) {
    if (at.type == TableCellBlockKeys.type) return at;
  }
  return null;
}

/// The row and the column of a table's cell.
({int row, int col}) tableCellPlace(Node cell) => (
      row: cell.attributes[TableCellBlockKeys.rowPosition] as int? ?? 0,
      col: cell.attributes[TableCellBlockKeys.colPosition] as int? ?? 0,
    );

/// The cells at the two ends of a selection, in the order of the document:
/// null for an end that isn't in one.
({Node? first, Node? last}) _ends(Document document, Selection selection) {
  final normalized = selection.normalized;
  return (
    first: tableCellOf(document.nodeAtPath(normalized.start.path)),
    last: tableCellOf(document.nodeAtPath(normalized.end.path)),
  );
}

/// Whether [selection] goes from one cell to another of the same table.
bool isCellSelection(Document document, Selection selection) {
  if (selection.isSingle) return false;
  final (:first, :last) = _ends(document, selection);
  return first != null && last != null && first != last && first.parent == last.parent;
}

/// Whether [selection] has an end in a table's cell, and the other outside it.
bool isAcrossCellEdge(Document document, Selection selection) {
  if (selection.isSingle) return false;
  final (:first, :last) = _ends(document, selection);
  return first != last;
}

/// [selection], with the whole of the cells at its ends when it goes from one
/// cell to another.
Selection withWholeCells(Document document, Selection selection) {
  if (!isCellSelection(document, selection)) return selection;
  final (:first, :last) = _ends(document, selection);
  if (first!.children.isEmpty || last!.children.isEmpty) return selection;
  final start = first.children.first;
  final end = last.children.last;
  final whole = Selection(
    start: Position(path: start.path),
    end: Position(path: end.path, offset: end.delta?.length ?? 0),
  );
  return selection.isForward ? whole.reversed : whole;
}

/// Whether [selection] reaches a table's [cell], when one of its ends is in the
/// same table.
bool _reaches(Node cell, Node? first, Node? last) {
  final at = tableCellPlace(cell);
  if (first != null && last != null && first.parent == last.parent) {
    final (a, b) = (tableCellPlace(first), tableCellPlace(last));
    bool between(int i, int one, int other) => one < other ? i >= one && i <= other : i >= other && i <= one;
    return between(at.row, a.row, b.row) && between(at.col, a.col, b.col);
  }
  if (first != null && first.parent == cell.parent) {
    final a = tableCellPlace(first);
    return at.row > a.row || (at.row == a.row && at.col >= a.col);
  }
  final b = tableCellPlace(last!);
  return at.row < b.row || (at.row == b.row && at.col <= b.col);
}

/// The part of [node] that [selection] reaches, as a selection to draw: all of
/// it for a cell between the two ends, and null when it isn't reached.
Selection? selectionInNode(Document document, Node node, Selection selection) {
  final normalized = selection.normalized;
  final cell = normalized.isSingle ? null : tableCellOf(node);
  if (cell != null) {
    final (:first, :last) = _ends(document, normalized);
    final isInEndTable = [first, last].any((end) => end != null && end.parent == cell.parent);
    if (isInEndTable && first != last && cell != first && cell != last) {
      if (!_reaches(cell, first, last)) return null;
      final length = node.delta?.length;
      if (length == null) return null;
      return Selection.single(path: node.path, startOffset: 0, endOffset: length);
    }
  }
  return node.path.inSelection(normalized) ? normalized : null;
}

/// The cells of [table] that [selection] reaches, row by row: none when neither
/// of its ends is in it.
List<Node> cellsInSelection(Document document, Node table, Selection selection) {
  final (:first, :last) = _ends(document, selection);
  if (![first, last].any((end) => end != null && end.parent == table)) return const [];
  final cells = [for (final cell in table.children) if (_reaches(cell, first, last)) cell];
  int order(Node a, Node b) {
    final (p, q) = (tableCellPlace(a), tableCellPlace(b));
    return p.row != q.row ? p.row - q.row : p.col - q.col;
  }

  return cells..sort(order);
}

/// [nodes], those from one end of [selection] to the other as they're stored,
/// with the cells that it reaches in place of the ones that lie between. The
/// nodes at its ends are still the first and the last.
List<Node> withCellsInSelection(Document document, List<Node> nodes, Selection selection) {
  if (nodes.length < 2) return nodes;
  final (:first, :last) = _ends(document, selection);
  if (first == last) return nodes;
  final (start, end) = (nodes.first, nodes.last);
  final tables = {first?.parent, last?.parent}..remove(null);
  List<Node> inTable(Node? cell) => cell == null
      ? const []
      : [
          for (final reached in cellsInSelection(document, cell.parent!, selection))
            for (final child in reached.children)
              if (child != start && child != end && !(reached == first && child.path < start.path) && !(reached == last && child.path > end.path)) child,
        ];
  return [
    start,
    ...inTable(first),
    for (final node in nodes)
      if (node != start && node != end && !tables.contains(node) && !tables.contains(tableCellOf(node)?.parent)) node,
    if (last?.parent != first?.parent) ...inTable(last),
    end,
  ];
}
