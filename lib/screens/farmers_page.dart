// farmers_page.dart — the list of farmers with search and status filter. Tap a farmer to open him.
// FarmersPage = the whole tab.  FarmersBlock = the same list placed inside another page (a village, a buyer).
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'farmer_detail.dart';
import 'farmer_form.dart';
import 'photo_crop.dart' show cardPhotoRatio;

class FarmersController extends GetxController with ReloadWhenAppOpens {
  @override
  void onAppOpened() => fetch(reset: true);

  /// fixed filters, for example {'villageId': '...'} or {'buyerId': '...'}
  final Map<String, String> base;
  final int limit;
  FarmersController(this.base, {String status = '', this.limit = 30}) {
    this.status.value = status;
  }

  final items = <Map<String, dynamic>>[].obs;
  final total = 0.obs;
  final status = ''.obs;
  final loading = false.obs;
  final error = RxnString();
  final search = TextEditingController();
  int _page = 1;
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    fetch(reset: true);
  }

  bool get hasMore => items.length < total.value;

  Future<void> fetch({bool reset = false}) async {
    if (loading.value) return;
    if (reset) _page = 1;
    loading.value = true;
    error.value = null;
    try {
      final r = await Api.getMap(Endpoints.farmers, query: {...base, 'page': '$_page', 'limit': '$limit', 'q': search.text.trim(), if (status.value.isNotEmpty) 'status': status.value});
      final list = asList(r['items']);
      if (reset) {
        items.value = list;
      } else {
        items.addAll(list);
      }
      total.value = intOf(r['total']);
      _page++;
    } catch (e) {
      error.value = e is ApiException ? e.message : 'Could not load. Please try again.';
    } finally {
      loading.value = false;
    }
  }

  void onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => fetch(reset: true));
  }

  void setStatus(String s) {
    status.value = s;
    fetch(reset: true);
  }

  @override
  void onClose() {
    _debounce?.cancel();
    search.dispose();
    super.onClose();
  }
}

Widget _searchAndChips(FarmersController c) => Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 6),
        child: TextField(
          controller: c.search,
          onChanged: c.onSearch,
          style: const TextStyle(fontSize: 17),
          decoration: InputDecoration(hintText: 'Search name, PD number or mobile'.tr, prefixIcon: const Icon(Icons.search)),
        ),
      ),
      SizedBox(
        height: 48,
        child: Obx(() => ListView(scrollDirection: Axis.horizontal, children: [
              for (final s in const ['', 'active', 'inactive', 'dropout'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.isEmpty ? 'All'.tr : statusText(s).tr, style: const TextStyle(fontSize: 15)),
                    selected: c.status.value == s,
                    onSelected: (_) => c.setStatus(s),
                  ),
                ),
            ])),
      ),
    ]);

/// The farmers as small ID cards: 3 in a row on a computer, 2 on a tablet, 1 on a phone. Then "Show more" / "2 farmers".
Widget _cardGrid(FarmersController c) {
  final items = c.items.toList(); // read here (inside Obx) so the grid redraws when the list changes
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LayoutBuilder(builder: (context, box) {
        const gap = 12.0;
        final cols = box.maxWidth >= 840 ? 3 : (box.maxWidth >= 520 ? 2 : 1);
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final f in items) SizedBox(width: w, child: FarmerIdCard(f, onBack: () => c.fetch(reset: true))),
        ]);
      }),
      const SizedBox(height: 4),
      if (c.loading.value) const Loading(),
      if (!c.loading.value && c.hasMore) Padding(padding: const EdgeInsets.all(8), child: OutlinedButton(onPressed: () => c.fetch(), child: Text('Show more'.tr))),
      if (!c.hasMore) Padding(padding: const EdgeInsets.all(12), child: Center(child: Text('${c.total.value} ${'farmers'.tr}', style: const TextStyle(color: Brand.muted)))),
    ]);
}

class FarmersPage extends StatefulWidget {
  final Map<String, String> base;
  const FarmersPage({super.key, this.base = const {}});
  @override
  State<FarmersPage> createState() => _FarmersPageState();
}

