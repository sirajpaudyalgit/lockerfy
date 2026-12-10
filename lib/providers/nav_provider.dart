// Remembers which bottom-navigation tab is selected.

import 'package:flutter/foundation.dart';

class NavProvider extends ChangeNotifier {
  int _tab = 0; // 0 Home, 1 Explore, 2 Bookings, 3 Profile

  int get tab => _tab;

  void setTab(int i) {
    if (_tab == i) return;
    _tab = i;
    notifyListeners();
  }
}