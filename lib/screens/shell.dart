// shell.dart — the frame after login. Wide screen: a blue sidebar with the logo, tabs, your name and a LOGOUT button.
// Phone: top bar + bottom tabs; Logout is in the round person menu (top right) and is also shown in a red row.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../core/api.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../core/widgets.dart';
import 'dashboard_page.dart';
import 'employees_page.dart';
import 'farmers_page.dart';
import 'node_page.dart';
import 'requests_page.dart';
import 'staff_page.dart';

class _Tab {
  final String label;
  final IconData icon;
  final Widget Function() page;
  const _Tab(this.label, this.icon, this.page);
}

class ShellController extends GetxController {
  final index = 0.obs;
}

List<_Tab> _tabsFor(String role) {
  const farmers = _Tab('Farmers', Icons.groups_outlined, FarmersPage.new);
  const reqs = _Tab('Requests', Icons.swap_horiz, RequestsPage.new);
  const approvals = _Tab('Approvals', Icons.fact_check_outlined, RequestsPage.new);
  const reports = _Tab('Reports', Icons.insights_outlined, DashboardPage.new);
  const employees = _Tab('Employees', Icons.badge_outlined, EmployeesPage.new);
  const staff = _Tab('Staff cards', Icons.contact_page_outlined, StaffPage.new);
  if (role == 'buyer') return const [_Tab('Home', Icons.home_outlined, DashboardPage.new), farmers, reqs];
  if (role == 'superadmin') {
    return [
      _Tab('Units', Icons.apartment, () => const NodePage(type: 'root', top: true)),
      employees,
      staff,
      approvals,
      farmers,
      reports,
    ];
  }
  if (role == 'unit_head') {
    return [
      _Tab('My unit', Icons.apartment, () => NodePage(type: 'unit', id: str(Api.user['unitId']), top: true)),
      employees,
      approvals,
      farmers,
      reports,
    ];
  }
  return [
    _Tab('My BCC', Icons.account_tree_outlined, () => NodePage(type: 'bcc', id: str(Api.user['bccId']), top: true)),
    employees,
    approvals,
    farmers,
    reports,
  ];
}

String _scopeLine() {
  final u = Api.user;
  switch (Api.role) {
    case 'buyer':
      return '${locName(u['village'])} · ${locName(u['bcc'])}';
    case 'bcc_head':
      return '${locName(u['bcc'])} · ${locName(u['unit'])}';
    case 'unit_head':
      return locName(u['unit']);
    default:
      return 'All units'.tr;
  }
}

Future<void> askLogout() async {
  if (await confirm('Logout', 'Do you want to log out?', yes: 'Logout')) {
    await Get.find<AuthController>().logout();
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late final ShellController sc;
  DateTime? _lastBack;

  /// Phone "back" button on the main screen: other tab -> first tab; first tab -> press twice to close.
  void _onBack() {
    if (sc.index.value != 0) {
      sc.index.value = 0;
      return;
    }
    final now = DateTime.now();
    if (_lastBack != null && now.difference(_lastBack!) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
    } else {
      _lastBack = now;
      toast('Press back again to close the app'.tr);
    }
  }

  @override
  void initState() {
    super.initState();
    Get.delete<ShellController>(force: true); // a new login always starts on the first tab
    sc = Get.put(ShellController());
  }

  @override
  void dispose() {
    Get.delete<ShellController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabsFor(Api.role);
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 900;
      return Obx(() {
        // re-draw when the language changes
        langCode.value;
        final i = sc.index.value.clamp(0, tabs.length - 1);
        final page = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOut,
          transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.015), end: Offset.zero).animate(anim), child: child)),
          child: KeyedSubtree(key: ValueKey('tab$i'), child: tabs[i].page()),
        );
        if (wide) {
          return Scaffold(
            body: Row(children: [
              _Sidebar(tabs: tabs, index: i, onTap: (v) => sc.index.value = v),
              Expanded(child: page),
            ]),
          );
        }
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onBack();
          },
          child: Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Row(children: [
              Image.asset('assets/logo_round.png', width: 36, height: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(locName(Api.user), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
                  Text('${roleLabel(Api.role)} · ${_scopeLine()}', style: const TextStyle(fontSize: 12, color: Brand.muted), overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
            actions: [
              const LangToggle(),
              PopupMenuButton<String>(
                icon: const Icon(Icons.account_circle_outlined, size: 28),
                onSelected: (v) {
                  if (v == 'pw') changePasswordDialog();
                  if (v == 'out') askLogout();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'pw', child: Text('Change password'.tr)),
                  PopupMenuItem(value: 'out', child: Text('Logout'.tr, style: const TextStyle(color: Brand.red, fontWeight: FontWeight.w700))),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: page,
          bottomNavigationBar: NavigationBar(
            selectedIndex: i,
            onDestinationSelected: (v) => sc.index.value = v,
            destinations: [for (final t in tabs) NavigationDestination(icon: Icon(t.icon), label: t.label.tr)],
          ),
        ),
        );
      });
    });
  }
}

