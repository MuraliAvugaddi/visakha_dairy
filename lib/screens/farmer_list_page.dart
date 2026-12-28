// farmer_list_page.dart — every farmer of a place as a table with a SERIAL NUMBER:
// S.No · Name · PD number · Village · Age · Mobile · Status.  Tap a row to open the farmer.
// Opened when the admin taps "All farmers" / "Active" / "Inactive" / "Dropout" on a unit, BCC, village or employee page.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/file_download.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'farmer_detail.dart';
import 'farmers_page.dart';

class FarmerListPage extends StatefulWidget {
  final String title;
  final Map<String, String> base; // for example {'bccId': '...'}
  final String status; // '' = all
  const FarmerListPage({super.key, required this.title, required this.base, this.status = ''});
  @override
  State<FarmerListPage> createState() => _FarmerListPageState();
}

class _FarmerListPageState extends State<FarmerListPage> {
  late final String tag;
  late final FarmersController c;
  // tick farmers to download only their cards (BCC head and above; a PC does not download cards)
  final selected = <String>{}.obs;
  bool get canCards => Api.isBoss;

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(FarmersController(widget.base, status: widget.status, limit: 50), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<FarmersController>(tag: tag);
    super.dispose();
  }

  Future<void> _cards({required bool onlyTicked}) async {
    if (onlyTicked && selected.isEmpty) return;
    await run(() async {
      final q = <String, String>{};
      if (onlyTicked) {
        q['ids'] = selected.join(',');
      } else {
        q.addAll(widget.base);
        if (c.status.value.isNotEmpty) q['status'] = c.status.value;
      }
      final url = await Api.downloadLink('/cards.pdf', q);
      await downloadFile(url, 'Sukhibhava-Cards.pdf');
    }, done: 'Cards are ready');
  }

  Widget _tick(String id) => SizedBox(
        width: 40,
        child: Obx(() => Checkbox(value: selected.contains(id), onChanged: (v) => v == true ? selected.add(id) : selected.remove(id))),
      );

  Widget _cardBar() => SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Brand.line))),
          child: Obx(() => Wrap(spacing: 10, runSpacing: 8, alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                TextButton(
                  onPressed: () {
                    final all = c.items.map((f) => str(f['id'])).toList();
                    if (selected.length >= all.length) {
                      selected.clear();
                    } else {
                      selected.addAll(all);
                    }
                  },
                  child: Text('Tick all shown'.tr),
                ),
                FilledButton.icon(
                  onPressed: selected.isEmpty ? null : () => _cards(onlyTicked: true),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text('${'Download selected cards'.tr} (${selected.length})'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _cards(onlyTicked: false),
                  icon: const Icon(Icons.download),
                  label: Text('Download all cards'.tr),
                ),
              ])),
        ),
      );

  static const _w = {'no': 52.0, 'pd': 130.0, 'age': 54.0, 'mobile': 120.0, 'status': 92.0};

  Widget _cell(String t, double w, {bool bold = false, Color? color, TextAlign align = TextAlign.left}) =>
      SizedBox(width: w, child: Text(t, textAlign: align, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: color ?? Brand.ink)));

  Widget _header() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: const BoxDecoration(color: Brand.blue, borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
        child: Row(children: [
          if (canCards) const SizedBox(width: 40),
          SizedBox(width: _w['no'], child: Text('S.No'.tr, style: _hs)),
          Expanded(flex: 3, child: Text('Farmer name'.tr, style: _hs)),
          SizedBox(width: _w['pd'], child: Text('PD number'.tr, style: _hs)),
          Expanded(flex: 2, child: Text('Village'.tr, style: _hs)),
          SizedBox(width: _w['age'], child: Text('Age'.tr, style: _hs)),
          SizedBox(width: _w['mobile'], child: Text('Mobile'.tr, style: _hs)),
          SizedBox(width: _w['status'], child: Text('Status'.tr, style: _hs)),
        ]),
      );
  static const _hs = TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700);

  Widget _row(int i, Map<String, dynamic> f, bool wide) {
    final st = str(f['status']);
    final open = () async {
      await Get.to(() => FarmerDetailPage(str(f['id'])));
      c.fetch(reset: true);
    };
    if (!wide) {
      return InkWell(
        onTap: open,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: i.isEven ? Colors.white : const Color(0xFFF7F9FD), border: const Border(bottom: BorderSide(color: Brand.line))),
          child: Row(children: [
            if (canCards) _tick(str(f['id'])),
            SizedBox(width: 38, child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.muted))),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(locName(f), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                Text('${str(f['pdNumber'])}  ·  ${locName(f['village'])}', style: const TextStyle(fontSize: 13, color: Brand.blue, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
                Text('${'Age'.tr}: ${str(f['age'])}   ${str(f['mobile'])}', style: const TextStyle(fontSize: 12, color: Brand.muted)),
              ]),
            ),
            Pill(statusText(st), statusColor(st)),
          ]),
        ),
      );
    }
    return InkWell(
      onTap: open,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(color: i.isEven ? Colors.white : const Color(0xFFF7F9FD), border: const Border(bottom: BorderSide(color: Brand.line))),
        child: Row(children: [
          if (canCards) _tick(str(f['id'])),
          _cell('${i + 1}', _w['no']!, bold: true, color: Brand.muted),
          Expanded(flex: 3, child: Text(locName(f), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
          _cell(str(f['pdNumber']), _w['pd']!, bold: true, color: Brand.blue),
          Expanded(flex: 2, child: Text(locName(f['village']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14))),
          _cell(str(f['age']), _w['age']!),
          _cell(str(f['mobile']), _w['mobile']!),
          SizedBox(width: _w['status'], child: Align(alignment: Alignment.centerLeft, child: Pill(statusText(st), statusColor(st)))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      bottomNavigationBar: canCards ? _cardBar() : null,
      body: PageBody(
        maxWidth: 1100,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(children: [
              TextField(
                controller: c.search,
                onChanged: c.onSearch,
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(hintText: 'Search name, PD number or mobile'.tr, prefixIcon: const Icon(Icons.search)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 46,
                child: Obx(() => ListView(scrollDirection: Axis.horizontal, children: [
                      for (final s in const ['', 'active', 'inactive', 'dropout'])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(label: Text(s.isEmpty ? 'All'.tr : statusText(s).tr), selected: c.status.value == s, onSelected: (_) => c.setStatus(s)),
                        ),
                    ])),
              ),
              Align(alignment: Alignment.centerLeft, child: Obx(() => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${c.total.value} ${'farmers'.tr}', style: const TextStyle(color: Brand.muted, fontWeight: FontWeight.w700))))),
            ]),
          ),
          Expanded(
            child: Obx(() {
              if (c.error.value != null && c.items.isEmpty) return ErrorBox(c.error.value!, () => c.fetch(reset: true));
              if (c.items.isEmpty) return c.loading.value ? const Loading() : const EmptyBox('No farmers found', icon: Icons.groups_outlined);
              return LayoutBuilder(builder: (context, box) {
                final wide = box.maxWidth >= 760;
                return RefreshIndicator(
                  onRefresh: () => c.fetch(reset: true),
                  child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: BoxDecoration(border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(14)),
                        child: Column(children: [
                          if (wide) _header(),
                          for (var i = 0; i < c.items.length; i++) _row(i, c.items[i], wide),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (c.loading.value) const Loading(),
                    if (!c.loading.value && c.hasMore) OutlinedButton(onPressed: () => c.fetch(), child: Text('Show more'.tr)),
                  ]),
                );
              });
            }),
          ),
        ]),
      ),
    );
  }
}
