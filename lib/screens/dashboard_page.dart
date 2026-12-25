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
import 'farmer_form.dart';
import 'farmer_list_page.dart';
import 'farmers_page.dart';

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
  Get.to(() => FarmerListPage(title: status.isEmpty ? 'All farmers'.tr : statusText(status).tr, base: c.filters, status: status));
}

class _StatusPanel extends StatelessWidget {
  final Map<String, dynamic> t;
  const _StatusPanel(this.t);
  @override
  Widget build(BuildContext context) {
    final total = intOf(t['total']), a = intOf(t['active']), i = intOf(t['inactive']), d = intOf(t['dropout']);
    String pct(int n) => total == 0 ? '0%' : '${(n * 100 / total).round()}%';
    Widget line(Color col, String label, int n) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 10),
            Expanded(child: Text(label.tr, style: const TextStyle(fontSize: 15))),
            Text('$n', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            SizedBox(width: 48, child: Text(pct(n), textAlign: TextAlign.right, style: const TextStyle(fontSize: 14, color: Brand.muted))),
          ]),
        );
    return Panel(
      child: LayoutBuilder(builder: (context, box) {
        final donut = DonutChart(values: [a.toDouble(), i.toDouble(), d.toDouble()], colors: const [Brand.green, Brand.amber, Brand.red], centerText: '$total', centerLabel: 'farmers'.tr);
        final legend = Column(children: [line(Brand.green, 'Active', a), line(Brand.amber, 'Inactive', i), line(Brand.red, 'Dropout', d)]);
        if (box.maxWidth < 520) return Column(children: [donut, const SizedBox(height: 12), legend]);
        return Row(children: [donut, const SizedBox(width: 28), Expanded(child: legend)]);
      }),
    );
  }
}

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
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            PageBody(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (Api.isBuyer) _BuyerActions(),
                if (Api.isBoss) _Filters(c),
                const SizedBox(height: 12),
                TileGrid([
                  StatTile(intOf(t['total']), 'All farmers', Brand.blue, Icons.groups, onTap: Api.isBoss ? () => _list(c, '') : null),
                  StatTile(intOf(t['active']), 'Active (giving milk)', Brand.green, Icons.check_circle_outline, onTap: Api.isBoss ? () => _list(c, 'active') : null),
                  StatTile(intOf(t['inactive']), 'Inactive (not giving)', Brand.amber, Icons.pause_circle_outline, onTap: Api.isBoss ? () => _list(c, 'inactive') : null),
                  StatTile(intOf(t['dropout']), 'Dropout', Brand.red, Icons.person_off_outlined, onTap: Api.isBoss ? () => _list(c, 'dropout') : null),
                ]),
                const SizedBox(height: 12),
                _StatusPanel(t),
                if (intOf(d['pendingRequests']) > 0) ...[
                  const SizedBox(height: 10),
                  Panel(
                    color: Brand.amber.withAlpha(24),
                    child: Row(children: [
                      const Icon(Icons.hourglass_top, color: Brand.amber),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${intOf(d['pendingRequests'])} ${'requests are waiting for approval'.tr}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                    ]),
                  ),
                ],
                if (level.isNotEmpty && level != 'null' && rows.isNotEmpty) ...[
                  SectionTitle(_levelTitle(level)),
                  ...rows.map((r) => _BreakRow(r, onTap: level == 'buyerId' ? null : () => c.drill(level, str(r['id'])))),
                ],
                SectionTitle('Year report', trailing: _YearPicker(c)),
                _YearPanel(yr),
                if (Api.isBoss) ...[
                  const SizedBox(height: 16),
                  Obx(() => BigButton(c.downloading.value ? 'Please wait...' : 'Download Excel', Icons.download, c.downloading.value ? null : c.excel, color: Brand.green)),
                ],
                const SizedBox(height: 30),
              ]),
            ),
          ]),
        );
      }),
    );
  }
}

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

class _BuyerActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Panel(
          color: Brand.blue,
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Namaste'.tr, style: const TextStyle(color: Colors.white70, fontSize: 15)),
            Text(str(Api.user['name']), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('${'Village'.tr}: ${locName(Api.user['village'])}  (${str(asMap(Api.user['village'])['code'])})', style: const TextStyle(color: Colors.white, fontSize: 16)),
          ]),
        ),
        const SizedBox(height: 12),
        BigButton('Add new farmer', Icons.person_add_alt_1, () async {
          await Get.to(() => const FarmerFormPage());
          if (Get.isRegistered<DashController>()) Get.find<DashController>().reload(silent: true);
        }, color: Brand.green),
        const SizedBox(height: 10),
        BigButton('My farmers', Icons.groups, () => Get.to(() => Scaffold(appBar: AppBar(title: Text('My farmers'.tr)), body: const FarmersPage())), outlined: true),
      ]);
}

