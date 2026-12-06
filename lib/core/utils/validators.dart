class Validators {
  Validators._();

  static String? required(String? value) {
    if (value == null || value.isEmpty) return 'This field is required';
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    if (!value.contains('@')) return 'Invalid email';
    return null;
  }
}
