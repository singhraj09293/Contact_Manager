// ignore_for_file: public_member_api_docs, sort_constructors_first


import 'package:contact_manager/feature/contact/domain/entities/contact.dart';
import 'package:equatable/equatable.dart';

class ContactDto extends Equatable {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;

  const ContactDto({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.avatarUrl,
  });

  factory ContactDto.fromJson(Map<String, dynamic> json) {
    final first = (json['firstName'] as String?)?.trim() ?? '';
    final last = (json['lastName'] as String?)?.trim() ?? '';
    return ContactDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: '$first $last'.trim(),
      email: (json['email'] as String?)?.trim() ?? '',
      phone: (json['phone'] as String?)?.trim() ?? '',
      avatarUrl: json['image'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, name, email, phone, avatarUrl];
}

extension ContactToRemoteJson on Contact {
  Map<String, dynamic> toRemoteJson() {
    final trimmed = name.trim();
    final space = trimmed.indexOf(' ');
    final first = space == -1 ? trimmed : trimmed.substring(0, space);
    final last = space == -1 ? '' : trimmed.substring(space + 1).trim();
    return {
      'firstName': first,
      'lastName': last,
      'email': email,
      'phone': phone,
    };
  }
}