class _Filters extends StatelessWidget {
  final DashController c;
  const _Filters(this.c);

  Widget drop(String label, String value, List<Map<String, dynamic>> items, void Function(String) onChange) {
    return Expanded(
      child: DropdownButtonFormField<String>(
        value: items.any((e) => str(e['id']) == value) ? value : '',
        isExpanded: true,
        decoration: InputDecoration(labelText: label.tr, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
        items: [
          DropdownMenuItem(value: '', child: Text('All'.tr)),
          ...items.map((e) => DropdownMenuItem(value: str(e['id']), child: Text('${locName(e)} (${str(e['code'])})', overflow: TextOverflow.ellipsis))),
        ],
        onChanged: (v) => onChange(v ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Obx(() {
        final u = c.unitId.value, b = c.bccId.value;
        final bccs = c.bccs.where((e) => u.isEmpty || str(e['unitId']) == u).toList();
        final vils = c.villages.where((e) => (u.isEmpty || str(e['unitId']) == u) && (b.isEmpty || str(e['bccId']) == b)).toList();
        final showUnit = Api.role == 'superadmin', showBcc = Api.role != 'bcc_head';
        return Panel(
          child: LayoutBuilder(builder: (context, box) {
            final fields = <Widget>[
              if (showUnit) drop('Unit', u, c.units, c.setUnit),
              if (showBcc) drop('BCC', b, bccs, c.setBcc),
              drop('Village', c.villageId.value, vils, c.setVillage),
            ];
            if (box.maxWidth < 560) {
              return Column(children: [
                for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 10), child: Row(children: [f])),
              ]);
            }
            return Row(children: [for (var i = 0; i < fields.length; i++) ...[if (i > 0) const SizedBox(width: 10), fields[i]]]);
          }),
        );
      });
}

class _BreakRow extends StatelessWidget {
  final Map<String, dynamic> r;
  final VoidCallback? onTap;
  const _BreakRow(this.r, {this.onTap});
  @override
  Widget build(BuildContext context) {
    final total = intOf(r['total']), a = intOf(r['active']), i = intOf(r['inactive']), d = intOf(r['dropout']);
    Widget seg(int n, Color col) => n <= 0 ? const SizedBox.shrink() : Expanded(flex: n, child: Container(color: col));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Panel(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(locName(r) + (str(r['code']).isNotEmpty ? '  (${str(r['code'])})' : ''), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              Text('$total', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Brand.blue)),
              if (onTap != null) const Icon(Icons.chevron_right, color: Brand.grey),
            ]),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(height: 10, child: total == 0 ? Container(color: Brand.line) : Row(children: [seg(a, Brand.green), seg(i, Brand.amber), seg(d, Brand.red)])),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 2, children: [
              _dot(Brand.green, '${'Active'.tr} $a'),
              _dot(Brand.amber, '${'Inactive'.tr} $i'),
              _dot(Brand.red, '${'Dropout'.tr} $d'),
              if (intOf(r['transferred']) > 0) _dot(Brand.blue, '${'Transferred'.tr} ${intOf(r['transferred'])}'),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _dot(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(t, style: const TextStyle(fontSize: 14, color: Brand.muted)),
      ]);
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

class _YearPanel extends StatelessWidget {
  final Map<String, dynamic> yr;
  const _YearPanel(this.yr);
  @override
  Widget build(BuildContext context) {
    final months = asList(yr['months']);
    var top = 1;
    for (final m in months) {
      top = [top, intOf(m['joined']), intOf(m['dropout'])].reduce((a, b) => a > b ? a : b);
    }
    const names = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _num(intOf(yr['joined']), 'New farmers', Brand.green),
          _num(intOf(yr['dropout']), 'Dropouts', Brand.red),
          _num(intOf(yr['transfers']), 'Transfers', Brand.blue),
        ]),
        const SizedBox(height: 16),
        MonthlyChart(joined: [for (final m in months) intOf(m['joined'])], dropout: [for (final m in months) intOf(m['dropout'])]),
        const SizedBox(height: 6),
        Row(children: [
          Container(width: 10, height: 10, color: Brand.green),
          const SizedBox(width: 5),
          Text('New farmers'.tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
          const SizedBox(width: 14),
          Container(width: 10, height: 10, color: Brand.red),
          const SizedBox(width: 5),
          Text('Dropouts'.tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ]),
      ]),
    );
  }

  Widget _num(int n, String label, Color c) => Expanded(
        child: Column(children: [
          Text('$n', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: c)),
          Text(label.tr, style: const TextStyle(fontSize: 13, color: Brand.muted), textAlign: TextAlign.center),
        ]),
      );
}
