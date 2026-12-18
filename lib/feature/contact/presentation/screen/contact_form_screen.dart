import 'package:contact_manager/core/di/providers.dart';
import 'package:contact_manager/feature/contact/domain/entities/contact.dart';
import 'package:contact_manager/feature/contact/domain/validator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

class ContactFormScreen extends ConsumerStatefulWidget {
  /// null = naya contact, warna edit.
  const ContactFormScreen({super.key, this.localId});
  final String? localId;

  @override
  ConsumerState<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends ConsumerState<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Contact? _existing;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final id = widget.localId;
    if (id == null) {
      _loaded = true;
    } else {
      ref.read(contactRepositoryProvider).watchContact(id).first.then((c) {
        if (!mounted) return;
        setState(() {
          _existing = c;
          _name.text = c?.name ?? '';
          _email.text = c?.email ?? '';
          _phone.text = c?.phone ?? '';
          _loaded = true;
        });
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true); // double-tap se bachav
    final repo = ref.read(contactRepositoryProvider);
    final now = DateTime.now();
    try {
      if (_existing == null) {
        await repo.create(
          Contact(
            localId: const Uuid().v4(),
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
            updatedAt: now,
          ),
        );
      } else {
        await repo.update(
          _existing!.copyWith(
            name: _name.text.trim(),
            email: _email.text.trim(),
            phone: _phone.text.trim(),
          ),
        );
      }
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not save')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.localId != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit contact' : 'New contact')),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: validateName,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _email,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: validateEmail,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: validatePhone,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
