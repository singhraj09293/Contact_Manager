import 'package:contact_manager/feature/contact/presentation/screen/contact_detail.dart';
import 'package:contact_manager/feature/contact/presentation/screen/contact_form_screen.dart';
import 'package:contact_manager/feature/contact/presentation/screen/contact_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const ContactListScreen(),
      ),
      GoRoute(
        path: '/new',
        builder: (context, state) => const ContactFormScreen(),
      ),
      GoRoute(
        path: '/contact/:id',
        builder: (context, state) =>
            ContactDetailScreen(localId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/contact/:id/edit',
        builder: (context, state) =>
            ContactFormScreen(localId: state.pathParameters['id']!),
      ),
    ],
  );
});
