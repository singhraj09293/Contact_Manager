import 'dart:async';

import 'package:contact_manager/core/di/providers.dart';
import 'package:contact_manager/core/error/app_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const pageSize = 30;

class ContactsController {
  ContactsController(this._ref);
  final Ref _ref;

  Future<void> refresh() async {
    _ref.read(isRefreshingProvider.notifier).state = true;
    _ref.read(loadErrorProvider.notifier).state = null;
    try {
      _total = await _ref
          .read(contactRepositoryProvider)
          .refreshPage(skip: 0, limit: pageSize);
    } on NetworkException {
      _ref.read(loadErrorProvider.notifier).state = 'You seem to be offline';
    } on AppException catch (e) {
      _ref.read(loadErrorProvider.notifier).state = e.message;
    } finally {
      _ref.read(isRefreshingProvider.notifier).state = false;
    }
  }

  bool _loadingMore = false;
  int _total = 0;

  /// Scroll neeche pahunchne pe agla page laata hai.
  Future<void> loadMore(int currentCount) async {
    if (_loadingMore || _ref.read(isRefreshingProvider)) return;
    if (_total != 0 && currentCount >= _total) return; // sab aa chuka
    _loadingMore = true;
    _ref.read(isLoadingMoreProvider.notifier).state = true;
    try {
      _total = await _ref
          .read(contactRepositoryProvider)
          .refreshPage(skip: currentCount, limit: pageSize);
    } on AppException catch (e) {
      _ref.read(loadErrorProvider.notifier).state = e is NetworkException
          ? 'You seem to be offline'
          : e.message;
    } finally {
      _loadingMore = false;
      _ref.read(isLoadingMoreProvider.notifier).state = false;
    }
  }

  Timer? _debounce;
  int _searchId = 0;

  void onSearchChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final query = text.trim();
      _ref.read(searchQueryProvider.notifier).state = query;
      if (query.isEmpty) return;

      final myId = ++_searchId;
      try {
        await _ref.read(contactRepositoryProvider).refreshSearch(query);
        // Naya search shuru ho chuka hai toh purane ka error mat dikhao
        if (myId == _searchId) {
          _ref.read(loadErrorProvider.notifier).state = null;
        }
      } on AppException {
        return;
      }
    });
  }
}

final contactsControllerProvider = Provider<ContactsController>(
  (ref) => ContactsController(ref),
);
