// employee_page.dart — one employee (unit head, BCC head or village buyer): who he is, where he works,
// how many farmers he has (active / inactive / dropout), and what you can do (new password, stop login, hand over farmers).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'farmer_list_page.dart';
import 'farmers_page.dart';
import 'node_page.dart';

Color roleColor(String r) => r == 'unit_head' ? Brand.blue : (r == 'bcc_head' ? const Color(0xFF7B3FB5) : Brand.green);

String employeeWhere(Map<String, dynamic> u) {
  switch (str(u['role'])) {
    case 'buyer':
      return '${locName(u['village'])} · ${locName(u['bcc'])}';
    case 'bcc_head':
      return '${locName(u['bcc'])} · ${locName(u['unit'])}';
    default:
      return locName(u['unit']);
  }
}

/// One row in a list of employees (plain, like a register). Tap = open his page.
class EmployeeTile extends StatelessWidget {
  final Map<String, dynamic> u;
  final VoidCallback? onBack;
  const EmployeeTile(this.u, {super.key, this.onBack});
  @override
  Widget build(BuildContext context) {
    final role = str(u['role']);
    final counts = asMap(u['counts']);
    final active = u['active'] == true;
    final total = intOf(counts['total']), a = intOf(counts['active']), i = intOf(counts['inactive']), d = intOf(counts['dropout']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PlainBox(
        child: InkWell(
          onTap: () async {
            await Get.to(() => EmployeePage(str(u['id'])));
            onBack?.call();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(children: [
              Avatar(str(u['name']), color: roleColor(role), size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(locName(u), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Brand.ink), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text.rich(
                    TextSpan(style: const TextStyle(fontSize: 13, color: Brand.muted), children: [
                      TextSpan(text: roleLabel(role), style: TextStyle(color: roleColor(role), fontWeight: FontWeight.w600)),
                      TextSpan(text: '  ·  ${employeeWhere(u)}'),
                      if (!active) TextSpan(text: '  ·  ${'Stopped'.tr}', style: const TextStyle(color: Brand.red, fontWeight: FontWeight.w600)),
                    ]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('$total ${'farmers'.tr}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.ink)),
                const SizedBox(height: 2),
                Text.rich(TextSpan(style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), children: [
                  TextSpan(text: '$a', style: const TextStyle(color: Brand.green)),
                  const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
                  TextSpan(text: '$i', style: const TextStyle(color: Brand.amber)),
                  const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
                  TextSpan(text: '$d', style: const TextStyle(color: Brand.red)),
                ])),
              ]),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Brand.grey),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A plain white box with a thin border (no shadow, small corners) — same look as the Units / BCC / Village screens.
class PlainBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const PlainBox({super.key, required this.child, this.padding = EdgeInsets.zero});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Brand.line)),
        child: Material(type: MaterialType.transparency, child: child),
      );
}

class EmployeeController extends DataController<Map<String, dynamic>> {
  final String id;
  EmployeeController(this.id);
  @override
  Future<Map<String, dynamic>> load() => Api.getMap('${Endpoints.users}/$id');
}

class EmployeePage extends StatefulWidget {
  final String id;
  const EmployeePage(this.id, {super.key});
  @override
  State<EmployeePage> createState() => _EmployeePageState();
}

class _EmployeePageState extends State<EmployeePage> {
  late final String tag;
  late final EmployeeController c;

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(EmployeeController(widget.id), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<EmployeeController>(tag: tag);
    super.dispose();
  }

  void _list(Map<String, dynamic> u, Map<String, dynamic> area, String status) {
    final role = str(u['role']);
    final base = role == 'buyer' ? {'buyerId': str(u['id'])} : {(role == 'bcc_head' ? 'bccId' : 'unitId'): str(area['id'])};
    Get.to(() => FarmerListPage(title: status.isEmpty ? locName(u) : '${locName(u)} · ${statusText(status).tr}', base: base, status: status));
  }

  bool _canOpen(String type) {
    if (type == 'unit') return Api.role == 'superadmin' || Api.role == 'unit_head';
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Employee'.tr)),
      body: GetX<EmployeeController>(
        tag: tag,
        builder: (ctl) => ctl.view((u, reload) {
          final role = str(u['role']);
          final counts = asMap(u['counts']);
          final area = asMap(u['area']);
          final active = u['active'] == true;
          final mobile = str(u['mobile']);
          final age = str(u['age']);
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
              PageBody(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // ---- who he is + where he works + what you can do, in one box ----
                  PlainBox(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Avatar(str(u['name']), color: roleColor(role), size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(roleLabel(role).toUpperCase(), style: TextStyle(fontSize: 12, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: roleColor(role))),
                            Text(locName(u), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
                            const SizedBox(height: 2),
                            Row(children: [
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: active ? Brand.green : Brand.red, shape: BoxShape.circle)),
                              const SizedBox(width: 6),
                              Text((active ? 'Login active' : 'Login stopped').tr, style: TextStyle(fontSize: 14, color: active ? Brand.green : Brand.red, fontWeight: FontWeight.w600)),
                            ]),
                          ]),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      // label : value lines
                      _info('Username', str(u['username'])),
                      if (mobile.isNotEmpty) _info('Mobile number', mobile, onTap: () => launchUrl(Uri.parse('tel:$mobile')), icon: Icons.call_outlined),
                      if (age.isNotEmpty && age != 'null') _info('Age', age),
                      if (area.isNotEmpty)
                        _info('Works at', '${locName(area)} (${str(area['code'])})  ·  ${employeeWhere(u)}',
                            onTap: _canOpen(str(area['type'])) ? () => Get.to(() => NodePage(type: str(area['type']), id: str(area['id'])), preventDuplicates: false) : null, icon: Icons.chevron_right),
                      const SizedBox(height: 8),
                      const Divider(height: 1, color: Brand.line),
                      const SizedBox(height: 4),
                      Wrap(spacing: 2, children: [
                        _link('Edit details', Icons.edit_outlined, () async {
                          if (await editEmployeeDialog(u)) ctl.reload(silent: true);
                        }),
                        _link('Set new password', Icons.key_outlined, () async {
                          if (await passwordDialog(u)) toast('Password changed'.tr);
                        }),
                        if (role == 'buyer')
                          _link('Hand over all farmers', Icons.swap_horiz, () async {
                            if (await handoverDialog(u)) ctl.reload(silent: true);
                          }),
                        if (role == 'buyer') _link('Download Excel', Icons.file_download_outlined, () => downloadExcel({'buyerId': str(u['id'])}, locName(u))),
                        // stop / start sits last and in red (or green), so nobody taps it by mistake
                        _link(active ? 'Stop this login' : 'Start this login', active ? Icons.block : Icons.play_arrow, () async {
                          if (active && !await confirm('Stop this login', 'This person will not be able to log in until you start it again. Continue?', yes: 'Stop', danger: true)) return;
                          if (await run(() async => Api.put('${Endpoints.users}/${str(u['id'])}', {'active': !active}), done: 'Saved')) ctl.reload(silent: true);
                        }, color: active ? Brand.red : Brand.green),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  // ---- numbers: one box, four columns ----
                  PlainBox(
                    child: Row(children: [
                      _num(u, area, 'All farmers', intOf(counts['total']), Brand.ink, ''),
                      _sep,
                      _num(u, area, 'Active', intOf(counts['active']), Brand.green, 'active'),
                      _sep,
                      _num(u, area, 'Inactive', intOf(counts['inactive']), Brand.amber, 'inactive'),
                      _sep,
                      _num(u, area, 'Dropout', intOf(counts['dropout']), Brand.red, 'dropout'),
                    ]),
                  ),
                  if (role == 'buyer') ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 22, 0, 8),
                      child: Text('Farmers'.tr, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
                    ),
                    FarmersBlock({'buyerId': str(u['id'])}),
                  ],
                  const SizedBox(height: 40),
                ]),
              ),
            ]),
          );
        }),
      ),
    );
  }

  static const _sep = SizedBox(height: 40, child: VerticalDivider(width: 1, color: Brand.line));

  Widget _num(Map<String, dynamic> u, Map<String, dynamic> area, String label, int n, Color c, String status) => Expanded(
        child: InkWell(
          onTap: () => _list(u, area, status),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(children: [
              Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: c, height: 1.1)),
              const SizedBox(height: 2),
              Text(label.tr, style: const TextStyle(fontSize: 13, color: Brand.muted), textAlign: TextAlign.center),
            ]),
          ),
        ),
      );

  /// "Label      value" — a grey label on the left, the value on the right. Tappable when [onTap] is set.
  Widget _info(String label, String value, {VoidCallback? onTap, IconData? icon}) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 130, child: Text(label.tr, style: const TextStyle(fontSize: 14, color: Brand.muted))),
        Expanded(child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: onTap != null ? Brand.blue : Brand.ink))),
        if (onTap != null && icon != null) Icon(icon, size: 18, color: Brand.blue),
      ]),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(6), child: row);
  }

  Widget _link(String label, IconData icon, VoidCallback onTap, {Color color = Brand.blue}) => TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        style: TextButton.styleFrom(foregroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 10)),
      );
}

