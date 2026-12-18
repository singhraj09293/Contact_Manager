import 'package:contact_manager/core/di/providers.dart';
import 'package:contact_manager/feature/contact/domain/entities/contact.dart';
import 'package:contact_manager/feature/contact/presentation/screen/contact_controller.dart';
import 'package:contact_manager/feature/contact/presentation/screen/contact_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows contacts from the stream', (tester) async {
    final fake = Contact(
      localId: '1',
      name: 'Anita Rao',
      email: 'anita@mail.com',
      phone: '12345',
      updatedAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contactsStreamProvider.overrideWith((ref) => Stream.value([fake])),
          isRefreshingProvider.overrideWith((ref) => false),
          contactsControllerProvider.overrideWith(
            (ref) => _NoopController(ref),
          ),
        ],
        child: const MaterialApp(home: ContactListScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Anita Rao'), findsOneWidget);
  });
}

class _NoopController extends ContactsController {
  _NoopController(super.ref);

  @override
  Future<void> refresh() async {}
}
