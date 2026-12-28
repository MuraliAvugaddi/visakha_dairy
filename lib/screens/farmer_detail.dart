// farmer_detail.dart — one farmer: card, family, status buttons, dropout / transfer, download card PDF.
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/file_download.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'employee_page.dart' show PlainBox;
import 'farmer_form.dart';
import 'photo_crop.dart' show cardPhotoRatio;

const dropoutReasons = {
  'low_price': 'Low milk price',
  'other_dairy': 'Selling to another dairy',
  'no_cattle': 'No cattle now',
  'health': 'Health problem',
  'moved': 'Moved to another place',
  'deceased': 'Passed away',
  'other': 'Other reason',
};

class FarmerController extends DataController<Map<String, dynamic>> {
  final String id;
  FarmerController(this.id);
  @override
  Future<Map<String, dynamic>> load() => Api.getMap('${Endpoints.farmers}/$id');
}

class FarmerDetailPage extends StatelessWidget {
  final String id;
  const FarmerDetailPage(this.id, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Farmer'.tr)),
      body: GetX<FarmerController>(
        init: FarmerController(id),
        tag: id,
        builder: (c) => c.view((f, reload) => RefreshIndicator(onRefresh: reload, child: _Body(f, c))),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final Map<String, dynamic> f;
  final FarmerController c;
  const _Body(this.f, this.c);

  bool get mine => f['mine'] == true;
  String get status => str(f['status']);
  bool get waiting => str(f['pending']) != 'none';

  Future<void> _card() async {
    await run(() async {
      final url = await Api.downloadLink('${Endpoints.farmers}/${str(f['id'])}/card.pdf');
      await downloadFile(url, 'Sukhibhava-${str(f['pdNumber'])}.pdf');
    });
  }

  Future<void> _setStatus(String to) async {
    if (!await confirm(to == 'active' ? 'Give milk: Active' : 'Not giving milk: Inactive', to == 'active' ? 'Mark this farmer ACTIVE (he is giving milk)?' : 'Mark this farmer INACTIVE (he is not giving milk now)?')) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/status', {'status': to}), done: 'Saved')) c.reload(silent: true);
  }

  Future<void> _dropout() async {
    String reason = '';
    final note = TextEditingController();
    final go = await Get.dialog<bool>(StatefulBuilder(
      builder: (context, setS) => AppDialog(
        title: 'Why is he stopping?',
        subtitle: '${locName(f)}  ·  ${str(f['pdNumber'])}',
        icon: Icons.person_off_outlined,
        color: Brand.red,
        okLabel: 'Send to BCC head',
        okEnabled: reason.isNotEmpty && (reason != 'other' || note.text.trim().isNotEmpty),
        onOk: () => Navigator.of(context).pop(true),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // the reasons as a short list: tap one
          Container(
            decoration: BoxDecoration(border: Border.all(color: Brand.line), borderRadius: BorderRadius.circular(10)),
            child: Column(children: [
              for (final e in dropoutReasons.entries) ...[
                if (e.key != dropoutReasons.keys.first) const Divider(height: 1, color: Brand.line),
                InkWell(
                  onTap: () => setS(() => reason = e.key),
                  child: Container(
                    color: reason == e.key ? Brand.red.withAlpha(16) : null,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Row(children: [
                      Icon(reason == e.key ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: reason == e.key ? Brand.red : Brand.grey),
                      const SizedBox(width: 10),
                      Expanded(child: Text(e.value.tr, style: TextStyle(fontSize: 16, fontWeight: reason == e.key ? FontWeight.w700 : FontWeight.w500, color: Brand.ink))),
                    ]),
                  ),
                ),
              ],
            ]),
          ),
          if (reason == 'other') ...[
            const SizedBox(height: 12),
            TextField(controller: note, autofocus: true, onChanged: (_) => setS(() {}), decoration: InputDecoration(labelText: 'Write the reason'.tr)),
          ],
          const SizedBox(height: 10),
          Text('The BCC head will approve or reject this.'.tr, style: const TextStyle(fontSize: 13, color: Brand.muted)),
        ]),
      ),
    ));
    if (go != true) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/dropout', {'reason': reason, 'note': note.text.trim()}), done: 'Request sent to the BCC head')) c.reload(silent: true);
  }

  Future<void> _transfer() async {
    final village = asMap(f['village']);
    List<Map<String, dynamic>> buyers = [];
    try {
      buyers = (await Api.getList('${Endpoints.villages}/${str(village['id'])}/buyers')).where((b) => str(b['id']) != Api.userId).toList();
    } catch (e) {
      toast(errText(e), error: true);
      return;
    }
    if (buyers.isEmpty) {
      toast('There is no other PC in this village'.tr, error: true);
      return;
    }
    final pick = await pickOne('Move to which PC?', buyers, subtitle: '${locName(f)}  ·  ${str(f['pdNumber'])}', line2: (b) => str(b['mobile']));
    if (pick == null) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/transfer', {'toBuyerId': pick['id']}), done: 'Request sent to the BCC head')) c.reload(silent: true);
  }

