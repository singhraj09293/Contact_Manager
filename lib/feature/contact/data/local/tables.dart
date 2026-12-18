import 'package:contact_manager/feature/contact/domain/entities/sync_status.dart';
import 'package:drift/drift.dart';

enum SyncOperation { create, update, delete }

@DataClassName('ContactRow')
class Contacts extends Table {
  TextColumn get localId => text()();
  IntColumn get serverId => integer().nullable().unique()();
  TextColumn get name => text()();
  TextColumn get email => text()();
  TextColumn get phone => text()();
  TextColumn get avatarUrl => text().nullable()();
  IntColumn get syncStatus => intEnum<SyncStatus>()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {localId};
}

@DataClassName('SyncQueueRow')
class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get contactLocalId => text()();
  IntColumn get operation => intEnum<SyncOperation>()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}
