class AppRegex {
  AppRegex._();

  static final RegExp email = RegExp(
    r'^\s*[a-zA-Z0-9._%-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,4}\s*$',
  );

  static final RegExp password = RegExp(r'^.{6,}$');

  static final RegExp username = RegExp(r'^\s*[a-zA-Z0-9 ]{3,16}\s*$');
}
