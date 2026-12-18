import 'package:contact_manager/feature/contact/presentation/screen/contact_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('show the contact list', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ContactList()));
    expect(find.text('Contacts'), findsOneWidget);
  });
  
}
