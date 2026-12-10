import 'dart:io';

import 'package:flutter/foundation.dart';

class ConnectivityProvider extends ChangeNotifier {
  bool _online = true;
  bool _checking = false;

  bool get online => _online;
  bool get checking => _checking;

  Future<void> check() async {
    if (_checking) return;
    _checking = true;
    notifyListeners();
    bool ok;
    try {
      final r = await InternetAddress.lookup('example.com').timeout(const Duration(seconds: 4));
      ok = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
    } catch (_) {
      ok = false;
    }
    _online = ok;
    _checking = false;
    notifyListeners();
  }
}