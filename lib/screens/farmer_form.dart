// farmer_form.dart — add a new farmer (or edit one). The PD number is made by the server: you never type it.
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'farmer_detail.dart';
import 'photo_crop.dart';

class _Kid {
  final name = TextEditingController();
  final age = TextEditingController();
  final aadhaar = TextEditingController();
  DateTime? dob;
}

class FarmerFormPage extends StatefulWidget {
  final Map<String, dynamic>? farmer; // null = new farmer
  const FarmerFormPage({super.key, this.farmer});
  @override
  State<FarmerFormPage> createState() => _FarmerFormPageState();
}

class _FarmerFormPageState extends State<FarmerFormPage> {
  final _key = GlobalKey<FormState>();
  final name = TextEditingController(), age = TextEditingController(), mobile = TextEditingController(), aadhaar = TextEditingController(), address = TextEditingController();
  final nameTe = TextEditingController(), sNameTe = TextEditingController();
  final sName = TextEditingController(), sAge = TextEditingController(), sAadhaar = TextEditingController();
  final kids = <_Kid>[];
  DateTime? dob;
  Uint8List? photo;
  String mime = 'image/jpeg';
  String photoId = '';
  String? id; // set after the farmer is saved (so pressing Save again never makes a second farmer)
  bool busy = false;

  bool get editing => id != null;

  @override
  void initState() {
    super.initState();
    final f = widget.farmer;
    if (f != null) {
      id = str(f['id']);
      name.text = str(f['name']);
      nameTe.text = str(f['nameTe']);
      age.text = str(f['age']);
      mobile.text = str(f['mobile']);
      aadhaar.text = str(f['aadhaar']);
      address.text = str(f['address']);
      dob = f['dob'] == null ? null : DateTime.tryParse(str(f['dob']))?.toLocal();
      final s = asMap(f['spouse']);
      sName.text = str(s['name']);
      sNameTe.text = str(s['nameTe']);
      sAge.text = str(s['age']);
      sAadhaar.text = str(s['aadhaar']);
      for (final c in asList(f['children'])) {
        final k = _Kid();
        k.name.text = str(c['name']);
        k.age.text = str(c['age']);
        k.aadhaar.text = str(c['aadhaar']);
        k.dob = c['dob'] == null ? null : DateTime.tryParse(str(c['dob']))?.toLocal();
        kids.add(k);
      }
      photoId = str(f['photoId']);
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      // a little bigger than before, so there is room to zoom in on the crop screen
      final x = await ImagePicker().pickImage(source: source, maxWidth: 2000, imageQuality: 90);
      if (x == null) return;
      final picked = await x.readAsBytes();
      // fit the family + slate inside the card frame (null = the buyer pressed Cancel: keep the old photo)
      final b = await cropFamilyPhoto(picked);
      if (b == null) return;
      if (b.length > 1900000) {
        toast('Photo is too big. Please take it again.'.tr, error: true);
        return;
      }
      setState(() {
        photo = b;
        mime = 'image/jpeg'; // the crop screen always gives a JPEG
      });
    } catch (_) {
      toast('Could not open the camera or gallery'.tr, error: true);
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: dob ?? DateTime(now.year - 45), firstDate: DateTime(1920), lastDate: now);
    if (d == null) return;
    setState(() {
      dob = d;
      var a = now.year - d.year;
      if (now.month < d.month || (now.month == d.month && now.day < d.day)) a--;
      age.text = '$a';
    });
  }

