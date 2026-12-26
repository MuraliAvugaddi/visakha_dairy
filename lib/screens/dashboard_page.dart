// dashboard_page.dart — the first screen. Numbers for your area: how many farmers, active, inactive, dropout.
// Buyers see big buttons to add farmers. Bosses can filter by unit / BCC / village and download Excel.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/file_download.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import '../core/charts.dart';
import 'employee_page.dart' show PlainBox;
import 'farmer_form.dart';
import 'farmer_list_page.dart';
import 'farmers_page.dart';
import 'shell.dart' show ShellController;

class DashController extends DataController<Map<String, dynamic>> {
  final unitId = ''.obs, bccId = ''.obs, villageId = ''.obs;
  final year = DateTime.now().year.obs;
  final units = <Map<String, dynamic>>[].obs, bccs = <Map<String, dynamic>>[].obs, villages = <Map<String, dynamic>>[].obs;
  final downloading = false.obs;

  @override
  void onInit() {
    super.onInit();
    if (Api.isBoss) _loadLists();
  }

  Future<void> _loadLists() async {
    try {
      units.value = await Api.getList(Endpoints.units);
      bccs.value = await Api.getList(Endpoints.bccs);
      villages.value = await Api.getList(Endpoints.villages);
      // a unit head / BCC head is already inside one unit / BCC: pre-select so the lists below are short
    } catch (_) {}
  }

  Map<String, String> get filters => {
        if (unitId.value.isNotEmpty) 'unitId': unitId.value,
        if (bccId.value.isNotEmpty) 'bccId': bccId.value,
        if (villageId.value.isNotEmpty) 'villageId': villageId.value,
      };

  @override
  Future<Map<String, dynamic>> load() => Api.getMap(Endpoints.summary, query: {...filters, 'year': '${year.value}'});

  void setUnit(String v) {
    unitId.value = v;
    bccId.value = '';
    villageId.value = '';
    reload(silent: true);
  }

  void setBcc(String v) {
    bccId.value = v;
    villageId.value = '';
    reload(silent: true);
  }

  void setVillage(String v) {
    villageId.value = v;
    reload(silent: true);
  }

  /// tap on a row of the breakdown: go one level deeper
  void drill(String level, String id) {
    if (id.isEmpty) return;
    if (level == 'unitId') setUnit(id);
    if (level == 'bccId') setBcc(id);
    if (level == 'villageId') setVillage(id);
  }

  Future<void> excel() async {
    downloading.value = true;
    await run(() async {
      final url = await Api.downloadLink('/reports/export', filters);
      await downloadFile(url, 'Visakha-Dairy-farmers.xlsx');
    });
    downloading.value = false;
  }
}

void _list(DashController c, String status) {
  Get.to(() => FarmerListPage(title: status.isEmpty ? 'All farmers'.tr : statusText(status).tr, base: c.filters, status: status))?.then((_) => c.reload(silent: true));
}

// ---------------------------------------------------------------------------------------------
// The report page. Plain look, like the Units / Employees screens: one box per thing, thin lines.
// ---------------------------------------------------------------------------------------------

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<DashController>(
      init: DashController(),
      builder: (c) => c.view((d, reload) {
        final t = asMap(d['totals']);
        final level = str(d['level']);
        final rows = asList(d['breakdown']);
        final yr = asMap(d['year']);
        final pending = intOf(d['pendingRequests']);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 40), children: [
            PageBody(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (Api.isBuyer) _BuyerHeader() else _BossHeader(c),
                if (Api.isBoss) ...[const SizedBox(height: 14), _Filters(c)],
                const SizedBox(height: 14),
                _Numbers(c, t),
                if (pending > 0) _PendingNote(pending),
                if (level.isNotEmpty && level != 'null' && rows.isNotEmpty) ...[
                  _head(_levelTitle(level).tr),
                  _BreakTable(rows, t, onTap: level == 'buyerId' ? null : (id) => c.drill(level, id)),
                ],
                _head('Year report'.tr, trailing: _YearPicker(c)),
                _YearBox(yr),
              ]),
            ),
          ]),
        );
      }),
    );
  }
}

Widget _head(String t, {Widget? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 22, 0, 8),
      child: Row(children: [
        Expanded(child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink))),
        if (trailing != null) trailing,
      ]),
    );

String _levelTitle(String level) {
  switch (level) {
    case 'unitId':
      return 'By unit';
    case 'bccId':
      return 'By BCC (sub unit)';
    case 'villageId':
      return 'By village';
    default:
      return 'By buyer';
  }
}

