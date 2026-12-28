// widgets.dart — the small building blocks every screen uses.
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'api.dart';
import 'file_download.dart';
import 'i18n.dart';
import 'theme.dart';
import 'util.dart';

// ---------------------------------------------------------------------------------------------
// Messages ("Saved", errors). Drawn on top of everything, but NOT as a route:
// so closing a pop-up (Get.back / Navigator.pop) always closes the pop-up, never the message.
// (GetX's own snackbar is a route; Get.back() closed it instead of the dialog — that is why
//  "Save" sometimes left the dialog open and the list did not reload.)
// ---------------------------------------------------------------------------------------------
OverlayEntry? _toastEntry;
Timer? _toastTimer;

void toast(String message, {bool error = false}) {
  final overlay = Get.key.currentState?.overlay;
  if (overlay == null) return;
  _hideToast();
  final entry = OverlayEntry(builder: (_) => _Toast(message, error: error, onClose: _hideToast));
  _toastEntry = entry;
  overlay.insert(entry);
  _toastTimer = Timer(Duration(seconds: error ? 5 : 3), _hideToast);
}

void _hideToast() {
  _toastTimer?.cancel();
  _toastTimer = null;
  _toastEntry?.remove();
  _toastEntry = null;
}

class _Toast extends StatelessWidget {
  final String message;
  final bool error;
  final VoidCallback onClose;
  const _Toast(this.message, {required this.error, required this.onClose});
  @override
  Widget build(BuildContext context) {
    final col = error ? Brand.red : Brand.green;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 24 + MediaQuery.of(context).viewPadding.bottom + MediaQuery.of(context).viewInsets.bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 200),
            builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child)),
            child: Material(
              color: const Color(0xFF1F2633),
              elevation: 6,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onClose,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
                  child: Row(children: [
                    Icon(error ? Icons.error_outline : Icons.check_circle, color: col == Brand.green ? const Color(0xFF6FD08A) : const Color(0xFFFF8A8A), size: 22),
                    const SizedBox(width: 10),
                    Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600))),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String errText(Object e) => e is ApiException ? e.message.tr : 'Something went wrong. Please try again.'.tr;

/// Runs [job]; shows the server's message on error. Returns true when it worked.
Future<bool> run(Future<void> Function() job, {String? done}) async {
  try {
    await job();
    if (done != null) toast(done.tr);
    return true;
  } catch (e) {
    toast(errText(e), error: true);
    return false;
  }
}

// ---------------------------------------------------------------------------------------------
// Pop-ups. Every pop-up in the app uses AppDialog, so they all look and behave the same:
//   icon + title (+ one line under it) · the form · Cancel / OK.
//   * OK shows a spinner while it works, so nobody taps twice.
//   * On a phone the two buttons share the full width (easy to hit with a thumb).
//   * onOk closes the dialog itself (Navigator.pop) when the work is done.
// ---------------------------------------------------------------------------------------------
class AppDialog extends StatefulWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color color;
  final Widget? child;
  final String okLabel, cancelLabel;
  final Color? okColor;
  final FutureOr<void> Function()? onOk; // null = no OK button (for example a "choose one" list)
  final bool okEnabled;
  final double width;
  const AppDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.color = Brand.blue,
    this.child,
    this.okLabel = 'Save',
    this.cancelLabel = 'Cancel',
    this.okColor,
    this.onOk,
    this.okEnabled = true,
    this.width = 460,
  });
  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog> {
  bool _busy = false;

  Future<void> _ok() async {
    if (_busy || widget.onOk == null) return;
    setState(() => _busy = true);
    try {
      await widget.onOk!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final okColor = widget.okColor ?? widget.color;
    final cancel = TextButton(
      onPressed: _busy ? null : () => Navigator.of(context).pop(),
      style: TextButton.styleFrom(foregroundColor: Brand.muted, minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 18)),
      child: Text(widget.cancelLabel.tr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    );
    final ok = widget.onOk == null
        ? null
        : FilledButton(
            onPressed: _busy || !widget.okEnabled ? null : _ok,
            style: FilledButton.styleFrom(backgroundColor: okColor, minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 22)),
            child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white)) : Text(widget.okLabel.tr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          );
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.width),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // ---- header ----
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (widget.icon != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: widget.color.withAlpha(24), borderRadius: BorderRadius.circular(10)),
                  child: Icon(widget.icon, color: widget.color, size: 22),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.title.tr, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Brand.ink)),
                  if (widget.subtitle != null && widget.subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(widget.subtitle!, style: const TextStyle(fontSize: 14, color: Brand.muted)),
                  ],
                ]),
              ),
            ]),
          ),
          // ---- the form ----
          if (widget.child != null)
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
                child: widget.child,
              ),
            ),
          // ---- buttons ----
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: LayoutBuilder(builder: (context, box) {
              if (ok == null) return Align(alignment: Alignment.centerRight, child: cancel);
              if (box.maxWidth < 380) {
                // phone: both buttons share the width
                return Row(children: [Expanded(child: cancel), const SizedBox(width: 10), Expanded(child: ok)]);
              }
              return Row(mainAxisAlignment: MainAxisAlignment.end, children: [cancel, const SizedBox(width: 8), ok]);
            }),
          ),
        ]),
      ),
    );
  }
}

