// requests_page.dart — dropout and transfer requests.
// BCC head / bosses: Approve or Reject.   Buyers: see their own waiting requests (and cancel them).
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'employee_page.dart' show PlainBox;
import 'farmer_detail.dart';

class RequestsController extends DataController<List<Map<String, dynamic>>> {
  final done = false.obs; // false = waiting, true = already decided

  @override
  Duration? get refreshEvery => const Duration(seconds: 60);

  @override
  Future<List<Map<String, dynamic>>> load() => Api.getList(Endpoints.requests, query: {'status': done.value ? 'done' : 'pending'});

  void setDone(bool v) {
    done.value = v;
    data.value = null;
    reload();
  }

  Future<void> decide(String id, bool approve) async {
    final ok = await confirm(approve ? 'Approve' : 'Reject', approve ? 'Approve this request?' : 'Reject this request?', yes: approve ? 'Approve' : 'Reject', danger: !approve);
    if (!ok) return;
    if (await run(() async => Api.post('${Endpoints.requests}/$id/decide', {'approve': approve}), done: approve ? 'Approved' : 'Rejected')) reload(silent: true);
  }

  Future<void> cancel(String id) async {
    if (!await confirm('Cancel request', 'Cancel this request?')) return;
    if (await run(() async => Api.delete('${Endpoints.requests}/$id'), done: 'Cancelled')) reload(silent: true);
  }
}

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GetX<RequestsController>(
      init: RequestsController(),
      builder: (c) => RefreshIndicator(
        onRefresh: () => c.reload(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 40), children: [
          PageBody(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // ---- title + one line saying what this page is ----
              Text((Api.isBoss ? 'Approvals' : 'Requests').tr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
              const SizedBox(height: 2),
              Text(
                (Api.isBoss ? 'Dropout and transfer requests from the village buyers.' : 'Your dropout and transfer requests to the BCC head.').tr,
                style: const TextStyle(fontSize: 14, color: Brand.muted),
              ),
              const SizedBox(height: 14),
              PlainBox(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // tabs with a line under the chosen one
                  Row(children: [
                    _tab(c.done.value ? 'Waiting'.tr : '${'Waiting'.tr}  ${c.data.value?.length ?? ''}', !c.done.value, () => c.setDone(false)),
                    _tab('Done'.tr, c.done.value, () => c.setDone(true)),
                  ]),
                  const Divider(height: 1, color: Brand.line),
                  c.view((list, reload) {
                    if (list.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
                        child: Column(children: [
                          Text((c.done.value ? 'Nothing here yet' : 'No requests are waiting').tr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Brand.ink)),
                          const SizedBox(height: 4),
                          Text(
                            (c.done.value ? 'Approved and rejected requests will be listed here.' : 'When a buyer asks to stop a farmer or move him to another buyer, it shows here.').tr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14, color: Brand.muted),
                          ),
                        ]),
                      );
                    }
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      for (var i = 0; i < list.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: Brand.line),
                        _ReqRow(list[i], c),
                      ],
                    ]);
                  }),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tab(String label, bool on, VoidCallback onTap) => InkWell(
        onTap: on ? null : onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 13, 16, 11),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? Brand.blue : Colors.transparent, width: 2.5))),
          child: Text(label, style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? Brand.blue : Brand.ink)),
        ),
      );
}

/// One request as a row: what it is, which farmer, the details, and the buttons (or the result).
class _ReqRow extends StatelessWidget {
  final Map<String, dynamic> r;
  final RequestsController c;
  const _ReqRow(this.r, this.c);

  @override
  Widget build(BuildContext context) {
    final isDrop = str(r['type']) == 'dropout';
    final f = asMap(r['farmer']);
    final status = str(r['status']);
    final from = asMap(r['from']), to = asMap(r['to']);
    final color = isDrop ? Brand.red : Brand.blue;
    final mineReq = str(from['id']) == Api.userId;
    final result = {'approved': ['Approved', Brand.green], 'rejected': ['Rejected', Brand.red], 'cancelled': ['Cancelled', Brand.grey]}[status];
    final detail = isDrop
        ? '${'Reason'.tr}: ${(dropoutReasons[str(r['reason'])] ?? str(r['reason'])).tr}${str(r['note']).isNotEmpty ? ' — ${str(r['note'])}' : ''}'
        : '${locName(from)}  →  ${locName(to)}';

    final buttons = <Widget>[
      if (status == 'pending' && Api.isBoss) ...[
        OutlinedButton(
          onPressed: () => c.decide(str(r['id']), false),
          style: OutlinedButton.styleFrom(foregroundColor: Brand.red, side: BorderSide(color: Brand.red.withAlpha(110)), minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 14)),
          child: Text('Reject'.tr),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => c.decide(str(r['id']), true),
          style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 16)),
          child: Text('Approve'.tr),
        ),
      ],
      if (status == 'pending' && Api.isBuyer && mineReq)
        TextButton(onPressed: () => c.cancel(str(r['id'])), style: TextButton.styleFrom(foregroundColor: Brand.red), child: Text('Cancel request'.tr)),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: color.withAlpha(22), borderRadius: BorderRadius.circular(8)),
          child: Icon(isDrop ? Icons.person_off_outlined : Icons.swap_horiz, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text((isDrop ? 'Dropout request' : 'Transfer request').tr.toUpperCase(), style: TextStyle(fontSize: 12, letterSpacing: 0.5, fontWeight: FontWeight.w700, color: color)),
              ),
              Text(fmtDay(r['createdAt']), style: const TextStyle(fontSize: 13, color: Brand.muted)),
            ]),
            const SizedBox(height: 2),
            // the farmer: tap to open him
            InkWell(
              onTap: () => Get.to(() => FarmerDetailPage(str(f['id']))),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: locName(f), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink)),
                TextSpan(text: '   ${str(f['pdNumber'])}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Brand.blue)),
              ])),
            ),
            const SizedBox(height: 2),
            Text(detail, style: const TextStyle(fontSize: 15, color: Brand.ink)),
            const SizedBox(height: 2),
            Text('${locName(r['village'])}  ·  ${'Asked by'.tr} ${str(r['by'])}', style: const TextStyle(fontSize: 13, color: Brand.muted)),
            if (result != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: result[1] as Color, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('${(result[0] as String).tr}${r['decidedAt'] != null ? '  ·  ${fmtDay(r['decidedAt'])}' : ''}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: result[1] as Color)),
              ]),
              if (str(r['decisionNote']).isNotEmpty) Text(str(r['decisionNote']), style: const TextStyle(fontSize: 13, color: Brand.muted)),
            ],
            if (buttons.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: buttons),
            ],
          ]),
        ),
      ]),
    );
  }
}