class _FarmersPageState extends State<FarmersPage> {
  late final String tag;
  late final FarmersController c;

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(FarmersController(widget.base), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<FarmersController>(tag: tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => c.fetch(reset: true),
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 40), children: [
        PageBody(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // ---- title + count, and (for a buyer) the add button at the top ----
            Row(children: [
              Expanded(
                child: Obx(() => Text.rich(TextSpan(children: [
                      TextSpan(text: 'Farmers'.tr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
                      TextSpan(text: '   ${c.total.value}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Brand.muted)),
                    ]))),
              ),
              if (Api.isBuyer)
                IconButton(
                  tooltip: 'Download Excel'.tr,
                  onPressed: () => downloadExcel(<String, String>{}, 'Farmers'),
                  icon: const Icon(Icons.file_download_outlined, color: Brand.blue),
                ),
              if (Api.isBuyer)
                FilledButton.icon(
                  onPressed: () async {
                    await Get.to(() => const FarmerFormPage());
                    c.fetch(reset: true);
                  },
                  icon: const Icon(Icons.person_add_alt_1, size: 19),
                  label: Text('Add new farmer'.tr),
                  style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
            ]),
            const SizedBox(height: 12),
            _searchAndChips(c),
            const SizedBox(height: 4),
            Obx(() {
              if (c.error.value != null && c.items.isEmpty) return ErrorBox(c.error.value!, () => c.fetch(reset: true));
              if (c.items.isEmpty) return c.loading.value ? const Loading() : const EmptyBox('No farmers found', icon: Icons.groups_outlined);
              return _cardGrid(c);
            }),
          ]),
        ),
      ]),
    );
  }
}

/// The same list, but sitting inside another page (it grows with its content; "Show more" loads the next 30).
class FarmersBlock extends StatefulWidget {
  final Map<String, String> base;
  const FarmersBlock(this.base, {super.key});
  @override
  State<FarmersBlock> createState() => _FarmersBlockState();
}

class _FarmersBlockState extends State<FarmersBlock> {
  late final String tag;
  late final FarmersController c;

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(FarmersController(widget.base), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<FarmersController>(tag: tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _searchAndChips(c),
      Obx(() {
        if (c.error.value != null && c.items.isEmpty) return ErrorBox(c.error.value!, () => c.fetch(reset: true));
        if (c.items.isEmpty) return c.loading.value ? const Loading() : const EmptyBox('No farmers found', icon: Icons.groups_outlined);
        return _cardGrid(c);
      }),
    ]);
  }
}

class FarmerTile extends StatelessWidget {
  final Map<String, dynamic> f;
  final VoidCallback? onBack;
  const FarmerTile(this.f, {super.key, this.onBack});
  @override
  Widget build(BuildContext context) {
    final st = str(f['status']);
    final waiting = str(f['pending']) != 'none';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Get.to(() => FarmerDetailPage(str(f['id'])));
          onBack?.call();
        },
        child: Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            NetPhoto(str(f['photoId']), width: 58, height: 58),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(locName(f), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                Text(str(f['pdNumber']), style: const TextStyle(fontSize: 15, color: Brand.blue, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                Text('${locName(f['village'])}${Api.isBoss ? ' · ${locName(f['buyer'])}' : ''}', style: const TextStyle(fontSize: 13, color: Brand.muted), overflow: TextOverflow.ellipsis),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Pill(statusText(st), statusColor(st)),
              if (waiting) const Padding(padding: EdgeInsets.only(top: 4), child: Pill('Waiting', Brand.amber)),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// One farmer as a small ID card (like the printed card): green frame, logo, photo, name, PD number, village, status.
class FarmerIdCard extends StatelessWidget {
  final Map<String, dynamic> f;
  final VoidCallback? onBack;
  const FarmerIdCard(this.f, {super.key, this.onBack});
  @override
  Widget build(BuildContext context) {
    final st = str(f['status']);
    final waiting = str(f['pending']) != 'none';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Brand.green, width: 2)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          await Get.to(() => FarmerDetailPage(str(f['id'])));
          onBack?.call();
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // card top: logo + title, thin blue line under it
            Row(children: [
              ClipOval(child: Image.asset('assets/logo.png', width: 24, height: 24)),
              const SizedBox(width: 6),
              Expanded(child: Text('Service ID Card'.tr, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Brand.blue), overflow: TextOverflow.ellipsis)),
              Container(width: 8, height: 8, decoration: BoxDecoration(color: statusColor(st), shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text(statusText(st).tr, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor(st))),
            ]),
            const Divider(color: Color(0xFF9CC3E6), thickness: 1.5, height: 14),
            // the family photo
            LayoutBuilder(builder: (context, box) => NetPhoto(str(f['photoId']), width: box.maxWidth, height: box.maxWidth / cardPhotoRatio, radius: 8)),
            const SizedBox(height: 8),
            Text(locName(f), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Brand.ink), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
              Text(str(f['pdNumber']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.blue, letterSpacing: 0.4)),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '${'Village'.tr}: ', style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700)),
                    TextSpan(text: locName(f['village']), style: const TextStyle(color: Brand.blue, fontWeight: FontWeight.w700)),
                  ]),
                  style: const TextStyle(fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            if (Api.isBoss || waiting) ...[
              const SizedBox(height: 4),
              Row(children: [
                if (Api.isBoss) Expanded(child: Text('${'PC'.tr}: ${locName(f['buyer'])}', style: const TextStyle(fontSize: 12.5, color: Brand.muted), overflow: TextOverflow.ellipsis)) else const Spacer(),
                if (waiting) Text('Waiting'.tr, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.amber)),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}
