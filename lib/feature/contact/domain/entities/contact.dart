import 'package:equatable/equatable.dart';

import 'sync_status.dart';

class Contact extends Equatable {
  final String localId;
  final int? serverId;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final SyncStatus syncStatus;
  final DateTime updatedAt;
  const Contact({
    required this.localId,
    this.serverId,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    this.syncStatus = SyncStatus.pending,
    required this.updatedAt,
  });

  Contact copyWith({
    int? serverId,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    SyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return Contact(
      localId: localId,
      serverId: serverId ?? this.serverId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      syncStatus: syncStatus ?? this.syncStatus,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    localId,
    serverId,
    name,
    email,
    phone,
    avatarUrl,
    syncStatus,
    updatedAt,
  ];
}
