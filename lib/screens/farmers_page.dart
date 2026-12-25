// farmers_page.dart — the list of farmers with search and status filter. Tap a farmer to open him.
// FarmersPage = the whole tab.  FarmersBlock = the same list placed inside another page (a village, a buyer).
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'farmer_detail.dart';
import 'farmer_form.dart';

class FarmersController extends GetxController {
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Api.isBuyer
          ? FloatingActionButton.extended(
              backgroundColor: Brand.green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_alt_1),
              label: Text('Add new farmer'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
              onPressed: () async {
                await Get.to(() => const FarmerFormPage());
                c.fetch(reset: true);
              },
            )
          : null,
      body: PageBody(
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: _searchAndChips(c)),
          Expanded(
            child: Obx(() {
              if (c.error.value != null && c.items.isEmpty) return ErrorBox(c.error.value!, () => c.fetch(reset: true));
              if (c.items.isEmpty) return c.loading.value ? const Loading() : const EmptyBox('No farmers found', icon: Icons.groups_outlined);
              return RefreshIndicator(
                onRefresh: () => c.fetch(reset: true),
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: c.items.length + 1,
                  itemBuilder: (context, i) {
                    if (i == c.items.length) {
                      if (c.loading.value) return const Loading();
                      if (c.hasMore) return Padding(padding: const EdgeInsets.all(8), child: OutlinedButton(onPressed: () => c.fetch(), child: Text('Show more'.tr)));
                      return Padding(padding: const EdgeInsets.all(12), child: Center(child: Text('${c.total.value} ${'farmers'.tr}', style: const TextStyle(color: Brand.muted))));
                    }
                    return FarmerTile(c.items[i], onBack: () => c.fetch(reset: true));
                  },
                ),
              );
            }),
          ),
        ]),
      ),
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
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final f in c.items) FarmerTile(f, onBack: () => c.fetch(reset: true)),
          if (c.loading.value) const Loading(),
          if (!c.loading.value && c.hasMore) Padding(padding: const EdgeInsets.all(8), child: OutlinedButton(onPressed: () => c.fetch(), child: Text('Show more'.tr))),
          if (!c.hasMore) Padding(padding: const EdgeInsets.all(12), child: Center(child: Text('${c.total.value} ${'farmers'.tr}', style: const TextStyle(color: Brand.muted)))),
        ]);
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
