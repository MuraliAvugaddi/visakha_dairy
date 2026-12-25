// node_page.dart — ONE page for every level:  All units -> Unit -> BCC -> Village.
// It shows: where you are (breadcrumbs), the numbers, the boxes below (BCCs in a unit, villages in a BCC ...),
// the employees of this place, and (in a village) the farmers. Tap any box to go one level down.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'employee_page.dart';
import 'farmer_list_page.dart';
import 'farmers_page.dart';
import 'node_forms.dart';

class NodeController extends DataController<Map<String, dynamic>> {
  final String type, id;
  NodeController(this.type, this.id);
  @override
  Future<Map<String, dynamic>> load() => Api.getMap('/node', query: {'type': type, if (id.isNotEmpty) 'id': id});
}

const _childIcon = {'unit': Icons.apartment, 'bcc': Icons.account_tree_outlined, 'village': Icons.home_work_outlined};
const _childAdd = {'unit': 'Add unit', 'bcc': 'Add BCC', 'village': 'Add village'};
const _childTitle = {'unit': 'Units', 'bcc': 'BCCs (sub units)', 'village': 'Villages'};
const _typeName = {'root': 'All units', 'unit': 'Unit', 'bcc': 'BCC', 'village': 'Village'};

bool canOpenNode(String type) {
  if (type == 'root') return Api.role == 'superadmin';
  if (type == 'unit') return Api.role != 'bcc_head';
  return true;
}

Map<String, String> _excelFilter(String type, String id) => type == 'unit' ? {'unitId': id} : (type == 'bcc' ? {'bccId': id} : (type == 'village' ? {'villageId': id} : <String, String>{}));

class NodePage extends StatefulWidget {
  final String type, id;
  final bool top; // true when shown as a tab (no back arrow)
  const NodePage({super.key, required this.type, this.id = '', this.top = false});
  @override
  State<NodePage> createState() => _NodePageState();
}

class _NodePageState extends State<NodePage> {
  late final String tag;
  late final NodeController c;
  String _q = '';

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(NodeController(widget.type, widget.id), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<NodeController>(tag: tag);
    super.dispose();
  }

