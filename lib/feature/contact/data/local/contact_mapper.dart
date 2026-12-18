import 'package:drift/drift.dart';

import '../../domain/entities/contact.dart';
import 'app_database.dart';

extension ContactRowMapper on ContactRow {
  Contact toEntity() => Contact(
        localId: localId,
        serverId: serverId,
        name: name,
        email: email,
        phone: phone,
        avatarUrl: avatarUrl,
        syncStatus: syncStatus,
        updatedAt: updatedAt,
      );
}

extension ContactEntityMapper on Contact {
  ContactsCompanion toCompanion() => ContactsCompanion(
        localId: Value(localId),
        serverId: Value(serverId),
        name: Value(name),
        email: Value(email),
        phone: Value(phone),
        avatarUrl: Value(avatarUrl),
        syncStatus: Value(syncStatus),
        updatedAt: Value(updatedAt),
      );
}