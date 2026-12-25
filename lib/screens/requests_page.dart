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
      builder: (c) => PageBody(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text('Waiting'.tr), icon: const Icon(Icons.hourglass_top)),
                ButtonSegment(value: true, label: Text('Done'.tr), icon: const Icon(Icons.done_all)),
              ],
              selected: {c.done.value},
              onSelectionChanged: (s) => c.setDone(s.first),
            ),
          ),
          Expanded(
            child: c.view((list, reload) {
              if (list.isEmpty) return ListView(children: [EmptyBox(c.done.value ? 'Nothing here yet' : 'No requests are waiting', icon: Icons.fact_check_outlined)]);
              return RefreshIndicator(
                onRefresh: reload,
                child: ListView.builder(padding: const EdgeInsets.all(16), itemCount: list.length, itemBuilder: (context, i) => _ReqCard(list[i], c)),
              );
            }),
          ),
        ]),
      ),
    );
  }
}

class _ReqCard extends StatelessWidget {
  final Map<String, dynamic> r;
  final RequestsController c;
  const _ReqCard(this.r, this.c);

  @override
  Widget build(BuildContext context) {
    final isDrop = str(r['type']) == 'dropout';
    final f = asMap(r['farmer']);
    final status = str(r['status']);
    final from = asMap(r['from']), to = asMap(r['to']);
    final color = isDrop ? Brand.red : Brand.blue;
    final mineReq = str(from['id']) == Api.userId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withAlpha(24), borderRadius: BorderRadius.circular(10)),
              child: Icon(isDrop ? Icons.person_off : Icons.swap_horiz, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text((isDrop ? 'Dropout request' : 'Transfer request').tr, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color))),
            if (status != 'pending') Pill(status == 'approved' ? 'Approved' : (status == 'rejected' ? 'Rejected' : 'Cancelled'), status == 'approved' ? Brand.green : Brand.grey),
          ]),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => Get.to(() => FarmerDetailPage(str(f['id']))),
            child: Text('${locName(f)}  ·  ${str(f['pdNumber'])}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Text(locName(r['village']), style: const TextStyle(color: Brand.muted, fontSize: 14)),
          const SizedBox(height: 6),
          if (isDrop) Text('${'Reason'.tr}: ${(dropoutReasons[str(r['reason'])] ?? str(r['reason'])).tr}${str(r['note']).isNotEmpty ? ' - ${str(r['note'])}' : ''}', style: const TextStyle(fontSize: 16)),
          if (!isDrop) Text('${locName(from)}  →  ${locName(to)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          Text('${'Asked by'.tr}: ${str(r['by'])} · ${fmtDay(r['createdAt'])}', style: const TextStyle(color: Brand.muted, fontSize: 13)),
          if (status == 'pending' && Api.isBoss) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: BigButton('Approve', Icons.check, () => c.decide(str(r['id']), true), color: Brand.green)),
              const SizedBox(width: 10),
              Expanded(child: BigButton('Reject', Icons.close, () => c.decide(str(r['id']), false), color: Brand.red, outlined: true)),
            ]),
          ],
          if (status == 'pending' && Api.isBuyer && mineReq) ...[
            const SizedBox(height: 10),
            BigButton('Cancel request', Icons.close, () => c.cancel(str(r['id'])), color: Brand.red, outlined: true),
          ],
        ]),
      ),
    );
  }
}
