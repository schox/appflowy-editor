// https://github.com/singerdmx/flutter-quill/blob/master/lib/src/utils/delta.dart

import 'dart:math' as math;

import 'package:flutter/services.dart';

// Diff between two texts - old text and new text
class Diff {
  Diff(this.start, this.deleted, this.inserted);

  // Start index in old text at which changes begin.
  final int start;

  /// The deleted text
  final String deleted;

  // The inserted text
  final String inserted;

  @override
  String toString() {
    return 'Diff[$start, "$deleted", "$inserted"]';
  }
}

/* Get diff operation between old text and new text */
Diff getDiff(String oldText, String newText, int cursorPosition) {
  var end = oldText.length;
  final delta = newText.length - end;
  final limit = math.max(0, cursorPosition - delta);

  while (end > limit &&
      oldText[end - 1] == newText[end + delta - 1] &&
      !newText.startsWith(oldText)) {
    end--;
  }

  var start = 0;
  final startLimit = cursorPosition - math.max(0, delta);

  while (start < startLimit && oldText[start] == newText[start]) {
    start++;
  }

  final deleted = (start >= end) ? '' : oldText.substring(start, end);
  final inserted = newText.substring(start, end + delta);

  var i = 0;
  while (
      i < deleted.length && i < inserted.length && deleted[i] == inserted[i]) {
    i++;
  }

  return i != 0
      ? Diff(start + i, deleted.substring(i), inserted.substring(i))
      : Diff(start, deleted, inserted);
}

/// Fork patch 8: what took the place of the selection in [oldValue], when that's
/// all that changed, or null. Comparing the two texts can't always tell: "5"
/// typed over "500" looks as if only "00" was deleted.
Diff? getSelectionDiff(TextEditingValue oldValue, TextEditingValue newValue) {
  final selection = oldValue.selection;
  if (!selection.isValid || selection.isCollapsed) return null;
  final before = oldValue.text.substring(0, selection.start);
  final after = oldValue.text.substring(selection.end);
  final text = newValue.text;
  if (text.length < before.length + after.length ||
      !text.startsWith(before) ||
      !text.endsWith(after)) {
    return null;
  }
  return Diff(
    selection.start,
    selection.textInside(oldValue.text),
    text.substring(before.length, text.length - after.length),
  );
}

/// With [replacesSelection], a change that could be to what's selected is taken
/// as one: a selection over several blocks goes as a whole.
List<TextEditingDelta> getTextEditingDeltas(
  TextEditingValue? oldValue,
  TextEditingValue newValue, {
  bool replacesSelection = false,
}) {
  if (oldValue == null) {
    return [
      TextEditingDeltaNonTextUpdate(
        oldText: newValue.text,
        selection: newValue.selection,
        composing: newValue.composing,
      ),
    ];
  }
  final currentText = oldValue.text;
  final diff = (replacesSelection && currentText != newValue.text
          ? getSelectionDiff(oldValue, newValue)
          : null) ??
      getDiff(
        currentText,
        newValue.text,
        newValue.selection.extentOffset,
      );
  if (diff.inserted.isNotEmpty && diff.deleted.isEmpty) {
    return [
      TextEditingDeltaInsertion(
        oldText: currentText,
        textInserted: diff.inserted,
        insertionOffset: diff.start,
        selection: newValue.selection,
        composing: newValue.composing,
      ),
    ];
  } else if (diff.inserted.isEmpty && diff.deleted.isNotEmpty) {
    return [
      TextEditingDeltaDeletion(
        oldText: currentText,
        selection: newValue.selection,
        composing: newValue.composing,
        deletedRange: TextRange(
          start: diff.start,
          end: diff.start + diff.deleted.length,
        ),
      ),
    ];
  } else if (diff.inserted.isNotEmpty && diff.deleted.isNotEmpty) {
    return [
      TextEditingDeltaReplacement(
        oldText: currentText,
        selection: newValue.selection,
        composing: newValue.composing,
        replacementText: diff.inserted,
        replacedRange: TextRange(
          start: diff.start,
          end: diff.start + diff.deleted.length,
        ),
      ),
    ];
  } else if (diff.inserted.isEmpty && diff.deleted.isEmpty) {
    return [
      TextEditingDeltaNonTextUpdate(
        oldText: newValue.text,
        selection: newValue.selection,
        composing: newValue.composing,
      ),
    ];
  }
  throw UnsupportedError('Unknown diff: $diff');
}