/// "Are you sure?" — true when the person taps the OK button.
Future<bool> confirm(String title, String body, {String yes = 'Yes', bool danger = false}) async {
  final r = await Get.dialog<bool>(Builder(
    builder: (ctx) => AppDialog(
      title: title,
      icon: danger ? Icons.warning_amber_rounded : Icons.help_outline,
      color: danger ? Brand.red : Brand.blue,
      okLabel: yes,
      cancelLabel: 'No',
      onOk: () => Navigator.of(ctx).pop(true),
      child: Text(body.tr, style: const TextStyle(fontSize: 16, height: 1.4, color: Brand.ink)),
    ),
  ));
  return r == true;
}

/// "Choose one" pop-up (for example: which buyer). Returns the chosen item, or null.
Future<Map<String, dynamic>?> pickOne(String title, List<Map<String, dynamic>> items, {String? subtitle, String Function(Map<String, dynamic>)? line2}) {
  return Get.dialog<Map<String, dynamic>>(Builder(
    builder: (ctx) => AppDialog(
      title: title,
      subtitle: subtitle,
      icon: Icons.swap_horiz,
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(10)),
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: Brand.line),
            InkWell(
              onTap: () => Navigator.of(ctx).pop(items[i]),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(children: [
                  Avatar(str(items[i]['name']), size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(locName(items[i]), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Brand.ink)),
                      if (line2 != null && line2(items[i]).isNotEmpty) Text(line2(items[i]), style: const TextStyle(fontSize: 13, color: Brand.muted)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right, color: Brand.grey),
                ]),
              ),
            ),
          ],
        ]),
      ),
    ),
  ));
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Brand.line),
          boxShadow: const [BoxShadow(color: Color(0x0D16213A), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: child,
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Row(children: [
          Expanded(child: Text(text.tr, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(20)),
        child: Text(text.tr, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      );
}

Color statusColor(String s) => s == 'active' ? Brand.green : (s == 'inactive' ? Brand.amber : Brand.red);
String statusText(String s) => s == 'active' ? 'Active' : (s == 'inactive' ? 'Inactive' : 'Dropout');

class StatTile extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
  const StatTile(this.value, this.label, this.color, this.icon, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Brand.line)),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$value', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color, height: 1.1)),
                Text(label.tr, style: const TextStyle(fontSize: 14, color: Brand.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
        ),
      );
}

/// Two or four tiles per row depending on the width.
class TileGrid extends StatelessWidget {
  final List<Widget> children;
  const TileGrid(this.children, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 760 ? 4 : 2;
        final w = (c.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(spacing: 10, runSpacing: 10, children: children.map((e) => SizedBox(width: w, child: e)).toList());
      });
}

class Loading extends StatelessWidget {
  const Loading({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()));
}

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorBox(this.message, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 44, color: Brand.grey),
            const SizedBox(height: 10),
            Text(message.tr, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 16)),
            const SizedBox(height: 14),
            FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text('Try again'.tr)),
          ]),
        ),
      );
}

class EmptyBox extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyBox(this.text, {super.key, this.icon = Icons.inbox_outlined});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 44, color: Brand.grey),
            const SizedBox(height: 8),
            Text(text.tr, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 16)),
          ]),
        ),
      );
}

/// A big, clear action button with an icon (easy to find and press).
class BigButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final bool outlined;
  const BigButton(this.label, this.icon, this.onTap, {super.key, this.color, this.outlined = false});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.blue;
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label.tr),
        style: OutlinedButton.styleFrom(foregroundColor: c, side: BorderSide(color: c.withAlpha(120))),
      );
    }
    return FilledButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label.tr), style: FilledButton.styleFrom(backgroundColor: c));
  }
}

/// A farmer's family photo, loaded with the login token (the server keeps photos private).
class NetPhoto extends StatelessWidget {
  final String photoId;
  final double width, height;
  final double radius;
  const NetPhoto(this.photoId, {super.key, this.width = 56, this.height = 56, this.radius = 12});
  @override
  Widget build(BuildContext context) {
    final empty = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: Brand.blue.withAlpha(20), borderRadius: BorderRadius.circular(radius)),
      child: Icon(Icons.family_restroom, color: Brand.blue.withAlpha(150), size: height * 0.5),
    );
    if (photoId.isEmpty) return empty;
    return FutureBuilder<Uint8List?>(
      future: Api.photo(photoId),
      builder: (context, snap) {
        final b = snap.data;
        if (b == null) return empty;
        return ClipRRect(borderRadius: BorderRadius.circular(radius), child: Image.memory(b, width: width, height: height, fit: BoxFit.cover));
      },
    );
  }
}

/// Centers the page content and keeps it readable on a wide screen.
class PageBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const PageBody({super.key, required this.child, this.maxWidth = 900});
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child));
}

