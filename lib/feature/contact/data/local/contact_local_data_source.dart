import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/sync_status.dart';
import '../remote/contact_dto.dart';
import 'app_database.dart';
import 'contact_mapper.dart';
import 'tables.dart';

class ContactsLocalDataSource {
  ContactsLocalDataSource(this._db);
  final AppDatabase _db;
  final _uuid = const Uuid();

  // ---------- Reads (the UI watches these) ----------

  Stream<List<Contact>> watchAll({String query = ''}) {
    final select = _db.select(_db.contacts)
      ..where((c) => c.isDeleted.equals(false));
    final text = query.trim();
    if (text.isNotEmpty) {
      select.where((c) => c.name.contains(text) | c.email.contains(text));
    }
    select.orderBy([(c) => OrderingTerm.asc(c.name.lower())]);
    return select.watch().map((rows) => rows.map((r) => r.toEntity()).toList());
  }

  Stream<Contact?> watchOne(String localId) {
    final select = _db.select(_db.contacts)
      ..where((c) => c.localId.equals(localId) & c.isDeleted.equals(false));
    return select.watchSingleOrNull().map((row) => row?.toEntity());
  }

  // ---------- Server data coming in ----------

  Future<void> upsertFromServer(List<ContactDto> dtos) {
    return _db.transaction(() async {
      for (final dto in dtos) {
        final existing = await (_db.select(
          _db.contacts,
        )..where((c) => c.serverId.equals(dto.id))).getSingleOrNull();

        if (existing == null) {
          await _db
              .into(_db.contacts)
              .insert(
                ContactsCompanion.insert(
                  localId: _uuid.v4(),
                  serverId: Value(dto.id),
                  name: dto.name,
                  email: dto.email,
                  phone: dto.phone,
                  avatarUrl: Value(dto.avatarUrl),
                  syncStatus: SyncStatus.sync,
                  updatedAt: DateTime.now(),
                ),
              );
        } else if (!existing.isDeleted &&
            existing.syncStatus == SyncStatus.sync) {
          await (_db.update(
            _db.contacts,
          )..where((c) => c.localId.equals(existing.localId))).write(
            ContactsCompanion(
              name: Value(dto.name),
              email: Value(dto.email),
              phone: Value(dto.phone),
              avatarUrl: Value(dto.avatarUrl),
              updatedAt: Value(DateTime.now()),
            ),
          );
        }
      }
    });
  }

  // ---------- User changes (row + queue in ONE transaction) ----------

  Future<void> create(Contact contact) {
    return _db.transaction(() async {
      await _db.into(_db.contacts).insert(contact.toCompanion());
      await _enqueue(contact.localId, SyncOperation.create);
    });
  }

  Future<void> update(Contact contact) {
    return _db.transaction(() async {
      await (_db.update(
        _db.contacts,
      )..where((c) => c.localId.equals(contact.localId))).write(
        ContactsCompanion(
          name: Value(contact.name),
          email: Value(contact.email),
          phone: Value(contact.phone),
          syncStatus: const Value(SyncStatus.pending),
          updatedAt: Value(contact.updatedAt),
        ),
      );

      final queued = await (_db.select(
        _db.syncQueue,
      )..where((q) => q.contactLocalId.equals(contact.localId))).get();

      if (queued.isEmpty) {
        await _enqueue(contact.localId, SyncOperation.update);
      } else {
        // A create/update is already waiting and will send the latest row.
        // Reset its retry state so a failed item gets a fresh chance.
        await (_db.update(
          _db.syncQueue,
        )..where((q) => q.contactLocalId.equals(contact.localId))).write(
          const SyncQueueCompanion(
            attempts: Value(0),
            nextAttemptAt: Value(null),
            lastError: Value(null),
          ),
        );
      }
    });
  }

  Future<void> delete(String localId) {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.contacts,
      )..where((c) => c.localId.equals(localId))).getSingleOrNull();
      if (row == null) return;

      // Whatever was waiting for this contact is now pointless.
      await (_db.delete(
        _db.syncQueue,
      )..where((q) => q.contactLocalId.equals(localId))).go();

      if (row.serverId == null) {
        // The server never knew it: erase it, send nothing.
        await (_db.delete(
          _db.contacts,
        )..where((c) => c.localId.equals(localId))).go();
      } else {
        // Hide it now, and tell the server later.
        await (_db.update(
          _db.contacts,
        )..where((c) => c.localId.equals(localId))).write(
          const ContactsCompanion(
            isDeleted: Value(true),
            syncStatus: Value(SyncStatus.pending),
          ),
        );
        await _enqueue(localId, SyncOperation.delete);
      }
    });
  }

  Future<void> _enqueue(String localId, SyncOperation operation) {
    return _db
        .into(_db.syncQueue)
        .insert(
          SyncQueueCompanion.insert(
            contactLocalId: localId,
            operation: operation,
            createdAt: DateTime.now(),
          ),
        );
  }
}
