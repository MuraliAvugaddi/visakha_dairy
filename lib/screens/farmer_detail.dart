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
import 'farmer_form.dart';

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
      builder: (context, setS) => AlertDialog(
        title: Text('Why is he stopping?'.tr),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final e in dropoutReasons.entries)
                ListTile(
                  dense: true,
                  title: Text(e.value.tr, style: TextStyle(fontSize: 16, fontWeight: reason == e.key ? FontWeight.w800 : FontWeight.w500)),
                  trailing: reason == e.key ? const Icon(Icons.check_circle, color: Brand.red) : const Icon(Icons.radio_button_unchecked, color: Brand.grey),
                  onTap: () => setS(() => reason = e.key),
                ),
              if (reason == 'other') TextField(controller: note, decoration: InputDecoration(labelText: 'Write the reason'.tr)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel'.tr)),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Brand.red), onPressed: reason.isEmpty ? null : () => Get.back(result: true), child: Text('Send to BCC head'.tr)),
        ],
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
      toast('There is no other buyer in this village'.tr, error: true);
      return;
    }
    final pick = await Get.dialog<Map<String, dynamic>>(AlertDialog(
      title: Text('Move to which buyer?'.tr),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final b in buyers)
            ListTile(leading: const Icon(Icons.person), title: Text(locName(b), style: const TextStyle(fontSize: 17)), subtitle: Text(str(b['mobile'])), onTap: () => Get.back(result: b)),
        ]),
      ),
      actions: [TextButton(onPressed: () => Get.back(), child: Text('Cancel'.tr))],
    ));
    if (pick == null) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/transfer', {'toBuyerId': pick['id']}), done: 'Request sent to the BCC head')) c.reload(silent: true);
  }

  Future<void> _bringBack() async {
    if (!await confirm('Bring back', 'Make this farmer active again?')) return;
    if (await run(() async => Api.post('${Endpoints.farmers}/${str(f['id'])}/status', {'status': 'active'}), done: 'Saved')) c.reload(silent: true);
  }

  Widget _row(IconData i, String label, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 20, color: Brand.muted),
          const SizedBox(width: 10),
          SizedBox(width: 110, child: Text(label.tr, style: const TextStyle(color: Brand.muted, fontSize: 15))),
          Expanded(child: Text(v.isEmpty ? '-' : v, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final sp = asMap(f['spouse']);
    final kids = asList(f['children']);
    final drop = asMap(f['dropout']);
    return ListView(padding: const EdgeInsets.all(16), children: [
      PageBody(
        maxWidth: 640,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // the card, drawn like the printed one
          _CardPreview(f),
          if (mine)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Panel(
                color: Brand.blueSoft,
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.edit_note, color: Brand.blue),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${'Write on a slate and hold it in the photo'.tr}:  ${locName(f['village'])}  ${str(f['pdNumber']).length >= 3 ? str(f['pdNumber']).substring(str(f['pdNumber']).length - 3) : ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.blue))),
                ]),
              ),
            ),
          const SizedBox(height: 10),
          Row(children: [
            Pill(statusText(status), statusColor(status)),
            const SizedBox(width: 8),
            if (waiting) Pill(str(f['pending']) == 'dropout' ? 'Dropout request waiting' : 'Transfer request waiting', Brand.amber),
          ]),
          if (status == 'dropout' && drop.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${'Reason'.tr}: ${(dropoutReasons[str(drop['reason'])] ?? str(drop['reason'])).tr}', style: const TextStyle(color: Brand.red, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          BigButton('Download card (PDF)', Icons.picture_as_pdf, _card, color: Brand.blue),
          if (mine && status != 'dropout') ...[
            SectionTitle('What do you want to do?'),
            if (!waiting)
              Row(children: [
                Expanded(child: BigButton('Active', Icons.check_circle, status == 'active' ? null : () => _setStatus('active'), color: Brand.green, outlined: status == 'active')),
                const SizedBox(width: 10),
                Expanded(child: BigButton('Inactive', Icons.pause_circle, status == 'inactive' ? null : () => _setStatus('inactive'), color: Brand.amber, outlined: status == 'inactive')),
              ]),
            const SizedBox(height: 10),
            BigButton('Edit details', Icons.edit, () async {
              await Get.to(() => FarmerFormPage(farmer: f));
              c.reload(silent: true);
            }, outlined: true),
            if (!waiting) ...[
              const SizedBox(height: 10),
              BigButton('Move to another buyer', Icons.swap_horiz, _transfer, outlined: true),
              const SizedBox(height: 10),
              BigButton('Stop (Dropout)', Icons.person_off, _dropout, color: Brand.red, outlined: true),
            ] else
              Padding(padding: const EdgeInsets.only(top: 10), child: Text('A request is waiting for the BCC head. You can change things after he decides.'.tr, style: const TextStyle(color: Brand.muted, fontSize: 15))),
          ],
          if (Api.role == 'bcc_head' && status == 'dropout') ...[
            const SizedBox(height: 10),
            BigButton('Bring back', Icons.undo, _bringBack, color: Brand.green),
          ],
          SectionTitle('Details'),
          Panel(
            child: Column(children: [
              _row(Icons.phone, 'Mobile', str(f['mobile'])),
              _row(Icons.cake_outlined, 'Age', str(f['age'])),
              _row(Icons.calendar_month, 'Date of birth', f['dob'] == null ? '' : fmtDay(f['dob'])),
              _row(Icons.badge_outlined, 'Aadhaar', str(f['aadhaar'])),
              _row(Icons.home_outlined, 'Address', str(f['address'])),
              _row(Icons.person, 'Buyer', locName(f['buyer'])),
              _row(Icons.account_tree_outlined, 'Unit / BCC / Village', codeChain(f)),
              _row(Icons.event, 'Joined', fmtDay(f['joinedAt'])),
              if (intOf(f['transfers']) > 0) _row(Icons.swap_horiz, 'Transfers', str(f['transfers'])),
            ]),
          ),
          SectionTitle('Family'),
          Panel(
            child: Column(children: [
              _row(Icons.person, 'Farmer', '${locName(f)}  (${str(f['age'])})'),
              if (str(sp['name']).isNotEmpty) _row(Icons.favorite_outline, 'Wife / Husband', '${locName(sp)}  (${str(sp['age'])})'),
              if (str(sp['name']).isNotEmpty && str(sp['aadhaar']).isNotEmpty) _row(Icons.badge_outlined, 'Aadhaar', str(sp['aadhaar'])),
              for (var i = 0; i < kids.length; i++) _row(Icons.child_care, '${'Child'.tr} ${i + 1}', '${locName(kids[i])}  (${str(kids[i]['age'])})'),
            ]),
          ),
          const SizedBox(height: 40),
        ]),
      ),
    ]);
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
        LayoutBuilder(builder: (context, box) => NetPhoto(str(f['photoId']), width: box.maxWidth, height: box.maxWidth * 0.62, radius: 10)),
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
