// photo_crop.dart — after "Take photo" / "Choose photo": fit the family (and the slate) inside the card frame.
// The frame has the SAME shape as the photo box on the printed Sukhibhava card, so what you see is what gets printed.
// The buyer drags / pinches the photo under the frame, can turn it, then taps "Use photo" (or "Cancel").
//
// Built only with Flutter's own image tools (the phone's fast native decoder), no extra package.
// The old version used a pure-Dart image package: on a phone it needed many seconds to open a photo,
// so the screen stayed black after choosing the photo.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme.dart';

/// Width ÷ height of the photo box on the printed card (card.js: 312.2 × 124 points).
const cardPhotoRatio = 312.2 / 124;

/// Width of the finished photo in pixels (sharp on the printed card, small enough for mobile data).
const _outWidth = 1000;

/// Opens the crop screen. Returns the finished photo (PNG), or null if the buyer pressed Cancel.
Future<Uint8List?> cropFamilyPhoto(Uint8List picked) async {
  return await Get.to<Uint8List>(() => PhotoCropPage(picked),
      fullscreenDialog: true, preventDuplicates: false);
}

/// Decode with the phone's own decoder (fast; it also turns the photo the right way up).
Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}

/// The same photo turned a quarter to the right.
Future<ui.Image> _rotate90(ui.Image src) {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.translate(src.height.toDouble(), 0);
  canvas.rotate(math.pi / 2);
  canvas.drawImage(
      src, Offset.zero, Paint()..filterQuality = FilterQuality.high);
  return rec.endRecording().toImage(src.height, src.width);
}

class PhotoCropPage extends StatefulWidget {
  final Uint8List picked;
  const PhotoCropPage(this.picked, {super.key});
  @override
  State<PhotoCropPage> createState() => _PhotoCropPageState();
}

class _PhotoCropPageState extends State<PhotoCropPage> {
  ui.Image? _img;
  bool _busy = true;
  String? _error;

  // where the photo sits, in screen pixels, measured from the frame's top-left corner.
  // Kept in a ValueNotifier: dragging redraws ONLY the photo (not the whole screen) -> smooth on slow phones.
  double _scale = 1, _minScale = 1;
  Offset _offset = Offset.zero;
  final _moved = ValueNotifier<int>(0);
  bool _dragging =
      false; // lower picture quality while the finger moves (faster), full quality when it stops
  Rect _frame = Rect.zero;
  Size _lastArea = Size.zero;

