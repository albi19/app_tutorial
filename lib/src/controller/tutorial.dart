library tutorial;

import 'dart:async';

import 'package:app_tutorial/src/models/tutorial_item.dart';
import 'package:app_tutorial/src/painter/painter.dart';
import 'package:flutter/material.dart';

/// Controls a single onboarding tutorial.
///
/// Create one instance per tutorial so that several independent tutorials can
/// coexist in the same app without sharing state:
///
/// ```dart
/// final homeTutorial = Tutorial();
/// final settingsTutorial = Tutorial();
///
/// homeTutorial.show(context, homeItems, onTutorialComplete: () {});
/// homeTutorial.skipAll();
/// ```
class Tutorial {
  final List<OverlayEntry> _entries = [];
  int _count = 0;
  OverlayEntry? _visibleEntry;
  OverlayState? _overlayState;
  Completer<void>? _tutorialCompleter;

  /// Whether this tutorial is currently being shown.
  bool get isActive => _tutorialCompleter != null;

  /// Index of the step currently displayed.
  int get currentIndex => _count;

  /// Total number of steps of the tutorial being shown.
  int get length => _entries.length;

  /// Shows the tutorial made of [children].
  ///
  /// The returned future completes once the tutorial ends, either because the
  /// last step was dismissed or because [skipAll] was called. [onTutorialComplete]
  /// is invoked in both cases.
  ///
  /// If this tutorial is already being shown, the running one is ended first.
  Future<void> show(
    BuildContext context,
    List<TutorialItem> children, {
    required VoidCallback onTutorialComplete,
  }) async {
    // End any tutorial still running on this instance.
    skipAll();

    if (children.isEmpty) {
      onTutorialComplete();
      return;
    }

    final size = MediaQuery.of(context).size;
    final overlayState = Overlay.of(context);
    _overlayState = overlayState;
    _count = 0;

    // Completes when the tutorial is finished or skipped.
    final tutorialCompleter = Completer<void>();
    _tutorialCompleter = tutorialCompleter;

    for (final element in children) {
      final offset = _capturePositionWidget(element.globalKey);
      final sizeWidget = _getSizeWidget(element.globalKey);
      _entries.add(
        OverlayEntry(
          builder: (context) {
            return GestureDetector(
              onTap: nextItem,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                body: Stack(
                  children: [
                    CustomPaint(
                      size: size,
                      painter: HolePainter(
                        shapeFocus: element.shapeFocus,
                        dx: offset.dx + (sizeWidget.width / 2),
                        dy: offset.dy + (sizeWidget.height / 2),
                        width: sizeWidget.width,
                        height: sizeWidget.height,
                        color: element.color,
                        borderRadius: element.borderRadius,
                        radius: element.radius,
                      ),
                    ),
                    element.child,
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    _showEntry(_entries[0]);

    // Wait until the tutorial is finished or skipped.
    await tutorialCompleter.future;

    onTutorialComplete();
  }

  /// Ends the tutorial immediately.
  ///
  /// Removes the overlay and completes the tutorial, so the future returned by
  /// [show] completes and `onTutorialComplete` is called. Does nothing
  /// when the tutorial is not being shown.
  void skipAll() {
    final completer = _tutorialCompleter;
    _clearEntries();

    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  /// Advances to the next tutorial step.
  ///
  /// Removes the current overlay entry and inserts the following one. When the
  /// current step is the last, the tutorial is completed instead.
  void nextItem() {
    if (_entries.isEmpty) return;

    _hideVisibleEntry();
    _count++;

    if (_count < _entries.length) {
      _showEntry(_entries[_count]);
    } else {
      final completer = _tutorialCompleter;
      _clearEntries();
      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }
  }

  /// Goes back to the previous tutorial step.
  ///
  /// Removes the current overlay entry and inserts the preceding one. Does
  /// nothing when already on the first step.
  void previousItem() {
    if (_entries.isEmpty || _count <= 0) return;

    _hideVisibleEntry();
    _count--;
    _showEntry(_entries[_count]);
  }

  /// Inserts [entry] into the overlay and remembers it as the visible one.
  void _showEntry(OverlayEntry entry) {
    _overlayState?.insert(entry);
    _visibleEntry = entry;
  }

  /// Removes the entry currently in the overlay, if any.
  ///
  /// We track it ourselves instead of relying on `OverlayEntry.mounted`, which
  /// stays true until the next frame after `remove()` and would let an entry be
  /// removed twice (e.g. on a double tap or when completing the last step).
  void _hideVisibleEntry() {
    final entry = _visibleEntry;
    _visibleEntry = null;
    entry?.remove();
  }

  void _clearEntries() {
    _hideVisibleEntry();
    _entries.clear();
    _count = 0;
    _overlayState = null;
    _tutorialCompleter = null;
  }

  /// This method returns the position of the widget
  Offset _capturePositionWidget(GlobalKey key) {
    RenderBox renderPosition =
        key.currentContext?.findRenderObject() as RenderBox;

    return renderPosition.localToGlobal(Offset.zero);
  }

  /// This method returns the size of the widget
  Size _getSizeWidget(GlobalKey key) {
    RenderBox renderSize = key.currentContext?.findRenderObject() as RenderBox;
    return renderSize.size;
  }
}
