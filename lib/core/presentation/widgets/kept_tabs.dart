import 'package:flutter/material.dart';

/// EatPoint: the main screen's tabs, kept alive in an [IndexedStack], each
/// with a scroll controller of its own.
///
/// On phones a vertical list without a controller takes the nearest
/// [PrimaryScrollController], which a [Scaffold] provides. With every tab
/// mounted at once, the lists of Home, the Menu tab and the others all
/// attached to that one controller, and Home's list could stick and stop
/// scrolling back up.
class KeptTabs extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const KeptTabs({super.key, required this.index, required this.children});

  @override
  State<KeptTabs> createState() => _KeptTabsState();
}

class _KeptTabsState extends State<KeptTabs> {
  final List<ScrollController> _controllers = [];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    while (_controllers.length < widget.children.length) {
      _controllers.add(ScrollController());
    }
    return IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          PrimaryScrollController(
            controller: _controllers[i],
            child: widget.children[i],
          ),
      ],
    );
  }
}