Future<bool> passwordDialog(Map<String, dynamic> u) async {
  final pw = TextEditingController();
  final r = await Get.dialog<bool>(Builder(builder: (context) => AlertDialog(
    title: Text('${'Set new password'.tr}: ${locName(u)}'),
    content: TextField(controller: pw, decoration: InputDecoration(labelText: 'New password (6 or more letters)'.tr)),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel'.tr)),
      FilledButton(
        onPressed: () async {
          // Navigator.pop closes THIS dialog even if a message (snackbar) is showing; Get.back() would close the message instead
          if (await run(() async => Api.put('${Endpoints.users}/${str(u['id'])}', {'password': pw.text})) && context.mounted) Navigator.of(context).pop(true);
        },
        child: Text('Save'.tr),
      ),
    ],
  )));
  return r == true;
}

Future<bool> editEmployeeDialog(Map<String, dynamic> u) async {
  final en = TextEditingController(text: str(u['name'])), te = TextEditingController(text: str(u['nameTe']));
  final age = TextEditingController(text: str(u['age']) == 'null' ? '' : str(u['age'])), mobile = TextEditingController(text: str(u['mobile']));
  final formKey = GlobalKey<FormState>();
  final r = await Get.dialog<bool>(Builder(builder: (context) => AlertDialog(
    title: Text('Edit details'.tr),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            NameBox(en: en, te: te, label: 'Name', validator: (v) => (v == null || v.trim().isEmpty) ? 'Required'.tr : null),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: TextFormField(controller: age, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)], decoration: InputDecoration(labelText: 'Age'.tr))),
              const SizedBox(width: 10),
              Expanded(flex: 2, child: TextFormField(controller: mobile, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)], decoration: InputDecoration(labelText: 'Mobile number'.tr))),
            ]),
          ]),
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel'.tr)),
      FilledButton(
        onPressed: () async {
          if (!formKey.currentState!.validate()) return;
          final body = {'name': en.text.trim(), 'nameTe': te.text.trim(), 'age': age.text.trim(), 'mobile': mobile.text.trim()};
          if (await run(() async => Api.put('${Endpoints.users}/${str(u['id'])}', body))) {
            if (context.mounted) Navigator.of(context).pop(true); // close first, then the message
            toast('Saved'.tr);
          }
        },
        child: Text('Save'.tr),
      ),
    ],
  )));
  return r == true;
}