/// Bosses: "Reports" + where the numbers are for + Download Excel at the top.
class _BossHeader extends StatelessWidget {
  final DashController c;
  const _BossHeader(this.c);
  @override
  Widget build(BuildContext context) => Obx(() {
        String nameOf(List<Map<String, dynamic>> l, String id) => locName(l.firstWhere((e) => str(e['id']) == id, orElse: () => <String, dynamic>{}));
        final where = [
          if (c.unitId.value.isNotEmpty) nameOf(c.units, c.unitId.value),
          if (c.bccId.value.isNotEmpty) nameOf(c.bccs, c.bccId.value),
          if (c.villageId.value.isNotEmpty) nameOf(c.villages, c.villageId.value),
        ].where((e) => e.isNotEmpty).join('  ›  ');
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Reports'.tr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
              const SizedBox(height: 2),
              Text(where.isEmpty ? (Api.role == 'superadmin' ? 'All units'.tr : _scope()) : where, style: const TextStyle(fontSize: 14, color: Brand.muted)),
            ]),
          ),
          OutlinedButton.icon(
            onPressed: c.downloading.value ? null : c.excel,
            icon: c.downloading.value ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.file_download_outlined, size: 19),
            label: Text((c.downloading.value ? 'Please wait...' : 'Download Excel').tr),
            style: OutlinedButton.styleFrom(foregroundColor: Brand.green, side: BorderSide(color: Brand.green.withAlpha(140)), minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ]);
      });

  String _scope() => Api.role == 'unit_head' ? locName(Api.user['unit']) : locName(Api.user['bcc']);
}

/// Buyers: hello + village, and the two things they do most.
class _BuyerHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlainBox(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Namaste'.tr, style: const TextStyle(fontSize: 14, color: Brand.muted)),
          Text(locName(Api.user), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
          Text('${'Village'.tr}: ${locName(Api.user['village'])}  (${str(asMap(Api.user['village'])['code'])})', style: const TextStyle(fontSize: 15, color: Brand.muted)),
          const SizedBox(height: 12),
          Wrap(spacing: 10, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: () async {
                await Get.to(() => const FarmerFormPage());
                if (Get.isRegistered<DashController>()) Get.find<DashController>().reload(silent: true);
              },
              icon: const Icon(Icons.person_add_alt_1, size: 20),
              label: Text('Add new farmer'.tr),
              style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 46)),
            ),
            OutlinedButton.icon(
              onPressed: () => Get.to(() => Scaffold(appBar: AppBar(title: Text('My farmers'.tr)), body: const FarmersPage())),
              icon: const Icon(Icons.groups_outlined, size: 20),
              label: Text('My farmers'.tr),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
            ),
          ]),
        ]),
      );
}

/// Unit / BCC / Village pickers on one line, with "Clear" when something is chosen.
class _Filters extends StatelessWidget {
  final DashController c;
  const _Filters(this.c);

  Widget drop(String label, String value, List<Map<String, dynamic>> items, void Function(String) onChange) {
    return DropdownButtonFormField<String>(
      value: items.any((e) => str(e['id']) == value) ? value : '',
      isExpanded: true,
      isDense: true,
      decoration: InputDecoration(labelText: label.tr, fillColor: Brand.bg, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
      items: [
        DropdownMenuItem(value: '', child: Text('All'.tr)),
        ...items.map((e) => DropdownMenuItem(value: str(e['id']), child: Text('${locName(e)} (${str(e['code'])})', overflow: TextOverflow.ellipsis))),
      ],
      onChanged: (v) => onChange(v ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final u = c.unitId.value, b = c.bccId.value;
        final bccs = c.bccs.where((e) => u.isEmpty || str(e['unitId']) == u).toList();
        final vils = c.villages.where((e) => (u.isEmpty || str(e['unitId']) == u) && (b.isEmpty || str(e['bccId']) == b)).toList();
        final showUnit = Api.role == 'superadmin', showBcc = Api.role != 'bcc_head';
        final any = u.isNotEmpty || b.isNotEmpty || c.villageId.value.isNotEmpty;
        final fields = <Widget>[
          if (showUnit) drop('Unit', u, c.units, c.setUnit),
          if (showBcc) drop('BCC', b, bccs, c.setBcc),
          drop('Village', c.villageId.value, vils, c.setVillage),
        ];
        final clear = TextButton(
          onPressed: any ? () => c.setUnit('') : null,
          child: Text('Clear'.tr),
        );
        return PlainBox(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(builder: (context, box) {
            if (box.maxWidth < 560) {
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: f),
                if (any) Align(alignment: Alignment.centerRight, child: clear),
              ]);
            }
            return Row(children: [
              for (var i = 0; i < fields.length; i++) ...[if (i > 0) const SizedBox(width: 10), Expanded(child: fields[i])],
              const SizedBox(width: 6),
              clear,
            ]);
          }),
        );
      });
}

