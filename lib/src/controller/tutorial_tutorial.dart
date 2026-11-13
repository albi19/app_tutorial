library tutorial;

import 'dart:async';

import 'package:app_tutorial/src/models/tutorial_item.dart';
import 'package:app_tutorial/src/painter/painter.dart';
import 'package:flutter/material.dart';

class Tutorial {
  static List<OverlayEntry> entries = [];
  static late int count;
  static OverlayState? _overlayState;
  static Completer<void>? _tutorialCompleter;

  static Future<void> showTutorial(
      BuildContext context, List<TutorialItem> children,
      {required VoidCallback onTutorialComplete}) async {
    clearEntries();
    final size = MediaQuery.of(context).size;
    OverlayState overlayState = Overlay.of(context);
    _overlayState = overlayState;

    count = 0;

    // Create a Completer to indicate when the tutorial is complete
    Completer<void> tutorialCompleter = Completer<void>();
    _tutorialCompleter = tutorialCompleter;

    children.forEach((element) async {
      final offset = _capturePositionWidget(element.globalKey);
      final sizeWidget = _getSizeWidget(element.globalKey);
      entries.add(
        OverlayEntry(
          builder: (context) {
            return GestureDetector(
              onTap: () {
                nextItem();
              },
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
    });

    overlayState.insert(entries[0]);

    // Wait until the tutorialCompleter.future is completed to indicate the tutorial is finished
    await tutorialCompleter.future;

    // If the onTutorialComplete function is provided, call it
    onTutorialComplete();
  }

  static clearEntries() {
    for (final entry in entries) {
      if (entry.mounted) entry.remove();
    }
    entries.clear();
    _overlayState = null;
    _tutorialCompleter = null;
  }

  static skipAll(BuildContext context) {
    entries[count].remove();
    count++;
  }

  /// Advances to the next tutorial step.
  ///
  /// Removes the current overlay entry and inserts the following one. When the
  /// current step is the last, the tutorial is completed instead.
  static void nextItem() {
    if (entries.isEmpty) return;

    if (entries[count].mounted) entries[count].remove();
    count++;

    if (count < entries.length) {
      _overlayState?.insert(entries[count]);
    } else {
      count = entries.length - 1;
      if (_tutorialCompleter != null && !_tutorialCompleter!.isCompleted) {
        _tutorialCompleter!.complete();
      }
    }
  }

  /// Goes back to the previous tutorial step.
  ///
  /// Removes the current overlay entry and inserts the preceding one. Does
  /// nothing when already on the first step.
  static void previousItem() {
    if (entries.isEmpty || count <= 0) return;

    if (entries[count].mounted) entries[count].remove();
    count--;
    _overlayState?.insert(entries[count]);
  }

  /// This method returns the position of the widget
  static Offset _capturePositionWidget(GlobalKey key) {
    RenderBox renderPosition =
        key.currentContext?.findRenderObject() as RenderBox;

    return renderPosition.localToGlobal(Offset.zero);
  }

  /// This method returns the size of the widget
  static Size _getSizeWidget(GlobalKey key) {
    RenderBox renderSize = key.currentContext?.findRenderObject() as RenderBox;
    return renderSize.size;
  }
}
