import 'dart:io';

import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class PubspecScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final path = context.absolutePath('pubspec.yaml');
    final text = context.contentByRelative('pubspec.yaml');
    if (text == null || text.isEmpty) {
      return issues;
    }

    final lower = text.toLowerCase();

    final assetRefs = RegExp(r'^\s*-\s*(assets/[^\s#]+)', multiLine: true)
        .allMatches(text)
        .map((m) => m.group(1)!)
        .toSet();

    if (assetRefs.isNotEmpty && !Directory(context.absolutePath('assets')).existsSync()) {
      issues.add(Issue(
        id: 'PUB001',
        title: 'assets/ folder missing',
        file: path,
        severity: 'medium',
        message: 'pubspec references assets but assets/ folder does not exist.',
        suggestion: 'Create assets/ or remove stale asset references.',
        checkType: RuleCheckType.autoCheck,
      ));
    }

    for (final asset in assetRefs) {
      final assetPath = context.absolutePath(asset);
      if (!File(assetPath).existsSync() && !Directory(assetPath).existsSync()) {
        issues.add(Issue(
          id: 'PUB002',
          title: 'Missing asset referenced in pubspec',
          file: path,
          severity: 'medium',
          message: 'Asset reference not found: $asset',
          suggestion: 'Fix or remove missing asset entry.',
          checkType: RuleCheckType.autoCheck,
        ));
      }
    }

    if (!RegExp(r'^version:\s*\d+\.\d+\.\d+\+\d+', multiLine: true).hasMatch(text)) {
      issues.add(Issue(
        id: 'PUB003',
        title: 'Version/build number may be incomplete',
        file: path,
        severity: 'medium',
        message: 'pubspec version does not look like x.y.z+build.',
        suggestion: 'Set an explicit release version and build number.',
        checkType: RuleCheckType.autoCheck,
      ));
    }

    if (RegExp(r'^name:\s*(myapp|flutter_app|test|demo|sample)', multiLine: true, caseSensitive: false)
        .hasMatch(text)) {
      issues.add(Issue(
        id: 'PUB004',
        title: 'App package name looks placeholder-like',
        file: path,
        severity: 'medium',
        message: 'pubspec name appears to be test/demo/placeholder.',
        suggestion: 'Use a production-grade package/app identifier.',
        checkType: RuleCheckType.autoCheck,
      ));
    }

    if (lower.contains('webview_flutter')) {
      context.addSignal('ui', 'webview_used');
      issues.add(Issue(
        id: 'PUB005',
        title: 'webview_flutter dependency detected',
        file: path,
        severity: 'low',
        message: 'WebView dependency may require extra review of native value.',
        suggestion: 'Ensure app is not only a thin wrapper around a website.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    if ((lower.contains('stripe') || lower.contains('paypal') || lower.contains('payme')) && !lower.contains('in_app_purchase')) {
      issues.add(Issue(
        id: 'PUB006',
        title: 'External payment deps without in_app_purchase',
        file: path,
        severity: 'high',
        message: 'External payment SDK indicators found, but in_app_purchase not detected.',
        suggestion: 'Confirm billing compliance for digital goods.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    if (lower.contains('google_mobile_ads') || lower.contains('admob')) {
      issues.add(Issue(
        id: 'PUB007',
        title: 'Ads dependency detected',
        file: path,
        severity: 'medium',
        message: 'Ads SDK usage usually requires policy and disclosure checks.',
        suggestion: 'Complete ad policy checklist and age/content targeting controls.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    if (lower.contains('firebase_ai') || lower.contains('openai') || lower.contains('gemini')) {
      context.addSignal('ai', 'dependency_detected');
    }

    return issues;
  }
}
