import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class ConfigScanner implements Scanner {
  static const _requiredKeys = <String>[
    'privacyPolicyUrl',
    'supportUrl',
    'demoAccount',
    'testedOnRealDevice',
    'screenshotsReady',
    'contentRatingDone',
    'appReviewNotes',
    'dataSafetyCompleted',
    'privacyNutritionLabelsCompleted',
    'usesAI',
    'aiDisclosureProvided',
    'usesUserGeneratedContent',
    'moderationProvided',
    'usesSubscriptions',
    'restorePurchasesImplemented',
    'usesDigitalGoods',
    'usesThirdPartyPayments',
  ];

  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final file = context.absolutePath('releaseguard.yaml');
    final text = context.contentByRelative('releaseguard.yaml');

    if (text == null || text.trim().isEmpty) {
      issues.add(Issue(
        id: 'CFG000',
        title: 'releaseguard.yaml missing',
        file: file,
        severity: 'high',
        message: 'Release metadata config file is missing.',
        suggestion: 'Create releaseguard.yaml with required review checklist fields.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
      return issues;
    }

    final kv = _parseYamlLike(text);

    final missingKeys = <String>[];
    for (final key in _requiredKeys) {
      if (!kv.containsKey(key) || (kv[key] ?? '').isEmpty) {
        missingKeys.add(key);
      }
    }

    if (missingKeys.isNotEmpty) {
      issues.add(Issue(
        id: 'CFG001',
        title: 'Missing release config fields',
        file: file,
        severity: 'medium',
        message: 'Missing required keys: ${missingKeys.join(', ')}',
        suggestion: 'Add the missing keys to releaseguard.yaml.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    if (kv['usesAI'] == 'true' && kv['aiDisclosureProvided'] != 'true') {
      issues.add(Issue(
        id: 'CFG002',
        title: 'AI usage without disclosure flag',
        file: file,
        severity: 'high',
        message: 'usesAI is true but aiDisclosureProvided is not true.',
        suggestion: 'Add clear AI disclosure and set aiDisclosureProvided: true.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    if (kv['usesDigitalGoods'] == 'true' && kv['restorePurchasesImplemented'] != 'true') {
      issues.add(Issue(
        id: 'CFG003',
        title: 'Digital goods without restore purchases',
        file: file,
        severity: 'high',
        message: 'usesDigitalGoods is true but restorePurchasesImplemented is not true.',
        suggestion: 'Implement and verify restore purchases flow.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    return issues;
  }

  Map<String, String> _parseYamlLike(String content) {
    final result = <String, String>{};
    for (final raw in content.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#') || !line.contains(':')) {
        continue;
      }
      final idx = line.indexOf(':');
      final key = line.substring(0, idx).trim();
      final value = line.substring(idx + 1).trim().replaceAll('"', '').replaceAll("'", '');
      result[key] = value;
    }
    return result;
  }
}
