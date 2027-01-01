import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The side of the smallest comfortable tap target.
const double _minTapTarget = 48;

/// Lets the [FluentBarTapTarget]s below it react to taps next to them, up to 48 dp, without a change of the layout.
///
/// The reach of a target ends at the edges of this area, and whatever is really under the finger comes first.
class FluentBarTapArea extends SingleChildRenderObjectWidget {
  /// Creates an area around [child].
  const FluentBarTapArea({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapArea();
}

/// A button with its own semantics node, as large as its reach in the [FluentBarTapArea] above.
class FluentBarTapTarget extends SingleChildRenderObjectWidget {
  /// Creates a target around [child].
  const FluentBarTapTarget({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderTapTarget();
}

/// Clips to the box, but tells the semantics tree that a [FluentBarTapTarget] inside reaches further.
class FluentBarTapTargetClipper extends CustomClipper<Rect> {
  /// Creates the clipper.
  const FluentBarTapTargetClipper();

  @override
  Rect getClip(Size size) => Offset.zero & size;

  @override
  Rect getApproximateClipRect(Size size) => _reachOf(Offset.zero & size);

  @override
  bool shouldReclip(FluentBarTapTargetClipper oldClipper) => false;
}

Rect _reachOf(Rect rect) => Rect.fromCenter(center: rect.center, width: math.max(rect.width, _minTapTarget), height: math.max(rect.height, _minTapTarget));

class _RenderTapArea extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    if (!size.contains(position)) return false;

    Offset? nearest;
    void visit(RenderObject node) {
      if (node is _RenderTapTarget && node.hasSize) {
        final Rect box = node.localToGlobal(Offset.zero, ancestor: this) & node.size;
        final bool isNearer = nearest == null || (box.center - position).distanceSquared < (nearest! - position).distanceSquared;
        if (_reachOf(box).contains(position) && isNearer) nearest = box.center;
        return;
      }
      node.visitChildren(visit);
    }

    visitChildren(visit);

    // Through the whole tree again, so that everything that blocks a tap on the button blocks this one too.
    return nearest != null && super.hitTest(result, position: nearest!);
  }
}

class _RenderTapTarget extends RenderProxyBox {
  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config.isSemanticBoundary = true;
  }

  @override
  Rect get semanticBounds {
    final Rect box = Offset.zero & size;
    RenderObject? area = parent;
    while (area != null && area is! _RenderTapArea) {
      area = area.parent;
    }
    if (area is! _RenderTapArea) return box;

    return _reachOf(box).intersect(globalToLocal(Offset.zero, ancestor: area) & area.size);
  }
}
