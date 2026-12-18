import '../entities/contact.dart';

abstract interface class ContactRepository {
  /// Reads only from the local DB. An empty [query] means "everything".
  Stream<List<Contact>> watchContacts({String query = ''});

  Stream<Contact?> watchContact(String localId);

  /// Fetches one page from the API into the local DB.
  /// Returns the server's total count. Throws on network failure.
  Future<int> refreshPage({required int skip, required int limit});

  /// Fetches search matches from the API into the local DB.
  Future<void> refreshSearch(String query);

  Future<void> create(Contact contact);
  Future<void> update(Contact contact);
  Future<void> delete(String localId);
}
