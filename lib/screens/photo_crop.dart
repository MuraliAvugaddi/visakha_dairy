// photo_crop.dart — after "Take photo" / "Choose photo": fit the family (and the slate) inside the card frame.
// The frame has the SAME shape as the photo box on the printed Sukhibhava card, so what you see is what gets printed.
// The buyer moves / zooms the photo under the frame, can turn it, then taps "Use photo" (or "Cancel" to go back).
import 'dart:typed_data';
import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import '../core/theme.dart';

/// Width ÷ height of the photo box on the printed card (card.js: 312.2 × 124 points).
const cardPhotoRatio = 312.2 / 124;

/// Opens the crop screen. Returns the finished JPEG, or null if the buyer pressed Cancel.
Future<Uint8List?> cropFamilyPhoto(Uint8List picked) async {
  return await Get.to<Uint8List>(() => PhotoCropPage(picked), fullscreenDialog: true, preventDuplicates: false);
}

// ---- picture work (runs off the main thread on phones) ----

/// Turn the photo the right way up (phones save "rotate me" in the file), make it at most 1600 px, save as JPEG.
Uint8List _prepare(Uint8List b) {
  final im = img.decodeImage(b);
  if (im == null) return b;
  var out = img.bakeOrientation(im);
  if (out.width > 1600 || out.height > 1600) out = out.width >= out.height ? img.copyResize(out, width: 1600) : img.copyResize(out, height: 1600);
  return Uint8List.fromList(img.encodeJpg(out, quality: 90));
}

/// Turn the photo a quarter to the right.
Uint8List _rotate90(Uint8List b) {
  final im = img.decodeImage(b);
  if (im == null) return b;
  return Uint8List.fromList(img.encodeJpg(img.copyRotate(im, angle: 90), quality: 90));
}

/// The final photo: at most 1200 px wide, JPEG — small enough for village mobile data, sharp enough for the card.
Uint8List _finish(Uint8List b) {
  final im = img.decodeImage(b);
  if (im == null) return b;
  final out = im.width > 1200 ? img.copyResize(im, width: 1200) : im;
  return Uint8List.fromList(img.encodeJpg(out, quality: 82));
}

class PhotoCropPage extends StatefulWidget {
  final Uint8List picked;
  const PhotoCropPage(this.picked, {super.key});
  @override
  State<PhotoCropPage> createState() => _PhotoCropPageState();
}

class _PhotoCropPageState extends State<PhotoCropPage> {
  final _ctl = CropController();
  Uint8List? _bytes; // the photo shown under the frame
  bool _busy = true; // preparing / turning / cutting
  bool _ready = false; // the crop widget has shown the photo

  @override
  void initState() {
    super.initState();
    compute(_prepare, widget.picked).then((b) {
      if (mounted) setState(() {
        _bytes = b;
        _busy = false;
      });
    });
  }

  Future<void> _rotate() async {
    if (_bytes == null || _busy) return;
    setState(() => _busy = true);
    final b = await compute(_rotate90, _bytes!);
    if (!mounted) return;
    setState(() {
      _bytes = b;
      _busy = false;
      _ready = false;
    });
    _ctl.image = b; // the frame keeps its card shape
  }

  void _use() {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    _ctl.crop(); // the answer comes in onCropped
  }

  Future<void> _onCropped(CropResult r) async {
    switch (r) {
      case CropSuccess(:final croppedImage):
        final out = await compute(_finish, croppedImage);
        if (mounted) Navigator.of(context).pop(out);
      case CropFailure():
        if (!mounted) return;
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not cut the photo. Please try again.'.tr), backgroundColor: Brand.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _bytes;
    return Scaffold(
      backgroundColor: const Color(0xFF111418),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111418),
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Cancel'.tr, onPressed: () => Navigator.of(context).pop()),
        title: Text('Fit the photo in the card'.tr),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Text(
            'Move and zoom the photo so the whole family and the slate are inside the frame. Only what is inside the frame is printed on the card.'.tr,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFC7CCD6), fontSize: 14, height: 1.4),
          ),
        ),
        Expanded(
          child: b == null
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : Stack(children: [
                  Crop(
                    image: b,
                    controller: _ctl,
                    onCropped: _onCropped,
                    aspectRatio: cardPhotoRatio,
                    initialRectBuilder: InitialRectBuilder.withSizeAndRatio(size: 0.94, aspectRatio: cardPhotoRatio),
                    interactive: true, // pinch / scroll to zoom, drag to move the photo
                    fixCropRect: true, // the frame stays put; the photo moves under it
                    baseColor: const Color(0xFF111418),
                    maskColor: Colors.black.withAlpha(150),
                    cornerDotBuilder: (size, edge) => const SizedBox.shrink(),
                    progressIndicator: const CircularProgressIndicator(color: Colors.white),
                    onStatusChanged: (s) {
                      if (s != CropStatus.ready) return;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _ready = true);
                      });
                    },
                  ),
                  if (_busy) Container(color: Colors.black38, child: const Center(child: CircularProgressIndicator(color: Colors.white))),
                ]),
        ),
        // ---- the three buttons ----
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(0, 50)),
                child: Text('Cancel'.tr, style: const TextStyle(fontSize: 16)),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: _busy || b == null ? null : _rotate,
                icon: const Icon(Icons.rotate_right),
                label: Text('Rotate'.tr),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54), minimumSize: const Size(0, 50)),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _busy || !_ready ? null : _use,
                icon: const Icon(Icons.check),
                label: Text('Use photo'.tr),
                style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 50)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
