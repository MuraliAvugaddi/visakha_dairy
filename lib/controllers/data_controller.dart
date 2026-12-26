// data_controller.dart — the base for every screen that LOADS something from the server.
//
// A controller holds 3 things:  data (the answer)  ·  error (a message)  ·  loading
// The screen only draws them. When data changes, GetX redraws the screen by itself (no setState).
//
// To make a new one:
//   class MyController extends DataController<List<Map<String, dynamic>>> {
//     @override Future<List<Map<String, dynamic>>> load() => Api.getList(Endpoints.users);
//   }
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/api.dart';
import '../core/widgets.dart';

/// Add to a controller to reload when the person comes back to the app
/// (phone unlocked, switched back from WhatsApp, browser tab opened again).
mixin ReloadWhenAppOpens on GetxController {
  late final _ResumeWatcher _watcher = _ResumeWatcher(onAppOpened);

  /// What to do when the app is opened again (silently).
  void onAppOpened();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(_watcher);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(_watcher);
    super.onClose();
  }
}

class _ResumeWatcher with WidgetsBindingObserver {
  final VoidCallback onOpened;
  DateTime _last = DateTime.now();
  _ResumeWatcher(this.onOpened);
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // at most once in 15 seconds, so quick back-and-forth does not load again and again
    if (state == AppLifecycleState.resumed && DateTime.now().difference(_last) > const Duration(seconds: 15)) {
      _last = DateTime.now();
      onOpened();
    }
  }
}

abstract class DataController<T> extends GetxController with ReloadWhenAppOpens {
  @override
  void onAppOpened() => reload(silent: true);

  final Rxn<T> data = Rxn<T>();
  final RxnString error = RxnString();
  final RxBool loading = false.obs;

  /// Set a time to refresh by itself (silently) while the screen is open.
  Duration? get refreshEvery => null;

  /// Ask the server. Put the API calls here.
  Future<T> load();

  Timer? _timer;
  int _ticket = 0; // only the newest request may write the answer
  bool _dead = false;

  @override
  void onInit() {
    super.onInit();
    reload();
    final e = refreshEvery;
    if (e != null) _timer = Timer.periodic(e, (_) => reload(silent: true));
  }

  @override
  void onClose() {
    _dead = true;
    _timer?.cancel();
    super.onClose();
  }

  Future<void> reload({bool silent = false}) async {
    final mine = ++_ticket;
    if (!silent) {
      loading.value = true;
      if (data.value == null) error.value = null; // show the spinner again after "Try again"
    }
    try {
      final v = await load();
      if (_dead || mine != _ticket) return;
      data.value = v;
      error.value = null;
    } catch (e) {
      if (_dead || mine != _ticket) return;
      if (data.value == null) error.value = e is ApiException ? e.message : 'Could not load. Please try again.';
    } finally {
      if (!_dead && mine == _ticket) loading.value = false;
    }
  }

  /// Draws: spinner -> error with "Try again" -> your widgets. Call it inside GetX<...>(builder: (c) => c.view(...)).
  Widget view(Widget Function(T data, Future<void> Function() reload) build) {
    final d = data.value;
    if (d != null) return build(d, () => reload());
    final e = error.value;
    if (e != null) return ErrorBox(e, () => reload());
    return const Loading();
  }
}
