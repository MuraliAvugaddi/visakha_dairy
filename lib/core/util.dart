// util.dart — safe JSON reading and small helpers.
import 'package:get/get.dart';

List<Map<String, dynamic>> asList(dynamic x) =>
    x is List ? x.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];
Map<String, dynamic> asMap(dynamic x) => x is Map ? Map<String, dynamic>.from(x) : <String, dynamic>{};
String str(dynamic x, [String d = '']) => x == null ? d : x.toString();
int intOf(dynamic x, [int d = 0]) => x is num ? x.toInt() : (int.tryParse(str(x)) ?? d);

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String fmtDay(dynamic v) {
  final d = v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
  if (d == null) return '-';
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

bool get isTelugu => (Get.locale?.languageCode ?? 'te') == 'te';

/// A unit / BCC / village name in the language the person chose (falls back to English).
String locName(dynamic m) {
  final map = asMap(m);
  final te = str(map['nameTe']);
  if (isTelugu && te.isNotEmpty) return te;
  return str(map['name']);
}

/// "8 / 700 / 60" style code chain
String codeChain(Map<String, dynamic> f) =>
    [asMap(f['unit'])['code'], asMap(f['bcc'])['code'], asMap(f['village'])['code']].where((e) => e != null).join(' / ');

const roleKeys = {'superadmin': 'Super Admin', 'unit_head': 'Unit head', 'bcc_head': 'BCC head', 'buyer': 'Village buyer'};
String roleLabel(dynamic r) => (roleKeys[str(r)] ?? str(r)).tr;
