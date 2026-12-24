import 'dart:typed_data';

import 'package:ethan_ui/ethan_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A cover filling the screen at full resolution: pinch to zoom, drag to pan,
/// double tap to zoom to a spot and back.
class const CoverZoomDialog(final Uint8List coverArt) extends StatefulWidget {
  static void show(BuildContext context, Uint8List coverArt) =>
      showDialog<void>(
        context: context,
        useSafeArea: false,
        builder: (_) => CoverZoomDialog(coverArt),
      );

  @override
  State<CoverZoomDialog> createState() => _CoverZoomDialogState();
}

class _CoverZoomDialogState()
    extends State<CoverZoomDialog>
    with SingleTickerProviderStateMixin {
  static const _maxScale = 8.0;
  static const _doubleTapScale = 3.0;

  final TransformationController _panAndZoom = TransformationController();
  late final AnimationController _zoomAnimation = AnimationController(
    vsync: this,
    duration: EMotion.standard,
  )..addListener(_applyZoomAnimation);
  Animation<Matrix4>? _zoomSteps;
  Offset _doubleTapPosition = Offset.zero;

  @override
  void dispose() {
    _zoomAnimation.dispose();
    _panAndZoom.dispose();
    super.dispose();
  }

  void _applyZoomAnimation() {
    final Animation<Matrix4>? zoomSteps = _zoomSteps;
    if (zoomSteps != null) _panAndZoom.value = zoomSteps.value;
  }

  void _toggleZoomAtDoubleTap() {
    final bool isZoomed = _panAndZoom.value.getMaxScaleOnAxis() > 1.01;
    final Offset spot = _panAndZoom.toScene(_doubleTapPosition);
    // Scaling about the tapped spot keeps it under the finger.
    final Matrix4 zoomedAtSpot = Matrix4.identity()
      ..translateByDouble(
        -spot.dx * (_doubleTapScale - 1),
        -spot.dy * (_doubleTapScale - 1),
        0,
        1,
      )
      ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
    _zoomSteps = Matrix4Tween(
      begin: _panAndZoom.value,
      end: isZoomed ? Matrix4.identity() : zoomedAtSpot,
    ).animate(CurvedAnimation(parent: _zoomAnimation, curve: EMotion.curve));
    _zoomAnimation.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.85),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            onDoubleTapDown: (details) =>
                _doubleTapPosition = details.localPosition,
            onDoubleTap: _toggleZoomAtDoubleTap,
            child: InteractiveViewer(
              transformationController: _panAndZoom,
              maxScale: _maxScale,
              onInteractionStart: (_) => _zoomAnimation.stop(),
              child: Image.memory(widget.coverArt, fit: BoxFit.contain),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                // A backing of its own, to show on a white cover too.
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.6),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
