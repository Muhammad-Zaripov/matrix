import 'rule_check_type.dart';

class Issue {
  final String id;
  final String title;
  final String file;
  final int? line;
  final String severity;
  final String message;
  final String suggestion;
  final RuleCheckType checkType;
  final String store;

  const Issue({
    required this.id,
    required this.title,
    required this.file,
    this.line,
    required this.severity,
    required this.message,
    required this.suggestion,
    required this.checkType,
    this.store = 'App Store / Google Play',
  });

  String get severityLabel => severity.toUpperCase();

  String get checkTypeLabel {
    switch (checkType) {
      case RuleCheckType.autoCheck:
        return 'AUTO_CHECK';
      case RuleCheckType.semiAutoCheck:
        return 'SEMI_AUTO_CHECK';
      case RuleCheckType.manualCheck:
        return 'MANUAL_CHECK';
    }
  }
}
