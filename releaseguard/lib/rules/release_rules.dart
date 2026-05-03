class ReleaseRule {
  final String id;
  final String title;
  final String category;
  final String store;
  final String severity;
  final List<String> patterns;
  final String message;
  final String suggestion;

  const ReleaseRule({
    required this.id,
    required this.title,
    required this.category,
    required this.store,
    required this.severity,
    required this.patterns,
    required this.message,
    required this.suggestion,
  });
}

const releaseRules = [
  ReleaseRule(
    id: 'RG001',
    title: 'Disabled button detected',
    category: 'Functionality',
    store: 'App Store / Google Play',
    severity: 'high',
    patterns: ['onPressed: null', 'onTap: null'],
    message: 'Button or tap action is disabled.',
    suggestion: 'Add real action logic or remove the unused button.',
  ),
  ReleaseRule(
    id: 'RG002',
    title: 'Empty button action detected',
    category: 'Functionality',
    store: 'App Store / Google Play',
    severity: 'high',
    patterns: ['onPressed', 'onTap'],
    message: 'Button is clickable but has no meaningful action.',
    suggestion: 'Add meaningful action logic for button callbacks.',
  ),
  ReleaseRule(
    id: 'RG003',
    title: 'Placeholder text detected',
    category: 'App Completeness',
    store: 'App Store / Google Play',
    severity: 'medium',
    patterns: ['Lorem ipsum', 'Coming soon', 'TODO', 'Beta', 'Alpha', 'Demo'],
    message: 'Unfinished placeholder or test text found.',
    suggestion: 'Remove placeholder text before release.',
  ),
  ReleaseRule(
    id: 'RG004',
    title: 'Debug code detected',
    category: 'Release Readiness',
    store: 'App Store / Google Play',
    severity: 'low',
    patterns: ['print(', 'debugPrint(', 'log('],
    message: 'Debug logging found in production code.',
    suggestion: 'Remove debug logs or guard them with debug-only checks.',
  ),
  ReleaseRule(
    id: 'RG005',
    title: 'Sensitive Android permission detected',
    category: 'Privacy / Permissions',
    store: 'Google Play',
    severity: 'high',
    patterns: [
      'android.permission.CAMERA',
      'android.permission.RECORD_AUDIO',
      'android.permission.ACCESS_FINE_LOCATION',
      'android.permission.ACCESS_BACKGROUND_LOCATION',
      'android.permission.READ_CONTACTS',
      'android.permission.READ_SMS',
      'android.permission.CALL_PHONE',
      'android.permission.MANAGE_EXTERNAL_STORAGE',
    ],
    message: 'Sensitive permission found.',
    suggestion: 'Make sure this permission is necessary and clearly explained.',
  ),
  ReleaseRule(
    id: 'RG008',
    title: 'Possible external payment reference',
    category: 'Payments',
    store: 'App Store / Google Play',
    severity: 'high',
    patterns: ['stripe', 'paypal', 'payme'],
    message: 'External payment provider reference detected.',
    suggestion: 'For digital goods, use Apple IAP or Google Play Billing.',
  ),
  ReleaseRule(
    id: 'RG009',
    title: 'Broken or unfinished URL placeholder',
    category: 'Metadata / Support',
    store: 'App Store / Google Play',
    severity: 'medium',
    patterns: [
      'example.com',
      'localhost',
      '127.0.0.1',
      'yourdomain.com',
      'privacy-policy',
      'support-url',
    ],
    message: 'Placeholder or development URL found.',
    suggestion: 'Use real working privacy/support URLs.',
  ),
  ReleaseRule(
    id: 'RG010',
    title: 'Hardcoded localhost API',
    category: 'Functionality',
    store: 'App Store / Google Play',
    severity: 'critical',
    patterns: ['http://localhost', 'http://127.0.0.1', 'http://10.0.2.2'],
    message: 'Local development API URL found.',
    suggestion: 'Replace with production API endpoint before release.',
  ),
];

ReleaseRule? findRuleById(String id) {
  for (final rule in releaseRules) {
    if (rule.id == id) {
      return rule;
    }
  }
  return null;
}
