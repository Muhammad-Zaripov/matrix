import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class DartFileScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];

    for (final path in context.dartFiles) {
      final content = context.content(path) ?? '';
      final lines = content.split('\n');
      final reported = <String>{};

      for (var i = 0; i < lines.length; i++) {
        final lineNumber = i + 1;
        final rawLine = lines[i];
        final line = _stripInlineComment(rawLine).trim();
        if (line.isEmpty) {
          continue;
        }

        _emitIf(
          issues,
          reported,
          key: 'RG001:$lineNumber',
          condition: line.contains('onPressed: null') || line.contains('onTap: null'),
          issue: Issue(
            id: 'RG001',
            title: 'Disabled button detected',
            file: path,
            line: lineNumber,
            severity: 'high',
            message: 'Button or tap action is disabled.',
            suggestion: 'Add action logic or remove disabled UI element.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        _emitIf(
          issues,
          reported,
          key: 'RG002:$lineNumber',
          condition: _isEmptyOrUselessCallback(line),
          issue: Issue(
            id: 'RG002',
            title: 'Empty or useless callback detected',
            file: path,
            line: lineNumber,
            severity: 'high',
            message: 'Callback is empty or only contains debug/todo operations.',
            suggestion: 'Implement meaningful user-visible behavior in callbacks.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        _emitIf(
          issues,
          reported,
          key: 'RG003:$lineNumber',
          condition: _hasWholeWord(line, const ['lorem ipsum', 'coming soon', 'beta', 'alpha', 'demo', 'test']),
          issue: Issue(
            id: 'RG003',
            title: 'Placeholder or pre-release label detected',
            file: path,
            line: lineNumber,
            severity: 'medium',
            message: 'Potential placeholder/pre-release text found in code.',
            suggestion: 'Remove test/demo labels and placeholder copy before release.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        _emitIf(
          issues,
          reported,
          key: 'RG004:$lineNumber',
          condition: line.contains('print(') || line.contains('debugPrint(') || line.contains('log('),
          issue: Issue(
            id: 'RG004',
            title: 'Debug logging detected',
            file: path,
            line: lineNumber,
            severity: 'low',
            message: 'Debug log code present in app sources.',
            suggestion: 'Guard or remove logs for release build quality.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        _emitIf(
          issues,
          reported,
          key: 'RG011:$lineNumber',
          condition: line.contains('TODO') || line.contains('FIXME'),
          issue: Issue(
            id: 'RG011',
            title: 'TODO/FIXME marker detected',
            file: path,
            line: lineNumber,
            severity: 'low',
            message: 'Unfinished implementation marker found.',
            suggestion: 'Resolve TODO/FIXME items before submission.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        final urls = _extractUrls(line);
        for (final url in urls) {
          context.detectedUrls.add(url);
          context.addSignal('network', 'url_used');

          if (url.startsWith('http://')) {
            issues.add(Issue(
              id: 'RG012',
              title: 'Non-HTTPS URL detected',
              file: path,
              line: lineNumber,
              severity: 'high',
              message: 'Insecure HTTP URL found: $url',
              suggestion: 'Use HTTPS endpoints for production network traffic.',
              checkType: RuleCheckType.autoCheck,
            ));
          }

          if (url.contains('localhost') || url.contains('127.0.0.1') || url.contains('10.0.2.2')) {
            issues.add(Issue(
              id: 'RG010',
              title: 'Localhost API detected',
              file: path,
              line: lineNumber,
              severity: 'critical',
              message: 'Local development URL found: $url',
              suggestion: 'Replace localhost IP/host with production endpoint.',
              checkType: RuleCheckType.autoCheck,
            ));
          }
        }

        _emitIf(
          issues,
          reported,
          key: 'RG013:$lineNumber',
          condition: RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}\b').hasMatch(line),
          issue: Issue(
            id: 'RG013',
            title: 'Hardcoded IP address detected',
            file: path,
            line: lineNumber,
            severity: 'medium',
            message: 'Hardcoded IP may cause review or reliability risk.',
            suggestion: 'Move endpoints to secure config and use stable domains.',
            checkType: RuleCheckType.autoCheck,
          ),
        );

        final paymentPattern = RegExp(r'\b(stripe|paypal|payme)\b', caseSensitive: false);
        if (paymentPattern.hasMatch(line) &&
            RegExp(r'(import\s+|https?://|payment|checkout|billing|invoice|charge)', caseSensitive: false)
                .hasMatch(line)) {
          context.addSignal('payment', 'third_party_payment');
          issues.add(Issue(
            id: 'RG008',
            title: 'External payment keyword detected',
            file: path,
            line: lineNumber,
            severity: 'high',
            message: 'Third-party payment provider reference found in payment context.',
            suggestion: 'Validate policy compliance for digital goods billing.',
            checkType: RuleCheckType.semiAutoCheck,
          ));
        }

        if (RegExp(r'\b(test@example\.com|password123|dummy|fake|sample|mock)\b', caseSensitive: false)
            .hasMatch(line)) {
          issues.add(Issue(
            id: 'RG014',
            title: 'Fake/test credential marker detected',
            file: path,
            line: lineNumber,
            severity: 'medium',
            message: 'Potential demo/test credentials found.',
            suggestion: 'Remove test credentials or protect them behind dev-only paths.',
            checkType: RuleCheckType.autoCheck,
          ));
        }

        if (RegExp(r'\bWebView\b|webview_flutter', caseSensitive: false).hasMatch(line)) {
          context.addSignal('ui', 'webview_used');
        }

        if (RegExp(r'\b(remoteConfig|reviewBypass|skipReview|forceApprove)\b', caseSensitive: false)
            .hasMatch(line)) {
          issues.add(Issue(
            id: 'RG015',
            title: 'Review bypass keyword detected',
            file: path,
            line: lineNumber,
            severity: 'high',
            message: 'Remote-config or bypass-style keyword found.',
            suggestion: 'Ensure no hidden behavior can bypass review constraints.',
            checkType: RuleCheckType.semiAutoCheck,
          ));
        }

        if (RegExp(r'google_sign_in|facebook_auth|sign in with google|facebook login', caseSensitive: false)
            .hasMatch(line)) {
          context.addSignal('auth', 'third_party_sign_in');
        }
      }
    }

    if (context.hasSignal('ui', 'webview_used')) {
      issues.add(Issue(
        id: 'RG016',
        title: 'Possible thin-wrapper app pattern',
        file: context.absolutePath('lib'),
        severity: 'medium',
        message: 'WebView usage detected. Pure thin-wrapper apps can be rejected.',
        suggestion: 'Ensure the app provides meaningful native value beyond web content shell.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    return issues;
  }

  void _emitIf(
    List<Issue> issues,
    Set<String> reported, {
    required String key,
    required bool condition,
    required Issue issue,
  }) {
    if (!condition || !reported.add(key)) {
      return;
    }
    issues.add(issue);
  }

  String _stripInlineComment(String line) {
    var inSingle = false;
    var inDouble = false;
    for (var i = 0; i < line.length - 1; i++) {
      final c = line[i];
      final n = line[i + 1];
      if (c == "'" && !inDouble) {
        inSingle = !inSingle;
      } else if (c == '"' && !inSingle) {
        inDouble = !inDouble;
      }
      if (!inSingle && !inDouble && c == '/' && n == '/') {
        return line.substring(0, i);
      }
    }
    return line;
  }

  bool _isEmptyOrUselessCallback(String line) {
    final match = RegExp(r'on(Pressed|Tap)\s*:\s*\(\)\s*\{(.*)\}').firstMatch(line);
    if (match == null) {
      return false;
    }
    final body = (match.group(2) ?? '').trim();
    if (body.isEmpty) {
      return true;
    }
    final statements = body.split(';').map((e) => e.trim()).where((e) => e.isNotEmpty);
    return statements.every((s) =>
        s.startsWith('print(') || s.startsWith('debugPrint(') || s.contains('TODO') || s.contains('FIXME'));
  }

  bool _hasWholeWord(String line, List<String> patterns) {
    final lower = line.toLowerCase();
    for (final p in patterns) {
      final re = RegExp('\\b${RegExp.escape(p.toLowerCase())}\\b');
      if (re.hasMatch(lower)) {
        return true;
      }
    }
    return false;
  }

  Set<String> _extractUrls(String line) {
    final urls = <String>{};
    final re =
        RegExp(r'''https?://[^\s"')]+''', caseSensitive: false);
    for (final m in re.allMatches(line)) {
      urls.add(m.group(0)!);
    }
    return urls;
  }
}
