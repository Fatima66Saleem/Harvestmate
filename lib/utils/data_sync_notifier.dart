import 'package:flutter/foundation.dart';

class DataSyncNotifier extends ChangeNotifier {
  static final DataSyncNotifier _instance = DataSyncNotifier._internal();
  factory DataSyncNotifier() => _instance;
  DataSyncNotifier._internal();

  int _refreshCounter = 0;
  String? _lastUpdatedScreen;

  int get refreshCounter => _refreshCounter;
  String? get lastUpdatedScreen => _lastUpdatedScreen;

  void notifyDataChanged({required String screenName}) {
    _refreshCounter++;
    _lastUpdatedScreen = screenName;
    notifyListeners();
  }

  void refreshScreen(String screenName) {
    notifyDataChanged(screenName: screenName);
  }
}

final dataSyncNotifier = DataSyncNotifier();
