import 'package:flutter/foundation.dart';

class NavProvider extends ChangeNotifier {
  int _tab = 0;

  int get tab => _tab;

  void setTab(int i) {
    if (_tab == i) return;
    _tab = i;
    notifyListeners();
  }
}