  Widget _crumbs(Map<String, dynamic> d) {
    final path = asList(d['path']);
    final items = <Widget>[];
    void add(String text, VoidCallback? onTap, {bool last = false}) {
      if (items.isNotEmpty) items.add(const Icon(Icons.chevron_right, size: 18, color: Brand.grey));
      items.add(InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(text, style: TextStyle(fontSize: 14, fontWeight: last ? FontWeight.w800 : FontWeight.w600, color: last ? Brand.ink : (onTap == null ? Brand.muted : Brand.blue))),
        ),
      ));
    }

    if (Api.role == 'superadmin' && widget.type != 'root') add('All units'.tr, () => Get.off(() => const NodePage(type: 'root'), preventDuplicates: false));
    for (final p in path) {
      final t = str(p['type']);
      add(locName(p), canOpenNode(t) ? () => Get.off(() => NodePage(type: t, id: str(p['id'])), preventDuplicates: false) : null);
    }
    if (widget.type != 'root') add(locName(d), null, last: true);
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: items));
  }

  /// the digits already fixed above this level, for the "PD number example" line
  String _codes(Map<String, dynamic> d, {required bool includeSelf}) {
    final b = StringBuffer();
    for (final p in asList(d['path'])) {
      b.write(str(p['code']));
    }
    if (includeSelf && widget.type != 'root') b.write(str(d['code']));
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final body = GetX<NodeController>(
      tag: tag,
      builder: (ctl) => ctl.view((d, reload) {
        final type = widget.type;
        final can = asMap(d['can']);
        final counts = asMap(d['counts']);
        final stats = asMap(d['stats']);
        final kidType = str(d['childType']);
        final kids = asList(d['children']);
        final emps = asList(d['employees']);
        final empRole = str(d['employeeRole']);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
            PageBody(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _crumbs(d),
                // ---- header ----
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Brand.blue, Brand.blueDark], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(color: Color(0x331E3CB4), blurRadius: 18, offset: Offset(0, 8))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(color: Colors.white.withAlpha(38), borderRadius: BorderRadius.circular(16)),
                        child: Icon(type == 'root' ? Icons.dashboard_outlined : (_childIcon[type] ?? Icons.apartment), color: Colors.white, size: 29),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text((_typeName[type] ?? '').tr, style: const TextStyle(fontSize: 13, color: Color(0xFFC9D2F2), fontWeight: FontWeight.w600)),
                          Text(locName(d), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
                          if (type != 'root')
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Wrap(spacing: 8, runSpacing: 4, children: [
                                _heroTag('${'Code'.tr} ${str(d['code'])}'),
                                if (type == 'village' && str(d['prefix']).isNotEmpty) _heroTag('PD ${str(d['prefix'])}…'),
                              ]),
                            ),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      if (can['edit'] == true && type != 'root') _heroButton('Edit', Icons.edit, () async {
                        if (await nodeDialog(type: type, item: d, prefixHead: _codes(d, includeSelf: false))) reload();
                      }),
                      _heroButton('All farmers list', Icons.format_list_numbered, () => _openList(d, '')),
                      _heroButton('Download Excel', Icons.download, () => downloadExcel(_excelFilter(type, widget.id), locName(d))),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                // ---- numbers ----
                TileGrid([
                  StatTile(intOf(counts['total']), 'All farmers', Brand.blue, Icons.groups, onTap: () => _openList(d, '')),
                  StatTile(intOf(counts['active']), 'Active', Brand.green, Icons.check_circle_outline, onTap: () => _openList(d, 'active')),
                  StatTile(intOf(counts['inactive']), 'Inactive', Brand.amber, Icons.pause_circle_outline, onTap: () => _openList(d, 'inactive')),
                  StatTile(intOf(counts['dropout']), 'Dropout', Brand.red, Icons.person_off_outlined, onTap: () => _openList(d, 'dropout')),
                ]),
                if (stats.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (stats['units'] != null) Tag('${intOf(stats['units'])} ${'Units'.tr}'),
                    if (stats['bccs'] != null) Tag('${intOf(stats['bccs'])} ${'BCCs'.tr}'),
                    if (stats['villages'] != null) Tag('${intOf(stats['villages'])} ${'Villages'.tr}'),
                    if (stats['employees'] != null) Tag('${intOf(stats['employees'])} ${'Employees'.tr}', color: Brand.green),
                  ]),
                ],
                // ---- children ----
                if (kidType.isNotEmpty) ...[
                  SectionTitle(_childTitle[kidType] ?? '', trailing: can['addChild'] == true ? _addButton(_childAdd[kidType] ?? 'Add', () async {
                    if (await nodeDialog(type: kidType, parentId: widget.id, prefixHead: _codes(d, includeSelf: true))) reload();
                  }) : null),
                  if (kids.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                        style: const TextStyle(fontSize: 17),
                        decoration: InputDecoration(hintText: 'Search by name or code'.tr, prefixIcon: const Icon(Icons.search)),
                      ),
                    ),
                  if (kids.isEmpty)
                    EmptyBox(can['addChild'] == true ? 'Nothing here yet. Tap the green button to add.' : 'Nothing here yet', icon: _childIcon[kidType] ?? Icons.apartment)
                  else ...[
                    for (final k in kids.where((k) => _q.isEmpty || str(k['name']).toLowerCase().contains(_q) || str(k['nameTe']).contains(_q) || str(k['code']) == _q))
                      _kidCard(k, kidType, d, can['edit'] == true || can['addChild'] == true, reload),
                  ],
                ],
                // ---- employees ----
                if (type != 'root') ...[
                  // in a village the employees ARE the buyers: tap a buyer to see his farmers (active / inactive / dropout)
                  SectionTitle(type == 'village' ? 'Buyers' : 'Employees', trailing: can['addEmployee'] == true && empRole.isNotEmpty ? _addButton('Add employee', () async {
                    if (await addEmployeeDialog(role: empRole, targetId: widget.id, areaName: locName(d))) reload();
                  }) : null),
                  if (emps.isEmpty) EmptyBox(type == 'village' ? 'No buyers yet' : 'No employees yet', icon: Icons.badge_outlined) else for (final u in emps) EmployeeTile(u, onBack: reload),
                ] else if (emps.isNotEmpty) ...[
                  const SectionTitle('Employees'),
                  Text('Open a unit to see its employees and add new ones.'.tr, style: const TextStyle(color: Brand.muted)),
                ],
                // ---- farmers of a village ----
                if (type == 'village') ...[
                  const SectionTitle('Farmers'),
                  FarmersBlock({'villageId': widget.id}),
                ],
              ]),
            ),
          ]),
        );
      }),
    );
    if (widget.top) return body;
    return Scaffold(appBar: AppBar(title: Text((_typeName[widget.type] ?? '').tr)), body: body);
  }

  void _openList(Map<String, dynamic> d, String status) {
    final title = status.isEmpty ? locName(d) : '${locName(d)} · ${statusText(status).tr}';
    Get.to(() => FarmerListPage(title: title, base: _excelFilter(widget.type, widget.id), status: status));
  }

  Widget _heroTag(String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: Colors.white.withAlpha(38), borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
      );

  Widget _heroButton(String label, IconData icon, VoidCallback onTap) => OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label.tr),
        style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: Colors.white.withAlpha(140)), minimumSize: const Size(0, 42)),
      );

  Widget _addButton(String label, VoidCallback onTap) => FilledButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add, size: 20),
        label: Text(label.tr),
        style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 42)),
      );

  Widget _kidCard(Map<String, dynamic> k, String kidType, Map<String, dynamic> parent, bool canEdit, Future<void> Function() reload) {
    final sub = asMap(k['sub']);
    final counts = asMap(k['counts']);
    final open = canOpenNode(kidType);
    final chips = <Widget>[];
    if (sub['bccs'] != null) chips.add(Tag('${intOf(sub['bccs'])} ${'BCCs'.tr}'));
    if (sub['villages'] != null) chips.add(Tag('${intOf(sub['villages'])} ${'Villages'.tr}'));
    if (sub['buyers'] != null) chips.add(Tag('${intOf(sub['buyers'])} ${'Buyers'.tr}', color: Brand.green));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: open ? () async {
          await Get.to(() => NodePage(type: kidType, id: str(k['id'])), preventDuplicates: false);
          reload();
        } : null,
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: Brand.blueSoft, borderRadius: BorderRadius.circular(12)),
                child: Icon(_childIcon[kidType] ?? Icons.apartment, color: Brand.blue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(locName(k), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: [Tag('${'Code'.tr} ${str(k['code'])}', color: Brand.muted), ...chips]),
                ]),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Get.to(() => FarmerListPage(title: locName(k), base: _excelFilter(kidType, str(k['id'])))),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('${intOf(counts['total'])}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Brand.blue, height: 1.1)),
                    Text('farmers'.tr, style: const TextStyle(fontSize: 12, color: Brand.blue, decoration: TextDecoration.underline)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            StatusBar(counts),
            const SizedBox(height: 4),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (open)
                FilledButton.icon(
                  onPressed: () async {
                    await Get.to(() => NodePage(type: kidType, id: str(k['id'])), preventDuplicates: false);
                    reload();
                  },
                  icon: const Icon(Icons.arrow_forward, size: 18),
                  label: Text('Open'.tr),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
                ),
              const SizedBox(width: 6),
              if (canEdit)
                TextButton.icon(
                  onPressed: () async {
                    if (await nodeDialog(type: kidType, item: k, prefixHead: _codes(parent, includeSelf: true))) reload();
                  },
                  icon: const Icon(Icons.edit, size: 18),
                  label: Text('Edit'.tr),
                ),
              TextButton.icon(
                onPressed: () => downloadExcel(_excelFilter(kidType, str(k['id'])), locName(k)),
                icon: const Icon(Icons.download, size: 18),
                label: Text('Excel'.tr),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}