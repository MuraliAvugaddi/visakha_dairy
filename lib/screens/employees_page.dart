// employees_page.dart — the "Employees" tab: everybody under you (unit heads, BCC heads, buyers), with search and role filter.
// Tap a person to see his farmers. The green button adds a new login.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/api_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'employee_page.dart';
import 'node_forms.dart';

class EmployeesController extends GetxController {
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
      items.value = await Api.getList(Endpoints.users, query: {if (role.value.isNotEmpty) 'role': role.value, if (search.text.trim().isNotEmpty) 'q': search.text.trim()});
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

  void setRole(String r) {
    role.value = r;
    fetch();
  }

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
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Brand.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text('Add employee'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
        onPressed: () async {
          if (await addEmployeeWizard()) c.fetch();
        },
      ),
      body: PageBody(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(children: [
              TextField(
                controller: c.search,
                onChanged: c.onSearch,
                style: const TextStyle(fontSize: 17),
                decoration: InputDecoration(hintText: 'Search name or username'.tr, prefixIcon: const Icon(Icons.search)),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: Obx(() => ListView(scrollDirection: Axis.horizontal, children: [
                      for (final r in roles)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(r.isEmpty ? 'All'.tr : roleLabel(r), style: const TextStyle(fontSize: 15)),
                            selected: c.role.value == r,
                            onSelected: (_) => c.setRole(r),
                          ),
                        ),
                    ])),
              ),
            ]),
          ),
          Expanded(
            child: Obx(() {
              if (c.error.value != null && c.items.isEmpty) return ErrorBox(c.error.value!, c.fetch);
              if (c.items.isEmpty) return c.loading.value ? const Loading() : const EmptyBox('No employees yet', icon: Icons.badge_outlined);
              return RefreshIndicator(
                onRefresh: c.fetch,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: c.items.length,
                  itemBuilder: (context, i) => EmployeeTile(c.items[i], onBack: c.fetch),
                ),
              );
            }),
          ),
        ]),
      ),
    );
  }
}
