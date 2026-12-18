import 'package:contact_manager/core/di/providers.dart';
import 'package:contact_manager/feature/contact/presentation/screen/contact_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ContactListScreen extends ConsumerStatefulWidget {
  const ContactListScreen({super.key});

  @override
  ConsumerState<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends ConsumerState<ContactListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(contactsControllerProvider).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final loadingMore = ref.watch(isLoadingMoreProvider);
    final contacts = ref.watch(contactsStreamProvider);
    final refreshing = ref.watch(isRefreshingProvider);
    final error = ref.watch(loadErrorProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Contacts')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/new'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search name or email',
                border: OutlineInputBorder(),
              ),
              onChanged: (t) =>
                  ref.read(contactsControllerProvider).onSearchChanged(t),
            ),
          ),
          if (error != null)
            MaterialBanner(
              content: Text(error),
              actions: [
                TextButton(
                  onPressed: () =>
                      ref.read(contactsControllerProvider).refresh(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(
            child: contacts.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                if (list.isEmpty) {
                  return Center(
                    child: refreshing
                        ? const CircularProgressIndicator()
                        : Text(
                            error != null
                                ? 'No contacts. Check your internet.'
                                : 'No contacts yet',
                          ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(contactsControllerProvider).refresh(),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
                        ref
                            .read(contactsControllerProvider)
                            .loadMore(list.length);
                      }
                      return false;
                    },
                    child: ListView.builder(
                      itemCount: list.length + (loadingMore ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (i == list.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final c = list[i];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(c.name.isEmpty ? '?' : c.name[0]),
                          ),
                          title: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${c.email}\n${c.phone}'),
                          isThreeLine: true,
                          onTap: () => context.push('/contact/${c.localId}'),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
