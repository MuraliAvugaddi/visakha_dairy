// employees_page.dart — the "Employees" tab: everybody under you (unit heads, BCC heads, buyers), with search and role filter.
// Tap a person to see his farmers. The green button adds a new login.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/data_controller.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'employee_page.dart';
import 'node_forms.dart';

class EmployeesController extends GetxController with ReloadWhenAppOpens {
  @override
  void onAppOpened() => fetch();

  final items = <Map<String, dynamic>>[].obs;
  final role = ''.obs;
  final loading = false.obs;
  final error = RxnString();
  final search = TextEditingController();
  Timer? _debounce;

  @override
  void onInit() {
    super.onInit();
    fetch();
  }

  Future<void> fetch() async {
    loading.value = true;
    error.value = null;
    try {
      // everybody (only the search goes to the server); the role tabs filter here, so each tab can show its count
      items.value = await Api.getList(Endpoints.users, query: {if (search.text.trim().isNotEmpty) 'q': search.text.trim()});
    } catch (e) {
      error.value = e is ApiException ? e.message : 'Could not load. Please try again.';
    } finally {
      loading.value = false;
    }
  }

  void onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), fetch);
  }

  void setRole(String r) => role.value = r;

  List<Map<String, dynamic>> get shown => role.value.isEmpty ? items : items.where((u) => str(u['role']) == role.value).toList();
  int count(String r) => r.isEmpty ? items.length : items.where((u) => str(u['role']) == r).length;

  @override
  void onClose() {
    _debounce?.cancel();
    search.dispose();
    super.onClose();
  }
}

class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});
  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  late final String tag;
  late final EmployeesController c;

  @override
  void initState() {
    super.initState();
    tag = UniqueKey().toString();
    c = Get.put(EmployeesController(), tag: tag);
  }

  @override
  void dispose() {
    Get.delete<EmployeesController>(tag: tag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final roles = ['', ...rolesICanMake()];
    final groupTitle = {'unit_head': 'Unit heads', 'bcc_head': 'BCC heads', 'buyer': 'Village buyers'};
    return RefreshIndicator(
      onRefresh: c.fetch,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 40), children: [
        PageBody(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // ---- title + add button (at the top, where people look first) ----
            Row(children: [
              Expanded(
                child: Obx(() => Text.rich(TextSpan(children: [
                      TextSpan(text: 'Employees'.tr, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Brand.ink)),
                      TextSpan(text: '   ${c.items.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Brand.muted)),
                    ]))),
              ),
              FilledButton.icon(
                onPressed: () async {
                  if (await addEmployeeWizard()) c.fetch();
                },
                icon: const Icon(Icons.person_add_alt_1, size: 19),
                label: Text('Add employee'.tr),
                style: FilledButton.styleFrom(backgroundColor: Brand.green, minimumSize: const Size(0, 42), padding: const EdgeInsets.symmetric(horizontal: 14), textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 14),
            // ---- search + role tabs + the list, all in one box ----
            PlainBox(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                  child: TextField(
                    controller: c.search,
                    onChanged: c.onSearch,
                    style: const TextStyle(fontSize: 16),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search name, username or mobile'.tr,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      fillColor: Brand.bg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
                // tabs with a line under the chosen one, and how many are in each
                Obx(() => SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(children: [
                        for (final r in roles) _tab(r.isEmpty ? 'All'.tr : roleLabel(r), c.count(r), c.role.value == r, () => c.setRole(r)),
                      ]),
                    )),
                const Divider(height: 1, color: Brand.line),
                Obx(() {
                  if (c.error.value != null && c.items.isEmpty) return Padding(padding: const EdgeInsets.all(16), child: ErrorBox(c.error.value!, c.fetch));
                  if (c.items.isEmpty && c.loading.value) return const Padding(padding: EdgeInsets.all(24), child: Loading());
                  final list = c.shown;
                  if (list.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text((c.search.text.trim().isEmpty ? 'No employees yet' : 'Nothing found').tr, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, fontSize: 15)),
                    );
                  }
                  // "All": grouped under small headings (Unit heads / BCC heads / Village buyers)
                  final groups = c.role.value.isEmpty ? ['unit_head', 'bcc_head', 'buyer'] : [c.role.value];
                  final out = <Widget>[];
                  for (final g in groups) {
                    final people = list.where((u) => str(u['role']) == g).toList();
                    if (people.isEmpty) continue;
                    if (c.role.value.isEmpty) out.add(_groupHead('${(groupTitle[g] ?? g).tr}  (${people.length})'));
                    for (var i = 0; i < people.length; i++) {
                      if (i > 0) out.add(const Divider(height: 1, indent: 66, color: Brand.line));
                      out.add(_row(people[i]));
                    }
                  }
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out);
                }),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _tab(String label, int n, bool on, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: on ? Brand.blue : Colors.transparent, width: 2.5))),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: label, style: TextStyle(fontSize: 15, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? Brand.blue : Brand.ink)),
            TextSpan(text: '  $n', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Brand.blue : Brand.grey)),
          ])),
        ),
      );

  Widget _groupHead(String t) => Container(
        color: Brand.bg,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text(t.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Brand.muted, letterSpacing: 0.5)),
      );

  /// One person: avatar · name (username) · role and place · farmers (active · inactive · dropout) · ›
  Widget _row(Map<String, dynamic> u) {
    final role = str(u['role']);
    final counts = asMap(u['counts']);
    final active = u['active'] == true;
    final username = str(u['username']);
    return InkWell(
      onTap: () async {
        await Get.to(() => EmployeePage(str(u['id'])));
        c.fetch();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 6, 11),
        child: Row(children: [
          Avatar(str(u['name']), color: roleColor(role), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: locName(u), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Brand.ink)),
                  // the username tells two people with the same name apart
                  if (username.isNotEmpty) TextSpan(text: '   @$username', style: const TextStyle(fontSize: 13, color: Brand.grey)),
                ]),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text.rich(
                TextSpan(style: const TextStyle(fontSize: 13, color: Brand.muted), children: [
                  TextSpan(text: roleLabel(role), style: TextStyle(color: roleColor(role), fontWeight: FontWeight.w600)),
                  TextSpan(text: '  ·  ${employeeWhere(u)}'),
                  if (!active) TextSpan(text: '  ·  ${'Stopped'.tr}', style: const TextStyle(color: Brand.red, fontWeight: FontWeight.w600)),
                ]),
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${intOf(counts['total'])} ${'farmers'.tr}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Brand.ink)),
            const SizedBox(height: 2),
            Text.rich(TextSpan(style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600), children: [
              TextSpan(text: '${intOf(counts['active'])}', style: const TextStyle(color: Brand.green)),
              const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
              TextSpan(text: '${intOf(counts['inactive'])}', style: const TextStyle(color: Brand.amber)),
              const TextSpan(text: ' · ', style: TextStyle(color: Brand.grey)),
              TextSpan(text: '${intOf(counts['dropout'])}', style: const TextStyle(color: Brand.red)),
            ])),
          ]),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: Brand.grey),
        ]),
      ),
    );
  }
}