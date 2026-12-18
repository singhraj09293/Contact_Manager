import 'dart:async';
import 'dart:math';

import 'package:contact_manager/core/error/app_exception.dart';
import 'package:contact_manager/feature/contact/data/local/app_database.dart';
import 'package:contact_manager/feature/contact/data/local/contact_local_data_source.dart';
import 'package:contact_manager/feature/contact/data/local/tables.dart';
import 'package:contact_manager/feature/contact/data/remote/contact_remote_data_source.dart';

class SyncEngine {
  SyncEngine({required this._local, required this._remote});

  static const maxAttempts = 5;

  final ContactsLocalDataSource _local;
  final ContactsRemoteDataSource _remote;

  bool _running = false;
  Timer? _timer;

  /// 2s, 4s, 8s, 16s...
  static Duration backoffFor(int attempts) =>
      Duration(seconds: 2 * pow(2, attempts).toInt());

  /// Safe hai baar baar bulana: ek time pe sirf ek run chalta hai.
  Future<void> sync() async {
    if (_running) return;
    _running = true;
    try {
      final jobs = await _local.dueJobs();
      for (final job in jobs) {
        final stop = await _process(job);
        if (stop) break; // offline hai, baaki jobs bhi fail hongi
      }
    } finally {
      _running = false;
      await _scheduleNext();
    }
  }

  /// true = ruk jao (offline).
  Future<bool> _process(SyncQueueRow job) async {
    try {
      final row = await _local.getRow(job.contactLocalId);
      if (row == null) {
        await _local.markSynced(job.id, job.contactLocalId);
        return false;
      }
      final contact = await _local.getContact(job.contactLocalId);
      if (contact == null) {
        await _local.markSynced(job.id, job.contactLocalId);
        return false;
      }

      switch (job.operation) {
        case SyncOperation.create:
          final dto = await _remote.create(contact);
          await _local.markSynced(job.id, job.contactLocalId, serverId: dto.id);
        case SyncOperation.update:
          if (row.serverId == null) {
            // Server ko pata hi nahi: create ki tarah bhejo.
            final dto = await _remote.create(contact);
            await _local.markSynced(
              job.id,
              job.contactLocalId,
              serverId: dto.id,
            );
          } else {
            try {
              await _remote.update(row.serverId!, contact);
            } on NotFoundException {
              // Fake server: ise success maano.
            }
            await _local.markSynced(job.id, job.contactLocalId);
          }
        case SyncOperation.delete:
          try {
            if (row.serverId != null) await _remote.delete(row.serverId!);
          } on NotFoundException {
            // Pehle se nahi hai, matlab kaam ho gaya.
          }
          await _local.markSynced(job.id, job.contactLocalId);
      }
      return false;
    } on NetworkException {
      await _local.deferJob(job.id);
      return true;
    } on AppException catch (e) {
      await _local.markAttemptFailed(
        job,
        error: e.message,
        backoff: backoffFor(job.attempts + 1),
        maxAttempts: maxAttempts,
      );
      return false;
    }
  }

  /// Agle waqt pe dobara sync chalao (backoff ke liye).
  Future<void> _scheduleNext() async {
    _timer?.cancel();
    final next = await _local.nextJobTime();
    if (next == null) return;
    final wait = next.difference(DateTime.now());
    _timer = Timer(wait.isNegative ? Duration.zero : wait, sync);
  }

  void dispose() => _timer?.cancel();
}