Future<bool> handoverDialog(Map<String, dynamic> u) async {
  List<Map<String, dynamic>> others = [];
  try {
    others = (await Api.getList('${Endpoints.villages}/${str(u['villageId'])}/buyers')).where((b) => str(b['id']) != str(u['id'])).toList();
  } catch (e) {
    toast(errText(e), error: true);
    return false;
  }
  if (others.isEmpty) {
    toast('There is no other buyer in this village'.tr, error: true);
    return false;
  }
  final pick = await Get.dialog<Map<String, dynamic>>(AlertDialog(
    title: Text('Give all farmers to:'.tr),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      for (final b in others) ListTile(leading: const Icon(Icons.person), title: Text(locName(b), style: const TextStyle(fontSize: 17)), onTap: () => Get.back(result: b)),
    ]),
    actions: [TextButton(onPressed: () => Get.back(), child: Text('Cancel'.tr))],
  ));
  if (pick == null) return false;
  if (!await confirm('Hand over all farmers', 'All farmers of this buyer will move to the buyer you chose. Continue?', danger: true)) return false;
  var moved = 0;
  final ok = await run(() async {
    final r = asMap(await Api.post('${Endpoints.users}/${str(u['id'])}/handover', {'toBuyerId': pick['id']}));
    moved = intOf(r['moved']);
  });
  if (ok) toast('$moved ${'farmers moved'.tr}');
  return ok;
}