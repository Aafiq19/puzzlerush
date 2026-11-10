import 'package:flutter/foundation.dart';

class HubTabController extends ChangeNotifier {
  static const home = 0;
  static const play = 1;
  static const progress = 2;
  static const profile = 3;

  var index = 0;

  void goTo(int value) {
    if (index == value) {
      return;
    }
    index = value;
    notifyListeners();
  }
}