class LangToggle extends StatelessWidget {
  final bool light;
  const LangToggle({super.key, this.light = false});
  @override
  Widget build(BuildContext context) {
    Widget chip(String text, bool on, VoidCallback tap) => InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
                color: on ? (light ? Colors.white : Brand.blue) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: light ? Colors.white.withAlpha(on ? 255 : 140) : Brand.blue.withAlpha(on ? 255 : 90))),
            child: Text(text, style: TextStyle(fontFamilyFallback: const ['NotoSansTelugu'], fontWeight: FontWeight.w700, fontSize: 14, color: on ? (light ? Brand.blue : Colors.white) : (light ? Colors.white : Brand.blue))),
          ),
        );
    return Obx(() {
      final te = langCode.value == 'te';
      return Row(mainAxisSize: MainAxisSize.min, children: [
        chip('తెలుగు', te, () => setLanguage('te')),
        const SizedBox(width: 6),
        chip('English', !te, () => setLanguage('en')),
      ]);
    });
  }
}

/// A round badge with the first letter of a name.
class Avatar extends StatelessWidget {
  final String text;
  final Color color;
  final double size;
  const Avatar(this.text, {super.key, this.color = Brand.blue, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color.withAlpha(26), shape: BoxShape.circle),
        child: Text(text.trim().isEmpty ? '?' : String.fromCharCode(text.trim().runes.first).toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: size * 0.42)),
      );
}

/// A thin bar split into active / inactive / dropout, with the numbers under it.
class StatusBar extends StatelessWidget {
  final Map<String, dynamic> counts;
  const StatusBar(this.counts, {super.key});
  @override
  Widget build(BuildContext context) {
    final total = intOf(counts['total']), a = intOf(counts['active']), i = intOf(counts['inactive']), d = intOf(counts['dropout']);
    Widget seg(int n, Color col) => n <= 0 ? const SizedBox.shrink() : Expanded(flex: n, child: Container(color: col));
    Widget dot(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 9, height: 9, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(height: 8, child: total == 0 ? Container(color: Brand.line) : Row(children: [seg(a, Brand.green), seg(i, Brand.amber), seg(d, Brand.red)])),
      ),
      const SizedBox(height: 6),
      Wrap(spacing: 14, runSpacing: 2, children: [
        dot(Brand.green, '${'Active'.tr} $a'),
        dot(Brand.amber, '${'Inactive'.tr} $i'),
        dot(Brand.red, '${'Dropout'.tr} $d'),
      ]),
    ]);
  }
}

/// A small rounded label such as "Code 8".
class Tag extends StatelessWidget {
  final String text;
  final Color color;
  const Tag(this.text, {super.key, this.color = Brand.blue});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(color: color.withAlpha(22), borderRadius: BorderRadius.circular(8)),
        child: Text(text, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700)),
      );
}

/// One name, typed in English OR Telugu. The other spelling is made by the server while you type (you can still fix it by hand).
class NameBox extends StatefulWidget {
  final TextEditingController en, te;
  final String label;
  final String? Function(String?)? validator;
  const NameBox({super.key, required this.en, required this.te, required this.label, this.validator});
  @override
  State<NameBox> createState() => _NameBoxState();
}

class _NameBoxState extends State<NameBox> {
  Timer? _t;
  bool _teTouched = false;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    widget.en.addListener(_changed);
  }

  String _last = '';
  void _changed() {
    final now = widget.en.text.trim();
    if (now == _last) return;
    _last = now;
    _t?.cancel();
    if (now.isEmpty) {
      if (!_teTouched) widget.te.text = '';
      return;
    }
    _t = Timer(const Duration(milliseconds: 450), () async {
      final mine = ++_ticket;
      try {
        final r = asMap(await Api.get('/translit', query: {'name': now}));
        if (!mounted || mine != _ticket || _teTouched) return;
        widget.te.text = str(r['nameTe']);
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    widget.en.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextFormField(
        controller: widget.en,
        validator: widget.validator,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: widget.label.tr, helperText: 'Type in English or Telugu'.tr, prefixIcon: const Icon(Icons.person_outline)),
      ),
      const SizedBox(height: 10),
      TextFormField(
        controller: widget.te,
        onChanged: (_) => _teTouched = true,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: 'Telugu spelling (made automatically, you can change it)'.tr, prefixIcon: const Icon(Icons.translate)),
      ),
    ]);
  }
}

/// Download the Excel file for a place (or everything when [filters] is empty).
Future<void> downloadExcel(Map<String, String> filters, String label) async {
  final safe = label.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  await run(() async {
    final url = await Api.downloadLink('/reports/export', filters);
    await downloadFile(url, 'Visakha-Dairy-${safe.isEmpty ? 'All' : safe}.xlsx');
  });
}

/// All farmer cards of a village (or BCC / unit) in ONE PDF file, one card per page.
Future<void> downloadCards(Map<String, String> filters, String label) async {
  final safe = label.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  await run(() async {
    final url = await Api.downloadLink('/cards.pdf', filters);
    await downloadFile(url, 'Sukhibhava-Cards-${safe.isEmpty ? 'All' : safe}.pdf');
  }, done: 'Cards are ready');
}
