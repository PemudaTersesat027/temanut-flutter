abstract final class Validators {
  static String? requiredField(String? value, {String label = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi.';
    }
    return null;
  }

  static String? login(String? value) {
    final required = requiredField(value, label: 'Email atau username');
    if (required != null) return required;
    return null;
  }

  static String? password(String? value, {bool enforceLength = false}) {
    final required = requiredField(value, label: 'Password');
    if (required != null) return required;

    if (enforceLength && value!.length < 8) {
      return 'Password minimal 8 karakter.';
    }

    return null;
  }

  static String? confirmPassword(String? value, String original) {
    final required = requiredField(value, label: 'Konfirmasi password');
    if (required != null) return required;

    if (value != original) {
      return 'Konfirmasi password tidak sesuai.';
    }

    return null;
  }

  static String? fullName(String? value) {
    return requiredField(value, label: 'Nama lengkap');
  }

  static String? username(String? value) {
    final required = requiredField(value, label: 'Username');
    if (required != null) return required;

    final cleaned = value!.trim().replaceFirst(RegExp(r'^@+'), '');
    if (cleaned.length < 3) {
      return 'Username minimal 3 karakter.';
    }

    if (!RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(cleaned)) {
      return 'Gunakan huruf, angka, titik, atau garis bawah.';
    }

    return null;
  }

  static String? email(String? value) {
    final required = requiredField(value, label: 'Email');
    if (required != null) return required;

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value!.trim())) {
      return 'Format email tidak valid.';
    }

    return null;
  }
}