  Future<void> _bringBack() async {
    if (!await confirm('Bring back', 'Make this farmer active again?')) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/status', {'status': 'active'}), done: 'Saved')) c.reload(silent: true);
  }

  // ---------- pieces (same plain look as the Units / Employee screens) ----------

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 0, 8),
        child: Text(t.tr, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
      );

  /// "Label      value" line. Empty values show a grey dash.
  Widget _line(String label, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: Brand.line))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 140, child: Text(label.tr, style: const TextStyle(color: Brand.muted, fontSize: 14))),
          Expanded(child: Text(v.isEmpty || v == 'null' ? '—' : v, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: v.isEmpty || v == 'null' ? Brand.grey : Brand.ink))),
        ]),
      );

  Widget _link(String label, IconData icon, VoidCallback onTap, {Color color = Brand.blue}) => TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        style: TextButton.styleFrom(foregroundColor: color, padding: const EdgeInsets.symmetric(horizontal: 10)),
      );

  /// A thin coloured note (request waiting, dropout reason, slate hint).
  Widget _note(String text, Color c, IconData icon) => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: c.withAlpha(20), borderRadius: BorderRadius.circular(8), border: Border(left: BorderSide(color: c, width: 3))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 19, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: c))),
        ]),
      );

  /// Header: name, PD number, status, where he belongs, and what you can do.
  Widget _header() {
    final pd = str(f['pdNumber']);
    final where = [locName(f['village']), locName(f['bcc']), locName(f['unit'])].where((e) => e.isNotEmpty).join('  ·  ');
    final drop = asMap(f['dropout']);
    return PlainBox(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Farmer'.tr.toUpperCase(), style: const TextStyle(fontSize: 12, letterSpacing: 0.8, fontWeight: FontWeight.w700, color: Brand.blue)),
        Text(locName(f), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
        const SizedBox(height: 4),
        Wrap(spacing: 14, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text(pd, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.blue, letterSpacing: 0.5, fontFeatures: [FontFeature.tabularFigures()])),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor(status), shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(statusText(status).tr, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: statusColor(status))),
          ]),
        ]),
        if (where.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(where, style: const TextStyle(fontSize: 14, color: Brand.muted)),
        ],
        if (waiting) _note((str(f['pending']) == 'dropout' ? 'Dropout request waiting' : 'Transfer request waiting').tr, Brand.amber, Icons.hourglass_top),
        if (status == 'dropout' && drop.isNotEmpty) _note('${'Reason'.tr}: ${(dropoutReasons[str(drop['reason'])] ?? str(drop['reason'])).tr}', Brand.red, Icons.info_outline),
        if (mine && pd.length >= 3)
          _note('${'Write on a slate and hold it in the photo'.tr}:  ${locName(f['village'])}  ${pd.substring(pd.length - 3)}', Brand.blue, Icons.edit_note),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Brand.line),
        const SizedBox(height: 4),
        Wrap(spacing: 2, children: [
          if (Api.isBoss) _link('Download card (PDF)', Icons.picture_as_pdf_outlined, _card),
          if (mine && status != 'dropout')
            _link('Edit details', Icons.edit_outlined, () async {
              await Get.to(() => FarmerFormPage(farmer: f));
              c.reload(silent: true);
            }),
          if (mine && status != 'dropout' && !waiting) _link('Move to another PC', Icons.swap_horiz, _transfer),
          if (mine && status != 'dropout' && !waiting) _link('Stop (Dropout)', Icons.person_off_outlined, _dropout, color: Brand.red),
          if (Api.role == 'bcc_head' && status == 'dropout') _link('Bring back', Icons.undo, _bringBack, color: Brand.green),
        ]),
      ]),
    );
  }

  /// For the buyer: is he giving milk? Two clear choices side by side.
  Widget _milk() {
    Widget choice(String to, String label, Color col) {
      final on = status == to;
      return Expanded(
        child: InkWell(
          onTap: on ? null : () => _setStatus(to),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            color: on ? col.withAlpha(26) : Colors.white,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 20, color: on ? col : Brand.grey),
              const SizedBox(width: 8),
              Flexible(child: Text(label.tr, style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? col : Brand.ink))),
            ]),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _section('Is he giving milk?'),
      PlainBox(
        child: Row(children: [
          choice('active', 'Active (giving milk)', Brand.green),
          const SizedBox(height: 48, child: VerticalDivider(width: 1, color: Brand.line)),
          choice('inactive', 'Inactive (not giving)', Brand.amber),
        ]),
      ),
    ]);
  }

  Widget _details() {
    final rows = <List<String>>[
      ['Mobile', str(f['mobile'])],
      ['Age', str(f['age'])],
      ['Date of birth', f['dob'] == null ? '' : fmtDay(f['dob'])],
      ['Aadhaar', str(f['aadhaar'])],
      ['Address', str(f['address'])],
      ['PC', locName(f['buyer'])],
      ['Unit / BCC / Village', codeChain(f)],
      ['Joined', fmtDay(f['joinedAt'])],
      if (intOf(f['transfers']) > 0) ['Transfers', str(f['transfers'])],
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _section('Details'),
      PlainBox(child: Column(children: [for (var i = 0; i < rows.length; i++) _line(rows[i][0], rows[i][1], last: i == rows.length - 1)])),
    ]);
  }

  /// Family as a small table: who · name · age · Aadhaar.
  Widget _family() {
    final sp = asMap(f['spouse']);
    final kids = asList(f['children']);
    final rows = <List<String>>[
      ['Farmer', locName(f), str(f['age']), str(f['aadhaar']), ''],
      if (str(sp['name']).isNotEmpty) ['Wife / Husband', locName(sp), str(sp['age']), str(sp['aadhaar']), ''],
      // the 5th item is a small extra line under a child: date of birth
      for (var i = 0; i < kids.length; i++)
        [
          '${'Child'.tr} ${i + 1}',
          locName(kids[i]),
          str(kids[i]['age']),
          str(kids[i]['aadhaar']),
          kids[i]['dob'] == null ? '' : '${'Date of birth'.tr}: ${fmtDay(kids[i]['dob'])}',
        ],
    ];
    const head = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: 0.4);
    String v(String s) => s.isEmpty || s == 'null' ? '—' : s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _section('Family'),
      PlainBox(
        child: Column(children: [
          Container(
            color: Brand.bg,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              Expanded(flex: 3, child: Text('Relation'.tr.toUpperCase(), style: head)),
              Expanded(flex: 4, child: Text('Name'.tr.toUpperCase(), style: head)),
              Expanded(flex: 2, child: Text('Age'.tr.toUpperCase(), style: head)),
              Expanded(flex: 4, child: Text('Aadhaar'.tr.toUpperCase(), style: head)),
            ]),
          ),
          for (final r in rows)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: Brand.line))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(flex: 3, child: Text(r[0].tr, style: const TextStyle(fontSize: 14, color: Brand.muted))),
                  Expanded(flex: 4, child: Text(v(r[1]), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                  Expanded(flex: 2, child: Text(v(r[2]), style: const TextStyle(fontSize: 15))),
                  Expanded(flex: 4, child: Text(v(r[3]), style: const TextStyle(fontSize: 14, color: Brand.ink))),
                ]),
                if (r[4].isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(r[4], style: const TextStyle(fontSize: 12.5, color: Brand.muted))),
              ]),
            ),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final showMilk = mine && status != 'dropout' && !waiting;
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 980;
      final info = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _header(),
        if (showMilk) _milk(),
        _details(),
        _family(),
      ]);
      // the ID card, drawn like the printed one
      final card = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (wide) _section('ID card'),
        _CardPreview(f),
      ]);
      return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 40), children: [
        PageBody(
          maxWidth: wide ? 1100 : 640,
          child: wide
              // computer: details on the left, the card on the right
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: info),
                  const SizedBox(width: 20),
                  SizedBox(width: 380, child: card),
                ])
              // phone: details first, the card at the bottom
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  info,
                  _section('ID card'),
                  card,
                ]),
        ),
      ]);
    });
  }
}

