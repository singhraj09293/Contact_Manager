import 'package:contact_manager/core/di/providers.dart';
import 'package:contact_manager/core/error/app_exception.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const pageSize = 30;

class ContactsController {
  ContactsController(this._ref);
  final Ref _ref;

  /// Page 1 ko dobara laata hai. Fail ho toh error message set karta hai,
  /// lekin DB ka data wahi rehta hai.
  Future<void> refresh() async {
    _ref.read(isRefreshingProvider.notifier).state = true;
    _ref.read(loadErrorProvider.notifier).state = null;
    try {
      await _ref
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
}

final contactsControllerProvider = Provider<ContactsController>(
  (ref) => ContactsController(ref),
);
