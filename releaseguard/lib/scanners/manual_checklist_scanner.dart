import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class ManualChecklistScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    return const <Issue>[
      Issue(
        id: 'MAN001',
        title: 'Final policy compliance walkthrough',
        file: 'manual checklist',
        severity: 'medium',
        message: 'Some rejection reasons require reviewer judgment and runtime behavior verification.',
        suggestion: 'Perform final manual review: content quality, metadata truthfulness, and UX consistency.',
        checkType: RuleCheckType.manualCheck,
      ),
    ];
  }
}
