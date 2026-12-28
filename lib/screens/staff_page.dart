// staff_page.dart — "Staff cards": the company's own employees (not logins). Only the super admin sees this tab.
// Adding a person makes a number like DE000001 (the server makes it, in order). The ID card is made from that number.
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/file_download.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'photo_crop.dart';

class StaffPage extends StatefulWidget {
  const StaffPage({super.key});
  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  final search = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final r = await Api.getList(Endpoints.staff, query: {if (search.text.trim().isNotEmpty) 'q': search.text.trim()});
      if (mounted) setState(() => items = r);
    } catch (e) {
      if (mounted) setState(() => error = e is ApiException ? e.message : 'Could not load. Please try again.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _open([Map<String, dynamic>? s]) async {
    await Get.to(() => StaffFormPage(staff: s));
    _load();
  }

  Future<void> _card(Map<String, dynamic> s) async {
    await run(() async {
      final url = await Api.downloadLink('${Endpoints.staff}/${str(s['id'])}/card.pdf');
      await downloadFile(url, 'Staff-${str(s['deNumber'])}.pdf');
    });
  }

  Widget _row(Map<String, dynamic> s) {
    final active = s['active'] != false;
    return InkWell(
      onTap: () => _open(s),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Brand.line))),
        child: Row(children: [
          NetPhoto(str(s['photoId']), width: 56, height: 44, radius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(locName(s), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
              Text(str(s['deNumber']), style: const TextStyle(fontSize: 13.5, color: Brand.blue, fontWeight: FontWeight.w700)),
              if (str(s['designation']).isNotEmpty) Text(str(s['designation']), style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
            ]),
          ),
          if (!active) Pill('Inactive'.tr, Brand.amber),
          IconButton(tooltip: 'Download card (PDF)'.tr, onPressed: () => _card(s), icon: const Icon(Icons.picture_as_pdf_outlined, color: Brand.blue)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.bg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        backgroundColor: Brand.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text('Add staff'.tr),
      ),
      body: PageBody(
        maxWidth: 800,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: search,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _load);
              },
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(hintText: 'Search name, DE number or mobile'.tr, prefixIcon: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: error != null && items.isEmpty
                ? ErrorBox(error!, _load)
                : (items.isEmpty
                    ? (loading ? const Loading() : EmptyBox('No staff yet', icon: Icons.contact_page_outlined))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(14)),
                              child: Column(children: [for (final s in items) _row(s)]),
                            ),
                          ),
                        ]),
                      )),
          ),
        ]),
      ),
    );
  }
}

/// Add or edit one staff member. The DE number is made by the server when you save.
class StaffFormPage extends StatefulWidget {
  final Map<String, dynamic>? staff; // null = new
  const StaffFormPage({super.key, this.staff});
  @override
  State<StaffFormPage> createState() => _StaffFormPageState();
}

class _StaffFormPageState extends State<StaffFormPage> {
  final _key = GlobalKey<FormState>();
  final name = TextEditingController(), nameTe = TextEditingController(), designation = TextEditingController();
  final age = TextEditingController(), mobile = TextEditingController(), aadhaar = TextEditingController(), address = TextEditingController();
  Uint8List? photo;
  String photoId = '';
  String? id;
  String deNumber = '';
  bool active = true, busy = false;

  bool get editing => id != null;