/// One box: the four numbers in columns, and under them one bar split by status with the % of each.
class _Numbers extends StatelessWidget {
  final DashController c;
  final Map<String, dynamic> t;
  const _Numbers(this.c, this.t);
  @override
  Widget build(BuildContext context) {
    final total = intOf(t['total']), a = intOf(t['active']), i = intOf(t['inactive']), d = intOf(t['dropout']);
    String pct(int n) => total == 0 ? '0%' : '${(n * 100 / total).round()}%';
    Widget cell(String label, int n, Color col, String status, {String? sub}) => Expanded(
          child: InkWell(
            onTap: Api.isBoss ? () => _list(c, status) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              child: Column(children: [
                Text('$n', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: col, height: 1.1)),
                const SizedBox(height: 2),
                Text(label.tr, style: const TextStyle(fontSize: 13, color: Brand.muted), textAlign: TextAlign.center),
                if (sub != null) Text(sub, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: col.withAlpha(200))),
              ]),
            ),
          ),
        );
    Widget seg(int n, Color col) => n <= 0 ? const SizedBox.shrink() : Expanded(flex: n, child: Container(color: col));
    const sep = SizedBox(height: 48, child: VerticalDivider(width: 1, color: Brand.line));
    return PlainBox(
      child: Column(children: [
        Row(children: [
          cell('All farmers', total, Brand.ink, ''),
          sep,
          cell('Active (giving milk)', a, Brand.green, 'active', sub: pct(a)),
          sep,
          cell('Inactive (not giving)', i, Brand.amber, 'inactive', sub: pct(i)),
          sep,
          cell('Dropout', d, Brand.red, 'dropout', sub: pct(d)),
        ]),
        const Divider(height: 1, color: Brand.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(height: 10, child: total == 0 ? Container(color: Brand.line) : Row(children: [seg(a, Brand.green), seg(i, Brand.amber), seg(d, Brand.red)])),
          ),
        ),
      ]),
    );
  }
}

/// "2 requests are waiting for approval  ·  Open" — a thin amber line, tap to go to Approvals.
class _PendingNote extends StatelessWidget {
  final int n;
  const _PendingNote(this.n);
  @override
  Widget build(BuildContext context) {
    final canJump = Api.isBoss && Get.isRegistered<ShellController>();
    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(color: Brand.amber.withAlpha(22), borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: Brand.amber, width: 3))),
      child: InkWell(
        onTap: canJump ? () => Get.find<ShellController>().index.value = 2 : null, // tab 2 = Approvals for every boss
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(children: [
            const Icon(Icons.hourglass_top, size: 19, color: Brand.amber),
            const SizedBox(width: 8),
            Expanded(child: Text('$n ${'requests are waiting for approval'.tr}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Brand.ink))),
            if (canJump) Text('Open'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.blue)),
            if (canJump) const Icon(Icons.chevron_right, size: 18, color: Brand.blue),
          ]),
        ),
      ),
    );
  }
}

