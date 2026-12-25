// node_forms.dart — the pop-up forms: add / edit a unit, BCC or village, and add an employee (a login).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';

String? _need(String? v) => (v == null || v.trim().isEmpty) ? 'Required'.tr : null;

const _typeTitle = {
  'unit': ['Add unit', 'Edit unit'],
  'bcc': ['Add BCC', 'Edit BCC'],
  'village': ['Add village', 'Edit village'],
};

/// Add or edit a unit / BCC / village: name (English or Telugu) and the code.
/// [parentId] = the unit (for a BCC) or the BCC (for a village). [prefixHead] = the codes above, only used to show an example number.
Future<bool> nodeDialog({required String type, Map<String, dynamic>? item, String parentId = '', String prefixHead = ''}) async {
  final editing = item != null;
  final en = TextEditingController(text: str(item?['name']));
  final te = TextEditingController(text: str(item?['nameTe']));
  final code = TextEditingController(text: str(item?['code']));
  final oldCode = str(item?['code']);
  final path = type == 'unit' ? Endpoints.units : (type == 'bcc' ? Endpoints.bccs : Endpoints.villages);
  final Map<String, dynamic> extra = type == 'bcc' ? {'unitId': parentId} : (type == 'village' ? {'bccId': parentId} : <String, dynamic>{});
  final formKey = GlobalKey<FormState>();
  final title = (_typeTitle[type] ?? _typeTitle['unit']!)[editing ? 1 : 0];

  final done = await Get.dialog<bool>(StatefulBuilder(
    builder: (context, setS) {
      final c = code.text.trim().isEmpty ? '?' : code.text.trim();
      return AlertDialog(
        title: Text(title.tr),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                NameBox(en: en, te: te, label: 'Name', validator: _need),
                const SizedBox(height: 14),
                TextFormField(
                  controller: code,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                  onChanged: (_) => setS(() {}),
                  validator: _need,
                  style: const TextStyle(fontSize: 18),
                  decoration: InputDecoration(labelText: 'Code (numbers only)'.tr, prefixIcon: const Icon(Icons.pin_outlined)),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${'PD number example'.tr}: PD$prefixHead$c${type == 'village' ? '001' : '...'}',
                    style: const TextStyle(color: Brand.muted, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              if (editing && code.text.trim() != oldCode) {
                final sure = await confirm('Change the code?', 'All farmer PD numbers below this will change to the new code. Cards that were already printed will show the old number. Continue?', danger: true);
                if (!sure) return;
              }
              var msg = 'Saved';
              final ok = await run(() async {
                final body = {...extra, 'name': en.text.trim(), 'nameTe': te.text.trim(), 'code': code.text.trim()};
                final r = asMap(editing ? await Api.put('$path/${str(item!['id'])}', body) : await Api.post(path, body));
                final n = intOf(r['farmersRenumbered']);
                if (n > 0) msg = '$n ${'farmer numbers were changed'.tr}';
              });
              if (ok) {
                // close the dialog FIRST, then show the message. (Get.back() closes an open snackbar instead of
                // the dialog, so the old order left the dialog open and the list never reloaded.)
                if (context.mounted) Navigator.of(context).pop(true);
                toast(msg.tr);
              }
            },
            child: Text('Save'.tr),
          ),
        ],
      );
    },
  ));
  return done == true;
}

List<String> rolesICanMake() {
  switch (Api.role) {
    case 'superadmin':
      return ['unit_head', 'bcc_head', 'buyer'];
    case 'unit_head':
      return ['bcc_head', 'buyer'];
    default:
      return ['buyer'];
  }
}

/// Add an employee (login) for one fixed place. [role] decides what the place is: unit head -> unit, BCC head -> BCC, buyer -> village.
Future<bool> addEmployeeDialog({required String role, required String targetId, required String areaName}) async {
  final en = TextEditingController(), te = TextEditingController();
  final age = TextEditingController(), mobile = TextEditingController(), username = TextEditingController(), pw = TextEditingController();
  final formKey = GlobalKey<FormState>();
  var userTouched = false;
  en.addListener(() {
    if (userTouched) return;
    final s = en.text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (s.isNotEmpty || en.text.isEmpty) username.text = s;
  });
  final done = await Get.dialog<bool>(Builder(builder: (context) => AlertDialog(
    title: Text('Add login'.tr),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Panel(
              color: Brand.blueSoft,
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                const Icon(Icons.badge_outlined, color: Brand.blue),
                const SizedBox(width: 10),
                Expanded(child: Text('${roleLabel(role)}  ·  $areaName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.blue))),
              ]),
            ),
            const SizedBox(height: 14),
            NameBox(en: en, te: te, label: 'Name', validator: _need),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: TextFormField(controller: age, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)], decoration: InputDecoration(labelText: 'Age'.tr))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: TextFormField(controller: mobile, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)], decoration: InputDecoration(labelText: 'Mobile number'.tr))),
            ]),
            const SizedBox(height: 12),
            TextFormField(controller: username, onChanged: (_) => userTouched = true, validator: _need, decoration: InputDecoration(labelText: 'Username'.tr, helperText: 'small letters and numbers'.tr)),
            const SizedBox(height: 12),
            TextFormField(controller: pw, validator: (v) => (v == null || v.length < 6) ? 'Password (6 or more letters)'.tr : null, decoration: InputDecoration(labelText: 'Password (6 or more letters)'.tr)),
          ]),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel'.tr)),
      FilledButton(
        onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          final body = {
            'role': role,
            'name': en.text.trim(),
            'nameTe': te.text.trim(),
            'age': age.text.trim(),
            'mobile': mobile.text.trim(),
            'username': username.text.trim(),
            'password': pw.text,
            if (role == 'unit_head') 'unitId': targetId,
            if (role == 'bcc_head') 'bccId': targetId,
            if (role == 'buyer') 'villageId': targetId,
          };
          if (await run(() async => Api.post(Endpoints.users, body))) {
            if (context.mounted) Navigator.of(context).pop(true); // close first, then the message
            toast('Login created'.tr);
          }
        },
        child: Text('Save'.tr),
      ),
    ],
  )));
  return done == true;
}

