import 'package:contact_manager/core/error/app_exception.dart';
import 'package:dio/dio.dart';


import '../../domain/entities/contact.dart';
import 'contact_dto.dart';

class RemotePage {
  const RemotePage({required this.contacts, required this.total});
  final List<ContactDto> contacts;
  final int total;
}

abstract interface class ContactsRemoteDataSource {
  Future<RemotePage> fetchPage({required int limit, required int skip});
  Future<List<ContactDto>> search(String query);
  Future<ContactDto> create(Contact contact);
  Future<ContactDto> update(int serverId, Contact contact);
  Future<void> delete(int serverId);
}

class DioContactsRemoteDataSource implements ContactsRemoteDataSource {
  DioContactsRemoteDataSource(this._dio);
  final Dio _dio;

  @override
  Future<RemotePage> fetchPage({required int limit, required int skip}) {
    return _guard(() async {
      final res = await _dio.get<Map<String, dynamic>>(
        '/users',
        queryParameters: {'limit': limit, 'skip': skip},
      );
      final data = res.data!;
      return RemotePage(
        contacts: _parseUsers(data['users']),
        total: (data['total'] as num?)?.toInt() ?? 0,
      );
    });
  }

  @override
  Future<List<ContactDto>> search(String query) {
    return _guard(() async {
      final res = await _dio.get<Map<String, dynamic>>(
        '/users/search',
        queryParameters: {'q': query},
      );
      return _parseUsers(res.data!['users']);
    });
  }

  @override
  Future<ContactDto> create(Contact contact) {
    return _guard(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        '/users/add',
        data: contact.toRemoteJson(),
      );
      return ContactDto.fromJson(res.data!);
    });
  }

  @override
  Future<ContactDto> update(int serverId, Contact contact) {
    return _guard(() async {
      final res = await _dio.put<Map<String, dynamic>>(
        '/users/$serverId',
        data: contact.toRemoteJson(),
      );
      return ContactDto.fromJson(res.data!);
    });
  }

  @override
  Future<void> delete(int serverId) {
    return _guard(() => _dio.delete<void>('/users/$serverId'));
  }

  List<ContactDto> _parseUsers(Object? raw) {
    final list = raw as List<dynamic>? ?? const [];
    return list
        .map((e) => ContactDto.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Turns Dio errors into our own typed exceptions.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          throw const NetworkException();
        case DioExceptionType.badResponse:
          final code = e.response?.statusCode;
          if (code == 404) throw const NotFoundException();
          throw ServerException(code);
        case DioExceptionType.cancel:
          rethrow;
        default:
          throw const NetworkException();
      }
    }
  }
}