/// The breakdown as a register: one row per unit / BCC / village / buyer, a TOTAL row at the bottom.
class _BreakTable extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  final Map<String, dynamic> totals;
  final void Function(String id)? onTap;
  const _BreakTable(this.rows, this.totals, {this.onTap});

  @override
  Widget build(BuildContext context) {
    final showTr = rows.any((r) => intOf(r['transferred']) > 0);
    return PlainBox(
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 620;
        const head = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: 0.4);
        Widget n(int v, Color col, {bool bold = false}) => SizedBox(
              width: 74,
              child: Text('$v', textAlign: TextAlign.right, style: TextStyle(fontSize: 15, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: v == 0 && !bold ? Brand.grey : col, fontFeatures: const [FontFeature.tabularFigures()])),
            );
        Widget line(Map<String, dynamic> r, {bool total = false}) {
          final a = intOf(r['active']), i = intOf(r['inactive']), d = intOf(r['dropout']), all = intOf(r['total']);
          final name = total ? 'TOTAL'.tr : locName(r) + (str(r['code']).isNotEmpty ? '  (${str(r['code'])})' : '');
          final tap = !total && onTap != null ? () => onTap!(str(r['id'])) : null;
          final nameStyle = TextStyle(fontSize: 16, fontWeight: total ? FontWeight.w800 : FontWeight.w600, color: Brand.ink);
          return InkWell(
            onTap: tap,
            child: Container(
              color: total ? Brand.bg : null,
              padding: EdgeInsets.fromLTRB(16, 12, tap != null ? 4 : 16, 12),
              child: Row(children: [
                Expanded(
                  child: wide
                      ? Text(name, style: nameStyle, overflow: TextOverflow.ellipsis)
                      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name, style: nameStyle, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text.rich(TextSpan(style: const TextStyle(fontSize: 13), children: [
                            TextSpan(text: '$a ${'Active'.tr}', style: const TextStyle(color: Brand.green)),
                            const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
                            TextSpan(text: '$i ${'Inactive'.tr}', style: const TextStyle(color: Brand.amber)),
                            const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
                            TextSpan(text: '$d ${'Dropout'.tr}', style: const TextStyle(color: Brand.red)),
                          ])),
                        ]),
                ),
                if (wide) ...[n(a, Brand.green), n(i, Brand.amber), n(d, Brand.red), if (showTr) n(intOf(r['transferred']), Brand.blue)],
                n(all, Brand.ink, bold: true),
                if (onTap != null) SizedBox(width: 28, child: tap != null ? const Icon(Icons.chevron_right, color: Brand.grey) : null),
              ]),
            ),
          );
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            color: Brand.bg,
            padding: EdgeInsets.fromLTRB(16, 8, onTap != null ? 4 : 16, 8),
            child: Row(children: [
              Expanded(child: Text('Name'.tr.toUpperCase(), style: head)),
              if (wide) ...[
                for (final h in ['Active', 'Inactive', 'Dropout', if (showTr) 'Transferred']) SizedBox(width: 74, child: Text(h.tr.toUpperCase(), style: head, textAlign: TextAlign.right)),
              ],
              SizedBox(width: 74, child: Text('Farmers'.tr.toUpperCase(), style: head, textAlign: TextAlign.right)),
              if (onTap != null) const SizedBox(width: 28),
            ]),
          ),
          for (final r in rows) ...[const Divider(height: 1, color: Brand.line), line(r)],
          if (rows.length > 1) ...[const Divider(height: 1, color: Brand.line), line(totals, total: true)],
        ]);
      }),
    );
  }
}

/// The chosen year: three numbers in a row, then the month-by-month chart.
class _YearBox extends StatelessWidget {
  final Map<String, dynamic> yr;
  const _YearBox(this.yr);
  @override
  Widget build(BuildContext context) {
    final months = asList(yr['months']);
    Widget num(int n, String label, Color c) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: c, height: 1.1)),
              const SizedBox(height: 2),
              Text(label.tr, style: const TextStyle(fontSize: 13, color: Brand.muted), textAlign: TextAlign.center),
            ]),
          ),
        );
    const sep = SizedBox(height: 44, child: VerticalDivider(width: 1, color: Brand.line));
    Widget key(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 6),
          Text(t.tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ]);
    return PlainBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          num(intOf(yr['joined']), 'New farmers', Brand.green),
          sep,
          num(intOf(yr['dropout']), 'Dropouts', Brand.red),
          sep,
          num(intOf(yr['transfers']), 'Transfers', Brand.blue),
        ]),
        const Divider(height: 1, color: Brand.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text('Month by month'.tr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Brand.ink))),
              key(Brand.green, 'New farmers'),
              const SizedBox(width: 14),
              key(Brand.red, 'Dropouts'),
            ]),
            const SizedBox(height: 12),
            MonthlyChart(joined: [for (final m in months) intOf(m['joined'])], dropout: [for (final m in months) intOf(m['dropout'])]),
          ]),
        ),
      ]),
    );
  }
}

class _YearPicker extends StatelessWidget {
  final DashController c;
  const _YearPicker(this.c);
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().year;
    return Obx(() => DropdownButton<int>(
          value: c.year.value,
          underline: const SizedBox.shrink(),
          items: [for (var y = now; y >= now - 4; y--) DropdownMenuItem(value: y, child: Text('$y', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)))],
          onChanged: (v) {
            c.year.value = v ?? now;
            c.reload(silent: true);
          },
        ));
  }
}