  // pinch / drag bookkeeping
  double _startScale = 1;
  Offset _startOffset = Offset.zero, _startFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    try {
      final im = await _decode(widget.picked);
      if (!mounted) {
        im.dispose();
        return;
      }
      setState(() {
        _img = im;
        _busy = false;
        _lastArea = Size.zero; // fit it again on the next layout
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not open this photo. Please take it again.';
        });
      }
    }
  }

  @override
  void dispose() {
    _img?.dispose();
    _moved.dispose();
    super.dispose();
  }

  void _redraw() => _moved.value++;

  /// Frame size for this screen + the photo filling it, centered.
  void _fit(Size area) {
    final im = _img;
    if (im == null) return;
    final maxW = area.width - 32, maxH = area.height - 32;
    var w = maxW, h = w / cardPhotoRatio;
    if (h > maxH) {
      h = maxH;
      w = h * cardPhotoRatio;
    }
    _frame = Rect.fromLTWH((area.width - w) / 2, (area.height - h) / 2, w, h);
    _minScale = math.max(w / im.width, h / im.height);
    _scale = _minScale;
    _offset = Offset((w - im.width * _scale) / 2, (h - im.height * _scale) / 2);
    _lastArea = area;
  }

  /// Keep the photo covering the whole frame (no empty corners).
  Offset _clamp(Offset o, double s) {
    final im = _img!;
    final minX = math.min(0.0, _frame.width - im.width * s),
        minY = math.min(0.0, _frame.height - im.height * s);
    return Offset(
        o.dx.clamp(minX, 0.0).toDouble(), o.dy.clamp(minY, 0.0).toDouble());
  }

  /// Zoom to [s] while the point [focal] (screen) stays under the finger / mouse.
  void _zoomTo(double s, Offset focal,
      {double? fromScale, Offset? fromOffset}) {
    final s0 = fromScale ?? _scale, o0 = fromOffset ?? _offset;
    final ns = s.clamp(_minScale, _minScale * 6).toDouble();
    final f = focal - _frame.topLeft; // focal point inside the frame
    final p = (f - o0) / s0; // the photo pixel under it
    _scale = ns;
    _offset = _clamp(f - p * ns, ns);
    _redraw();
  }

  Future<void> _rotate() async {
    final im = _img;
    if (im == null || _busy) return;
    setState(() => _busy = true);
    final r = await _rotate90(im);
    if (!mounted) {
      r.dispose();
      return;
    }
    im.dispose();
    setState(() {
      _img = r;
      _busy = false;
      _lastArea = Size.zero;
    });
  }

  Future<void> _use() async {
    final im = _img;
    if (im == null || _busy) return;
    setState(() => _busy = true);
    try {
      // the part of the photo inside the frame, in photo pixels
      final src = Rect.fromLTWH(-_offset.dx / _scale, -_offset.dy / _scale,
          _frame.width / _scale, _frame.height / _scale);
      final outW =
          math.min(_outWidth, src.width.round()).clamp(200, _outWidth).toInt();
      final outH = (outW / cardPhotoRatio).round();
      final rec = ui.PictureRecorder();
      Canvas(rec).drawImageRect(
          im,
          src,
          Rect.fromLTWH(0, 0, outW.toDouble(), outH.toDouble()),
          Paint()..filterQuality = FilterQuality.high);
      final out = await rec.endRecording().toImage(outW, outH);
      final data = await out.toByteData(format: ui.ImageByteFormat.png);
      out.dispose();
      if (!mounted) return;
      if (data == null) throw Exception('no data');
      Navigator.of(context).pop(data.buffer.asUint8List());
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Could not cut the photo. Please try again.'.tr),
          backgroundColor: Brand.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final im = _img;
    return Scaffold(
      backgroundColor: const Color(0xFF111418),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111418),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Cancel'.tr,
            onPressed: () => Navigator.of(context).pop()),
        title: Text('Fit the photo in the card'.tr),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            'Move and zoom the photo so the whole family and the slate are inside the frame. Only what is inside the frame is printed on the card.'
                .tr,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Color(0xFFC7CCD6), fontSize: 14, height: 1.4),
          ),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            final area = Size(box.maxWidth, box.maxHeight);
            if (im != null && area != _lastArea) _fit(area);
            if (_error != null) {
              return Center(
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!.tr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16))));
            }
            if (im == null)
              return const Center(
                  child: CircularProgressIndicator(color: Colors.white));
            return Listener(
              // mouse wheel zoom (website / computer)
              onPointerSignal: (e) {
                if (e is PointerScrollEvent)
                  _zoomTo(_scale * (e.scrollDelta.dy > 0 ? 0.9 : 1.1),
                      e.localPosition);
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (d) {
                  _startScale = _scale;
                  _startOffset = _offset;
                  _startFocal = d.localFocalPoint;
                  _dragging = true;
                },
                onScaleEnd: (_) {
                  _dragging = false;
                  _redraw();
                },
                onScaleUpdate: (d) {
                  if (d.pointerCount > 1) {
                    // two fingers: zoom around them, and follow them
                    final moved = d.localFocalPoint - _startFocal;
                    _zoomTo(_startScale * d.scale, d.localFocalPoint,
                        fromScale: _startScale,
                        fromOffset: _startOffset + moved);
                  } else {
                    // one finger: move the photo
                    _offset = _clamp(
                        _startOffset + (d.localFocalPoint - _startFocal),
                        _scale);
                    _redraw();
                  }
                },
                child: Stack(children: [
                  // the photo: moved with a Transform (no new layout per frame) in its own repaint layer
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _moved,
                        builder: (context, _, __) => Transform(
                          transform: Matrix4.translationValues(
                              _frame.left + _offset.dx,
                              _frame.top + _offset.dy,
                              0)
                            ..multiply(
                                Matrix4.diagonal3Values(_scale, _scale, 1)),
                          child: OverflowBox(
                            alignment: Alignment.topLeft,
                            minWidth: 0,
                            minHeight: 0,
                            maxWidth: double.infinity,
                            maxHeight: double.infinity,
                            child: RawImage(
                              image: im,
                              width: im.width.toDouble(),
                              height: im.height.toDouble(),
                              filterQuality: _dragging
                                  ? FilterQuality.low
                                  : FilterQuality.medium,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // dark outside the frame, white frame with thin guide lines
                  Positioned.fill(
                      child: IgnorePointer(
                          child: RepaintBoundary(
                              child: CustomPaint(
                                  painter: _FramePainter(_frame))))),
                  if (_busy)
                    const Positioned.fill(
                        child: ColoredBox(
                            color: Colors.black38,
                            child: Center(
                                child: CircularProgressIndicator(
                                    color: Colors.white)))),
                ]),
              ),
            );
          }),
        ),
        // ---- the three buttons ----
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 12)),
                child: Text('Cancel'.tr, style: const TextStyle(fontSize: 16)),
              ),
              const SizedBox(width: 6),
              // turn the photo (icon only, so the row fits on small phones)
              SizedBox(
                width: 50,
                height: 50,
                child: OutlinedButton(
                  onPressed: _busy || im == null ? null : _rotate,
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(50, 50)),
                  child: Tooltip(
                      message: 'Rotate'.tr,
                      child: const Icon(Icons.rotate_right)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy || im == null ? null : _use,
                  icon: const Icon(Icons.check),
                  label: Text('Use photo'.tr, overflow: TextOverflow.ellipsis),
                  style: FilledButton.styleFrom(
                      backgroundColor: Brand.green,
                      minimumSize: const Size(0, 50)),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Darkens everything outside the frame and draws the frame (white border + two guide lines each way).
class _FramePainter extends CustomPainter {
  final Rect frame;
  _FramePainter(this.frame);

  @override
  void paint(Canvas canvas, Size size) {
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(frame);
    canvas.drawPath(outside, Paint()..color = const Color(0xA6000000));
    final line = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = frame.left + frame.width * i / 3,
          y = frame.top + frame.height * i / 3;
      canvas.drawLine(Offset(x, frame.top), Offset(x, frame.bottom), line);
      canvas.drawLine(Offset(frame.left, y), Offset(frame.right, y), line);
    }
    canvas.drawRect(
        frame,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.frame != frame;
}