/// The farmer card on the screen: green frame, logo, big photo, name, PD number, village, barcode (the PDF has the real one).
class _CardPreview extends StatelessWidget {
  final Map<String, dynamic> f;
  const _CardPreview(this.f);
  @override
  Widget build(BuildContext context) {
    final pd = str(f['pdNumber']);
    final bars = <Widget>[];
    for (var i = 0; i < 46; i++) {
      final d = pd.isEmpty ? 3 : (pd.codeUnitAt(i % pd.length) + i) % 4;
      bars.add(Expanded(flex: 1 + d % 3, child: Container(margin: const EdgeInsets.symmetric(horizontal: 0.6), color: d == 0 ? Colors.white : Brand.ink)));
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Brand.green, width: 3), boxShadow: const [BoxShadow(color: Color(0x1A16213A), blurRadius: 14, offset: Offset(0, 5))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          ClipOval(child: Image.asset('assets/logo.png', width: 38, height: 38)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text('Milk Producers & Employees Educational Health & Medical Welfare Trust Service ID Card', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Brand.blue, height: 1.25)),
          ),
        ]),
        const Divider(color: Color(0xFF9CC3E6), thickness: 2.5, height: 12),
        const SizedBox(height: 8),
        // same shape as the photo box on the printed card
        LayoutBuilder(builder: (context, box) => NetPhoto(str(f['photoId']), width: box.maxWidth, height: box.maxWidth / cardPhotoRatio, radius: 10)),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text(pd, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.blue)),
          const SizedBox(width: 14),
          Text('${'Village'.tr}: ', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.green)),
          Expanded(child: Text(str(asMap(f['village'])['name']), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.blue))),
        ]),
        const SizedBox(height: 8),
        SizedBox(height: 34, child: Row(children: bars)),
      ]),
    );
  }
}
