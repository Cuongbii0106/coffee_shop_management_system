/// A domain-level exception that carries a user-facing message and
/// optional field reference for targeted UI error display.
///
/// Supported [field] values:
/// - `name`, `employeeCode`, `email`, `phone`, `role`, `password`, `general`
class BusinessException implements Exception {
  final String message;
  final String? field;

  const BusinessException(this.message, {this.field});

  @override
  String toString() => message;
}