  // child's date of birth: also fills the child's age
  Future<void> _pickKidDob(_Kid k) async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: k.dob ?? DateTime(now.year - 10), firstDate: DateTime(1950), lastDate: now);
    if (d == null) return;
    setState(() {
      k.dob = d;
      var a = now.year - d.year;
      if (now.month < d.month || (now.month == d.month && now.day < d.day)) a--;
      k.age.text = '$a';
    });
  }

  String? _need(String? v) => (v == null || v.trim().isEmpty) ? 'Required'.tr : null;
  String? _aad(String? v, {bool required = false}) {
    final s = (v ?? '').replaceAll(RegExp(r'\D'), '');
    if (s.isEmpty) return required ? 'Required'.tr : null;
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
    final body = {
      'name': name.text.trim(),
      'nameTe': nameTe.text.trim(),
      'age': age.text.trim(),
      'dob': dob?.toIso8601String(),
      'mobile': mobile.text.trim(),
      'aadhaar': aadhaar.text.trim(),
      'address': address.text.trim(),
      'spouse': {'name': sName.text.trim(), 'nameTe': sNameTe.text.trim(), 'age': sAge.text.trim(), 'aadhaar': sAadhaar.text.trim()},
      'children': [for (final k in kids) if (k.name.text.trim().isNotEmpty) {'name': k.name.text.trim(), 'age': k.age.text.trim(), 'dob': k.dob?.toIso8601String(), 'aadhaar': k.aadhaar.text.trim()}],
    };
    final wasNew = !editing;
    final ok = await run(() async {
      final r = asMap(editing ? await Api.put('${Endpoints.farmers}/$id', body) : await Api.post(Endpoints.farmers, body));
      id = str(r['id']);
      if (photo != null) {
        await Api.uploadPhoto(id!, photo!, mime);
        photo = null;
      }
    }, done: 'Saved');
    if (mounted) setState(() => busy = false);
    if (!ok) return;
    if (wasNew) {
      Get.off(() => FarmerDetailPage(id!));
    } else {
      Get.back();
    }
  }

  Widget _num(TextEditingController c, String label, int max, {String? Function(String?)? validator, IconData? icon}) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(max)],
        validator: validator,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: label.tr, prefixIcon: icon == null ? null : Icon(icon)),
      );

  Widget _text(TextEditingController c, String label, {String? Function(String?)? validator, int lines = 1, IconData? icon}) => TextFormField(
        controller: c,
        validator: validator,
        maxLines: lines,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 18),
        decoration: InputDecoration(labelText: label.tr, prefixIcon: icon == null ? null : Icon(icon)),
      );

  Widget _gap() => const SizedBox(height: 14);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text((editing ? 'Edit farmer' : 'Add new farmer').tr)),
      body: Form(
        key: _key,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          PageBody(
            maxWidth: 640,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (editing) Panel(color: Brand.blue.withAlpha(18), child: Text('${'PD number'.tr}: ${str(widget.farmer?['pdNumber'])}  (${'cannot be changed'.tr})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.blue))),
              SectionTitle('Farmer'),
              Panel(
                child: Column(children: [
                  NameBox(en: name, te: nameTe, label: 'Farmer name', validator: _need),
                  _gap(),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: _num(age, 'Age', 3, icon: Icons.cake_outlined)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: _pickDob,
                        child: InputDecorator(
                          decoration: InputDecoration(labelText: 'Date of birth'.tr, prefixIcon: const Icon(Icons.calendar_month)),
                          child: Text(dob == null ? '-' : fmtDay(dob!.toIso8601String()), style: const TextStyle(fontSize: 17)),
                        ),
                      ),
                    ),
                  ]),
                  _gap(),
                  _num(mobile, 'Mobile number', 10, validator: _mob, icon: Icons.phone),
                  _gap(),
                  _num(aadhaar, 'Aadhaar number', 12, validator: (v) => _aad(v, required: true), icon: Icons.badge_outlined),
                  _gap(),
                  _text(address, 'Address', lines: 2, icon: Icons.home_outlined),
                ]),
              ),
              SectionTitle('Wife / Husband'),
              Panel(
                child: Column(children: [
                  NameBox(en: sName, te: sNameTe, label: 'Name'),
                  _gap(),
                  _num(sAge, 'Age', 3, icon: Icons.cake_outlined),
                  _gap(),
                  _num(sAadhaar, 'Aadhaar number', 12, validator: _aad, icon: Icons.badge_outlined),
                ]),
              ),
              SectionTitle('Children'),
              Panel(
                child: Column(children: [
                  for (var i = 0; i < kids.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Brand.blueSoft, borderRadius: BorderRadius.circular(12)),
                      child: Column(children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(flex: 3, child: _text(kids[i].name, 'Child name')),
                          const SizedBox(width: 8),
                          Expanded(flex: 2, child: _num(kids[i].age, 'Age', 3)),
                          IconButton(onPressed: () => setState(() => kids.removeAt(i)), icon: const Icon(Icons.delete_outline, color: Brand.red)),
                        ]),
                        _gap(),
                        InkWell(
                          onTap: () => _pickKidDob(kids[i]),
                          child: InputDecorator(
                            decoration: InputDecoration(labelText: 'Child date of birth'.tr, prefixIcon: const Icon(Icons.calendar_month)),
                            child: Text(kids[i].dob == null ? '-' : fmtDay(kids[i].dob!.toIso8601String()), style: const TextStyle(fontSize: 17)),
                          ),
                        ),
                        _gap(),
                        _num(kids[i].aadhaar, 'Child Aadhaar number', 12, validator: _aad, icon: Icons.badge_outlined),
                      ]),
                    ),
                  OutlinedButton.icon(onPressed: () => setState(() => kids.add(_Kid())), icon: const Icon(Icons.add), label: Text('Add child'.tr)),
                ]),
              ),
              SectionTitle('Family photo'),
              Panel(
                child: Column(children: [
                  // same shape as the photo on the printed card
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: cardPhotoRatio,
                      child: LayoutBuilder(
                        builder: (context, box) => photo != null
                            ? Image.memory(photo!, fit: BoxFit.cover)
                            : (photoId.isNotEmpty
                                ? NetPhoto(photoId, width: box.maxWidth, height: box.maxHeight, radius: 0)
                                : Container(color: Brand.blue.withAlpha(14), child: const Icon(Icons.family_restroom, size: 56, color: Brand.grey))),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('After the photo, you can move and zoom it to fit the card.'.tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: BigButton(photo != null || photoId.isNotEmpty ? 'Take again' : 'Take photo', Icons.photo_camera, () => _pick(ImageSource.camera), outlined: true)),
                    const SizedBox(width: 10),
                    Expanded(child: BigButton(photo != null || photoId.isNotEmpty ? 'Choose another' : 'Choose photo', Icons.photo_library, () => _pick(ImageSource.gallery), outlined: true)),
                  ]),
                ]),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: busy ? null : _save,
                icon: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : const Icon(Icons.check),
                label: Text((editing ? 'Save changes' : 'Save and make PD number').tr),
                style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(64, 58)),
              ),
              const SizedBox(height: 40),
            ]),
          ),
        ]),
      ),
    );
  }
}