  @override
  void initState() {
    super.initState();
    final s = widget.staff;
    if (s != null) {
      id = str(s['id']);
      deNumber = str(s['deNumber']);
      name.text = str(s['name']);
      nameTe.text = str(s['nameTe']);
      designation.text = str(s['designation']);
      age.text = str(s['age']);
      mobile.text = str(s['mobile']);
      address.text = str(s['address']);
      photoId = str(s['photoId']);
      active = s['active'] != false;
      // the Aadhaar comes masked (XXXX XXXX 1234): leave the box empty = keep the old one
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 2000, imageQuality: 90);
      if (x == null) return;
      final b = await cropFamilyPhoto(await x.readAsBytes());
      if (b == null) return;
      if (b.length > 1900000) {
        toast('Photo is too big. Please take it again.'.tr, error: true);
        return;
      }
      setState(() => photo = b);
    } catch (_) {
      toast('Could not open the camera or gallery'.tr, error: true);
    }
  }

  String? _need(String? v) => (v == null || v.trim().isEmpty) ? 'Required'.tr : null;
  String? _aad(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (s.isEmpty) return null;
    return s.length == 12 ? null : 'Aadhaar must be 12 digits'.tr;
  }

  String? _mob(String? v) {
    final s = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (s.isEmpty) return null;
    return s.length == 10 ? null : 'Mobile must be 10 digits'.tr;
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) {
      toast('Please check the red fields'.tr, error: true);
      return;
    }
    setState(() => busy = true);
    final body = <String, dynamic>{
      'name': name.text.trim(),
      'nameTe': nameTe.text.trim(),
      'designation': designation.text.trim(),
      'age': age.text.trim(),
      'mobile': mobile.text.trim(),
      'address': address.text.trim(),
      'active': active,
      if (aadhaar.text.trim().isNotEmpty) 'aadhaar': aadhaar.text.trim(),
    };
    final ok = await run(() async {
      final r = asMap(editing ? await Api.put('${Endpoints.staff}/$id', body) : await Api.post(Endpoints.staff, body));
      id = str(r['id']);
      deNumber = str(r['deNumber']);
      if (photo != null) {
        await Api.uploadPhoto(id!, photo!, 'image/jpeg', kind: 'staff');
        photo = null;
      }
    }, done: 'Saved');
    if (mounted) setState(() => busy = false);
    if (!ok) return;
    Get.back();
  }

  Future<void> _card() async {
    await run(() async {
      final url = await Api.downloadLink('${Endpoints.staff}/$id/card.pdf');
      await downloadFile(url, 'Staff-$deNumber.pdf');
    });
  }

  Widget _num(TextEditingController c, String label, int max, {String? Function(String?)? validator, IconData? icon}) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(max)],
        validator: validator,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: label.tr, prefixIcon: icon == null ? null : Icon(icon)),
      );

  Widget _text(TextEditingController c, String label, {int lines = 1, IconData? icon}) => TextFormField(
        controller: c,
        maxLines: lines,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: label.tr, prefixIcon: icon == null ? null : Icon(icon)),
      );

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(title: Text((editing ? 'Edit staff' : 'Add staff').tr)),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          PageBody(
            maxWidth: 640,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Panel(
                color: Brand.blue.withAlpha(18),
                child: Text(editing ? '${'Staff number'.tr}: $deNumber  (${'cannot be changed'.tr})' : 'The staff number (DE...) is made when you save'.tr,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.blue)),
              ),
              SectionTitle('Staff'),
              Panel(
                child: Column(children: [
                  NameBox(en: name, te: nameTe, label: 'Name', validator: _need),
                  gap,
                  _text(designation, 'Designation', icon: Icons.work_outline),
                  gap,
                  _num(age, 'Age', 3, icon: Icons.cake_outlined),
                  gap,
                  _num(mobile, 'Mobile number', 10, validator: _mob, icon: Icons.phone),
                  gap,
                  _num(aadhaar, editing ? 'Aadhaar number (leave empty to keep)' : 'Aadhaar number', 12, validator: _aad, icon: Icons.badge_outlined),
                  gap,
                  _text(address, 'Address', lines: 2, icon: Icons.home_outlined),
                  if (editing) SwitchListTile(contentPadding: EdgeInsets.zero, title: Text('Working now'.tr), value: active, onChanged: (v) => setState(() => active = v)),
                ]),
              ),
              SectionTitle('Photo'),
              Panel(
                child: Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: cardPhotoRatio,
                      child: LayoutBuilder(
                        builder: (context, box) => photo != null
                            ? Image.memory(photo!, fit: BoxFit.cover)
                            : (photoId.isNotEmpty
                                ? NetPhoto(photoId, width: box.maxWidth, height: box.maxHeight, radius: 0)
                                : Container(color: Brand.blue.withAlpha(14), child: const Icon(Icons.person, size: 56, color: Brand.grey))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: BigButton('Take photo', Icons.photo_camera, () => _pick(ImageSource.camera), outlined: true)),
                    const SizedBox(width: 10),
                    Expanded(child: BigButton('Choose photo', Icons.photo_library, () => _pick(ImageSource.gallery), outlined: true)),
                  ]),
                ]),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: busy ? null : _save,
                icon: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : const Icon(Icons.check),
                label: Text((editing ? 'Save changes' : 'Save and make staff number').tr),
                style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(64, 58)),
              ),
              if (editing) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: _card, icon: const Icon(Icons.picture_as_pdf_outlined), label: Text('Download card (PDF)'.tr), style: OutlinedButton.styleFrom(minimumSize: const Size(64, 52))),
              ],
              const SizedBox(height: 40),
            ]),
          ),
        ]),
      ),
    );
  }
}
