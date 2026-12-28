// node_page.dart — ONE page for every level: All units -> Unit -> BCC -> Village.
// Upgraded responsive UI/UX for both mobile app and web.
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

class NodeController extends DataController {
  final String type, id;
  NodeController(this.type, this.id);
  @override
  Future<Map<String, dynamic>> load() =>
      Api.getMap('/node', query: {'type': type, if (id.isNotEmpty) 'id': id});
}

const _childAdd = {
  'unit': 'Add unit',
  'bcc': 'Add BCC',
  'village': 'Add village'
};
const _childTitle = {
  'unit': 'Units',
  'bcc': 'BCCs (sub units)',
  'village': 'Villages'
};
const _typeName = {
  'root': 'All units',
  'unit': 'Unit',
  'bcc': 'BCC',
  'village': 'Village'
};

bool canOpenNode(String type) {
  if (type == 'root') return Api.role == 'superadmin';
  if (type == 'unit') return Api.role != 'bcc_head';
  return true;
}

Map<String, String> _excelFilter(String type, String id) => type == 'unit'
    ? {'unitId': id}
    : (type == 'bcc'
        ? {'bccId': id}
        : (type == 'village' ? {'villageId': id} : <String, String>{}));

// Soft, light surface tints derived cleanly from brand tones
const _pageTint = Color(0xFFF6F8FA);
const _cardBorder = Color(0xFFE6EAF0);
const _chipBg = Color(0xFFF1F5F9);
const _greenSoft = Color(0xFFECFDF3);
const _amberSoft = Color(0xFFFFF8EB);
const _redSoft = Color(0xFFFEF2F2);
const _slateSoft = Color(0xFFF3F6FA);

class NodePage extends StatefulWidget {
  final String type, id;
  final bool top; // true when shown as a tab (no back arrow)
  const NodePage(
      {super.key, required this.type, this.id = '', this.top = false});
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

  IconData _typeIcon(String type) {
    switch (type) {
      case 'root':
        return Icons.public_rounded;
      case 'unit':
        return Icons.domain_rounded;
      case 'bcc':
        return Icons.hub_outlined;
      case 'village':
        return Icons.location_on_outlined;
      default:
        return Icons.folder_open_rounded;
    }
  }