class _Sidebar extends StatelessWidget {
  final List<_Tab> tabs;
  final int index;
  final void Function(int) onTap;
  const _Sidebar({required this.tabs, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: Brand.blueDark,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
            child: Row(children: [
              ClipOval(child: Image.asset('assets/logo.png', width: 48, height: 48)),
              const SizedBox(width: 12),
              Expanded(child: Text('Visakha Dairy'.tr, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800))),
            ]),
          ),
          for (var n = 0; n < tabs.length; n++) _item(tabs[n], n == index, () => onTap(n)),
          const Spacer(),
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white.withAlpha(24), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(str(Api.user['name']), color: Colors.white, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(locName(Api.user), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15), overflow: TextOverflow.ellipsis),
                    Text('${roleLabel(Api.role)} · ${_scopeLine()}', style: const TextStyle(color: Color(0xFFC9D2F2), fontSize: 12), overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
              const SizedBox(height: 10),
              const LangToggle(light: true),
              TextButton.icon(
                onPressed: changePasswordDialog,
                icon: const Icon(Icons.key, color: Colors.white, size: 18),
                label: Text('Change password'.tr, style: const TextStyle(color: Colors.white)),
              ),
              const SizedBox(height: 4),
              FilledButton.icon(
                onPressed: askLogout,
                icon: const Icon(Icons.logout),
                label: Text('Logout'.tr),
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Brand.red, minimumSize: const Size.fromHeight(46)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _item(_Tab t, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(children: [
              Icon(t.icon, color: selected ? Brand.blue : Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(t.label.tr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: selected ? Brand.blue : Colors.white))),
            ]),
          ),
        ),
      ),
    );
  }
}

Future<void> changePasswordDialog() async {
  final oldC = TextEditingController(), newC = TextEditingController();
  var show = false;
  String? err;
  await Get.dialog(StatefulBuilder(
    builder: (context, setS) => AppDialog(
      title: 'Change password',
      subtitle: '${locName(Api.user)}  ·  @${str(Api.user['username'])}',
      icon: Icons.key_outlined,
      okLabel: 'Save password',
      onOk: () async {
        if (oldC.text.isEmpty) {
          setS(() => err = 'Old password'.tr);
          return;
        }
        if (newC.text.length < 6) {
          setS(() => err = 'New password (6 or more letters)'.tr);
          return;
        }
        final ok = await run(() async => Api.post('/auth/password', {'oldPassword': oldC.text, 'newPassword': newC.text}));
        if (ok && context.mounted) {
          Navigator.of(context).pop();
          toast('Password changed'.tr);
        }
      },
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: oldC, obscureText: !show, decoration: InputDecoration(labelText: 'Old password'.tr, prefixIcon: const Icon(Icons.lock_outline))),
        const SizedBox(height: 12),
        TextField(
          controller: newC,
          obscureText: !show,
          decoration: InputDecoration(
            labelText: 'New password (6 or more letters)'.tr,
            prefixIcon: const Icon(Icons.lock_reset),
            errorText: err,
            suffixIcon: IconButton(icon: Icon(show ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setS(() => show = !show)),
          ),
        ),
      ]),
    ),
  ));
}