/// From the Employees tab: choose the role and the place first, then fill in the person.
Future<bool> addEmployeeWizard() async {
  final roles = rolesICanMake();
  var role = roles.last;
  var targetId = '';
  List<Map<String, dynamic>> units = [], bccs = [], vils = [];
  try {
    units = await Api.getList(Endpoints.units);
    bccs = await Api.getList(Endpoints.bccs);
    vils = await Api.getList(Endpoints.villages);
  } catch (e) {
    toast(errText(e), error: true);
    return false;
  }
  // "kothrur (200) · thadava · Narsipatanam": the full path, so two places with the same name can't be mixed up
  String nameOf(List<Map<String, dynamic>> l, dynamic id) {
    final m = l.firstWhere((e) => str(e['id']) == str(id), orElse: () => <String, dynamic>{});
    return m.isEmpty ? '' : locName(m);
  }
  String pathOf(String role, Map<String, dynamic> t) {
    final parts = <String>['${locName(t)} (${str(t['code'])})'];
    if (role == 'buyer') parts.add(nameOf(bccs, t['bccId']));
    if (role != 'unit_head') parts.add(nameOf(units, t['unitId']));
    return parts.where((e) => e.isNotEmpty).join('  ·  ');
  }
  const about = {
    'unit_head': 'Looks after one unit: all its BCCs, villages and farmers',
    'bcc_head': 'Looks after one BCC: approves transfers and dropouts',
    'buyer': 'Works in one village: adds farmers and marks milk',
  };
  final pick = await Get.dialog<Map<String, String>>(StatefulBuilder(
    builder: (context, setS) {
      final targets = role == 'unit_head' ? units : (role == 'bcc_head' ? bccs : vils);
      if (!targets.any((t) => str(t['id']) == targetId)) targetId = targets.isEmpty ? '' : str(targets.first['id']);
      final label = role == 'unit_head' ? 'Unit' : (role == 'bcc_head' ? 'BCC' : 'Village');
      return AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 4),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Step 1 of 2'.tr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Brand.muted)),
          Text('Add login'.tr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ]),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (roles.length > 1) ...[
                Text('Who is this person?'.tr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.muted)),
                const SizedBox(height: 6),
                // the roles as a short list with one line about each, instead of a dropdown
                Container(
                  decoration: BoxDecoration(border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(10)),
                  child: Column(children: [
                    for (var i = 0; i < roles.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: Brand.line),
                      InkWell(
                        onTap: () => setS(() => role = roles[i]),
                        child: Container(
                          color: role == roles[i] ? Brand.blueSoft : null,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(children: [
                            Icon(role == roles[i] ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: role == roles[i] ? Brand.blue : Brand.grey),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(roleLabel(roles[i]), style: TextStyle(fontSize: 16, fontWeight: role == roles[i] ? FontWeight.w700 : FontWeight.w600, color: Brand.ink)),
                                Text((about[roles[i]] ?? '').tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ]),
                ),
                const SizedBox(height: 16),
              ],
              Text('${'Where does he work?'.tr} (${label.tr})', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.muted)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: targetId.isEmpty ? null : targetId,
                isExpanded: true,
                decoration: InputDecoration(hintText: label.tr, prefixIcon: const Icon(Icons.place_outlined)),
                items: [for (final t in targets) DropdownMenuItem(value: str(t['id']), child: Text(pathOf(role, t), overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setS(() => targetId = v ?? ''),
              ),
              if (targets.isEmpty)
                Padding(padding: const EdgeInsets.only(top: 10), child: Text('First create it in Structure, then choose it here'.tr, style: const TextStyle(color: Brand.red))),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('Cancel'.tr)),
          FilledButton(onPressed: targetId.isEmpty ? null : () => Navigator.of(context).pop({'role': role, 'target': targetId}), child: Text('Next'.tr)),
        ],
      );
    },
  ));
  if (pick == null) return false;
  final all = [...units, ...bccs, ...vils];
  final t = all.firstWhere((e) => str(e['id']) == pick['target'], orElse: () => <String, dynamic>{});
  return addEmployeeDialog(role: str(pick['role']), targetId: str(pick['target']), areaName: locName(t));
}