  Widget _crumbs(Map<String, dynamic> d) {
    final path = asList(d['path']);
    final items = <Widget>[];
    void add(String text, VoidCallback? onTap, {bool last = false}) {
      if (items.isNotEmpty) {
        items.add(const Padding(
          padding: EdgeInsets.symmetric(horizontal: 2),
          child: Icon(Icons.chevron_right_rounded, size: 17, color: Brand.grey),
        ));
      }
      items.add(InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: last ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: last ? Border.all(color: _cardBorder) : null,
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: last ? FontWeight.w700 : FontWeight.w600,
              color:
                  last ? Brand.ink : (onTap == null ? Brand.muted : Brand.blue),
            ),
          ),
        ),
      ));
    }

    if (Api.role == 'superadmin' && widget.type != 'root') {
      add(
          'All units'.tr,
          () => Get.off(() => const NodePage(type: 'root'),
              preventDuplicates: false));
    }
    for (final p in path) {
      final t = str(p['type']);
      add(
        locName(p),
        canOpenNode(t)
            ? () => Get.off(() => NodePage(type: t, id: str(p['id'])),
                preventDuplicates: false)
            : null,
      );
    }
    if (widget.type != 'root') add(locName(d), null, last: true);
    if (items.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 4,
          children: items),
    );
  }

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
    final body = Container(
      color: _pageTint,
      child: GetX<NodeController>(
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
          final shown = kids
              .where((k) =>
                  _q.isEmpty ||
                  str(k['name']).toLowerCase().contains(_q) ||
                  str(k['nameTe']).contains(_q) ||
                  str(k['code']).contains(_q))
              .toList();

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              children: [
                PageBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _crumbs(d),
                      _header(d, type, can, stats, reload),
                      const SizedBox(height: 16),
                      _numbers(d, counts),

                      // ---- Child nodes (Units / BCCs / Villages) ----
                      if (kidType.isNotEmpty) ...[
                        _sectionHead(
                          (_childTitle[kidType] ?? '').tr,
                          count: kids.length,
                          trailing: can['addChild'] == true
                              ? _addButton(_childAdd[kidType] ?? 'Add',
                                  () async {
                                  if (await nodeDialog(
                                    type: kidType,
                                    parentId: widget.id,
                                    prefixHead: _codes(d, includeSelf: true),
                                  )) {
                                    reload();
                                  }
                                })
                              : null,
                        ),
                        _Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (kids.isNotEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(14, 14, 14, 12),
                                  child: TextField(
                                    onChanged: (v) => setState(
                                        () => _q = v.trim().toLowerCase()),
                                    style: const TextStyle(
                                        fontSize: 15.5, color: Brand.ink),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: _pageTint,
                                      hintText: 'Search by name or code'.tr,
                                      hintStyle:
                                          const TextStyle(color: Brand.muted),
                                      prefixIcon: const Icon(
                                          Icons.search_rounded,
                                          size: 20,
                                          color: Brand.muted),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 12),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                            color: _cardBorder),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                            color: Brand.blue, width: 1.4),
                                      ),
                                    ),
                                  ),
                                ),
                              if (kids.isEmpty)
                                _emptyState(
                                  icon: _typeIcon(kidType),
                                  text: (can['addChild'] == true
                                          ? 'Nothing here yet. Tap the green button to add.'
                                          : 'Nothing here yet')
                                      .tr,
                                )
                              else ...[
                                _listHead(kidType),
                                for (var n = 0; n < shown.length; n++) ...[
                                  if (n > 0)
                                    const Divider(
                                        height: 1, color: _cardBorder),
                                  _kidRow(
                                    shown[n],
                                    kidType,
                                    d,
                                    can['edit'] == true ||
                                        can['addChild'] == true,
                                    reload,
                                  ),
                                ],
                                if (shown.isEmpty)
                                  _emptyState(
                                      icon: Icons.search_off_rounded,
                                      text: 'Nothing found'.tr),
                              ],
                            ],
                          ),
                        ),
                      ],

                      // ---- Employees (in a village: buyers) ----
                      if (type != 'root') ...[
                        _sectionHead(
                          (type == 'village'
                                  ? 'PC of this village'
                                  : 'Employees')
                              .tr,
                          count: emps.length,
                          trailing: can['addEmployee'] == true &&
                                  empRole.isNotEmpty &&
                                  !(type == 'village' && emps.isNotEmpty)
                              ? _addButton(
                                  type == 'village' ? 'Add PC' : 'Add employee',
                                  () async {
                                  if (await addEmployeeDialog(
                                    role: empRole,
                                    targetId: widget.id,
                                    areaName: locName(d),
                                  )) {
                                    reload();
                                  }
                                })
                              : null,
                        ),
                        if (emps.isEmpty)
                          _Card(
                            child: _emptyState(
                              icon: Icons.people_outline_rounded,
                              text: (type == 'village'
                                      ? 'No PCs yet'
                                      : 'No employees yet')
                                  .tr,
                            ),
                          )
                        else
                          for (final u in emps)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: EmployeeTile(u, onBack: reload),
                            ),
                      ] else if (emps.isNotEmpty) ...[
                        _sectionHead('Employees'.tr),
                        _Card(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded,
                                  size: 19, color: Brand.blue),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Open a unit to see its employees and add new ones.'
                                      .tr,
                                  style: const TextStyle(
                                      color: Brand.muted, fontSize: 14.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // ---- Farmers of a village ----
                      if (type == 'village') ...[
                        _sectionHead('Farmers'.tr),
                        FarmersBlock({'villageId': widget.id}),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );

    if (widget.top) return body;
    return Scaffold(
      backgroundColor: _pageTint,
      appBar: AppBar(
        title: Text((_typeName[widget.type] ?? '').tr),
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: body,
    );
  }

  Future<void> _openList(Map<String, dynamic> d, String status) async {
    final title = status.isEmpty
        ? locName(d)
        : '${locName(d)} · ${statusText(status).tr}';
    await Get.to(() => FarmerListPage(
        title: title,
        base: _excelFilter(widget.type, widget.id),
        status: status));
    c.reload(silent: true); // a farmer may have changed while the list was open
  }

  void _open(String kidType, Map<String, dynamic> k,
      Future<void> Function() reload) async {
    await Get.to(() => NodePage(type: kidType, id: str(k['id'])),
        preventDuplicates: false);
    reload();
  }

  // ---------- UI Components ----------

  Widget _header(
    Map<String, dynamic> d,
    String type,
    Map<String, dynamic> can,
    Map<String, dynamic> stats,
    Future<void> Function() reload,
  ) {
    final facts = <String>[
      if (type != 'root') '${'Code'.tr} ${str(d['code'])}',
      if (type == 'village' && str(d['prefix']).isNotEmpty)
        'PD ${str(d['prefix'])}…',
      if (stats['units'] != null) '${intOf(stats['units'])} ${'Units'.tr}',
      if (stats['bccs'] != null) '${intOf(stats['bccs'])} ${'BCCs'.tr}',
      if (stats['villages'] != null)
        '${intOf(stats['villages'])} ${'Villages'.tr}',
      if (stats['employees'] != null)
        '${intOf(stats['employees'])} ${'Employees'.tr}',
    ];

    return _Card(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Brand.blueSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_typeIcon(type), color: Brand.blue, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (_typeName[type] ?? '').tr.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w700,
                        color: Brand.blue,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      locName(d),
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: Brand.ink,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: facts
                  .map((f) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _chipBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          f,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Brand.muted,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1, color: _cardBorder),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (can['edit'] == true && type != 'root')
                _actionChip('Edit', Icons.edit_outlined, () async {
                  if (await nodeDialog(
                      type: type,
                      item: d,
                      prefixHead: _codes(d, includeSelf: false))) {
                    reload();
                  }
                }),
              _actionChip('All farmers list', Icons.list_alt_rounded,
                  () => _openList(d, '')),
              _actionChip(
                'Download Excel',
                Icons.file_download_outlined,
                () => downloadExcel(_excelFilter(type, widget.id), locName(d)),
              ),
              if (type != 'root')
                _actionChip(
                  'Download all cards',
                  Icons.picture_as_pdf_outlined,
                  () =>
                      downloadCards(_excelFilter(type, widget.id), locName(d)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Four soft-tinted stat cards: 4-across on web/tablet, 2x2 grid on narrow phones.
  Widget _numbers(Map<String, dynamic> d, Map<String, dynamic> counts) {
    Widget statCard(
        String label, int n, Color fg, Color bg, String status, IconData icon) {
      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: () => _openList(d, status),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _cardBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.025),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: bg, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: fg, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$n',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: fg,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        label.tr,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Brand.muted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final cards = [
      statCard('All farmers', intOf(counts['total']), Brand.ink, _slateSoft, '',
          Icons.groups_rounded),
      statCard('Active', intOf(counts['active']), Brand.green, _greenSoft,
          'active', Icons.check_circle_outline_rounded),
      statCard('Inactive', intOf(counts['inactive']), Brand.amber, _amberSoft,
          'inactive', Icons.pause_circle_outline_rounded),
      statCard('Dropout', intOf(counts['dropout']), Brand.red, _redSoft,
          'dropout', Icons.person_off_outlined),
    ];

    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth >= 660) {
        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: cards[i]),
            ],
          ],
        );
      }
      return Column(
        children: [
          Row(children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1])
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3])
          ]),
        ],
      );
    });
  }

  Widget _sectionHead(String title, {int? count, Widget? trailing}) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 24, 0, 10),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Brand.ink),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (count != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                          color: _chipBg,
                          borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Brand.muted),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      );

  Widget _actionChip(String label, IconData icon, VoidCallback onTap) =>
      OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 17),
        label: Text(label.tr,
            style:
                const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: Brand.blue,
          backgroundColor: _slateSoft,
          side: const BorderSide(color: _cardBorder),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 36),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

  Widget _addButton(String label, VoidCallback onTap) => FilledButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(label.tr),
        style: FilledButton.styleFrom(
          backgroundColor: Brand.green,
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      );

  Widget _emptyState({required IconData icon, required String text}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration:
                  const BoxDecoration(color: _chipBg, shape: BoxShape.circle),
              child: Icon(icon, size: 22, color: Brand.muted),
            ),
            const SizedBox(height: 10),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Brand.muted, fontSize: 14.5)),
          ],
        ),
      );

  Widget _listHead(String kidType) => LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < 620)
          return const Divider(height: 1, color: _cardBorder);
        const st = TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Brand.muted,
            letterSpacing: 0.5);
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: const BoxDecoration(
            color: _pageTint,
            border:
                Border.symmetric(horizontal: BorderSide(color: _cardBorder)),
          ),
          child: Row(
            children: [
              SizedBox(
                  width: 56, child: Text('Code'.tr.toUpperCase(), style: st)),
              Expanded(child: Text('Name'.tr.toUpperCase(), style: st)),
              for (final t in ['Farmers', 'Active', 'Inactive', 'Dropout'])
                SizedBox(
                    width: 78,
                    child: Text(t.tr.toUpperCase(),
                        style: st, textAlign: TextAlign.right)),
              const SizedBox(width: 68),
            ],
          ),
        );
      });

  Widget _kidRow(
    Map<String, dynamic> k,
    String kidType,
    Map<String, dynamic> parent,
    bool canEdit,
    Future<void> Function() reload,
  ) {
    final sub = asMap(k['sub']);
    final counts = asMap(k['counts']);
    final open = canOpenNode(kidType);
    final facts = <String>[
      if (sub['bccs'] != null) '${intOf(sub['bccs'])} ${'BCCs'.tr}',
      if (sub['villages'] != null) '${intOf(sub['villages'])} ${'Villages'.tr}',
      if (sub['buyers'] != null)
        (intOf(sub['buyers']) == 0
            ? 'No PC yet'.tr
            : '${intOf(sub['buyers'])} ${'PC'.tr}'),
    ];
    final total = intOf(counts['total']),
        a = intOf(counts['active']),
        i = intOf(counts['inactive']),
        dr = intOf(counts['dropout']);

    final menu = PopupMenuButton<String>(
      tooltip: '',
      icon: const Icon(Icons.more_vert_rounded, color: Brand.muted, size: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (v) async {
        if (v == 'open') _open(kidType, k, reload);
        if (v == 'list') {
          await Get.to(() => FarmerListPage(
              title: locName(k), base: _excelFilter(kidType, str(k['id']))));
          reload();
        }
        if (v == 'edit' &&
            await nodeDialog(
                type: kidType,
                item: k,
                prefixHead: _codes(parent, includeSelf: true))) {
          reload();
        }
        if (v == 'excel')
          downloadExcel(_excelFilter(kidType, str(k['id'])), locName(k));
        if (v == 'cards')
          downloadCards(_excelFilter(kidType, str(k['id'])), locName(k));
      },
      itemBuilder: (_) => [
        if (open) PopupMenuItem(value: 'open', child: Text('Open'.tr)),
        PopupMenuItem(value: 'list', child: Text('All farmers list'.tr)),
        if (canEdit) PopupMenuItem(value: 'edit', child: Text('Edit'.tr)),
        PopupMenuItem(value: 'excel', child: Text('Download Excel'.tr)),
        PopupMenuItem(value: 'cards', child: Text('Download all cards'.tr)),
      ],
    );

    final code = Container(
      width: 46,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: Brand.blueSoft,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        str(k['code']),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: Brand.blue,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );

    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          locName(k),
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w600, color: Brand.ink),
          overflow: TextOverflow.ellipsis,
        ),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(facts.join('  ·  '),
              style: const TextStyle(fontSize: 12.5, color: Brand.muted)),
        ],
      ],
    );

    Widget num(int n, Color c, {bool bold = false}) => SizedBox(
          width: 78,
          child: Text(
            '$n',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 15,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: n == 0 && !bold ? Brand.grey : c,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: open ? () => _open(kidType, k, reload) : null,
        hoverColor: _pageTint,
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 620;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 6, 13),
            child: Row(
              children: [
                code,
                const SizedBox(width: 12),
                Expanded(
                  child: wide
                      ? name
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            name,
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                _miniPill('$total ${'farmers'.tr}', Brand.ink,
                                    _chipBg),
                                _miniPill('$a ${'Active'.tr}', Brand.green,
                                    _greenSoft),
                                _miniPill('$i ${'Inactive'.tr}', Brand.amber,
                                    _amberSoft),
                                _miniPill(
                                    '$dr ${'Dropout'.tr}', Brand.red, _redSoft),
                              ],
                            ),
                          ],
                        ),
                ),
                if (wide) ...[
                  num(total, Brand.ink, bold: true),
                  num(a, Brand.green),
                  num(i, Brand.amber),
                  num(dr, Brand.red),
                ],
                menu,
                if (open)
                  const Padding(
                    padding: EdgeInsets.only(right: 6),
                    child: Icon(Icons.chevron_right_rounded,
                        color: Brand.grey, size: 20),
                  )
                else
                  const SizedBox(width: 26),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _miniPill(String text, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(
          text,
          style:
              TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
        ),
      );
}

/// Soft elevated card with a subtle border for both mobile and web.
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const _Card({required this.child, this.padding = EdgeInsets.zero});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: child,
      );
}
