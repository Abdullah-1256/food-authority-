import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/form_data_model.dart';
import '../services/sync_service.dart';
import '../../data/local/local_data_source.dart';

class FormProvider extends ChangeNotifier {
  final LocalDataSource localDataSource;
  final SyncService syncService;
  late StreamSubscription _connectivitySubscription;

  List<FormDataModel> _forms = [];
  List<FormDataModel> get forms => _forms;

  FormProvider({required this.localDataSource, required this.syncService}) {
    _loadForms();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      if (!results.contains(ConnectivityResult.none)) {
        // We got back online, trigger sync
        syncUnsyncedForms();
      }
    });
  }

  Future<void> _loadForms() async {
    _forms = await localDataSource.getAllForms();
    notifyListeners();
  }

  Future<void> saveForm(FormDataModel form) async {
    await localDataSource.saveForm(form);
    await _loadForms();
    // Try to sync immediately if possible
    await syncUnsyncedForms();
  }

  Future<void> syncUnsyncedForms() async {
    await syncService.syncUnsyncedForms();
    await _loadForms();
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }
}
