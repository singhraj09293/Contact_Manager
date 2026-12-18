String? validateName(String? v) =>
    (v == null || v.trim().isEmpty) ? 'Name is required' : null;

String? validateEmail(String? v) {
  final t = v?.trim() ?? '';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t);
  return ok ? null : 'Enter a valid email';
}

String? validatePhone(String? v) {
  final t = v?.trim() ?? '';
  final digits = t.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
  final ok = RegExp(r'^\d{7,15}$').hasMatch(digits);
  return ok ? null : 'Enter a valid phone number';
}