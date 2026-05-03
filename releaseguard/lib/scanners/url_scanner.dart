import 'dart:io';

import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class UrlScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final re =
        RegExp(r'''https?://[^\s"'<>)]+''', caseSensitive: false);
    final reported = <String>{};

    for (final path in context.files.keys) {
      if (!_isSourceOrConfigFile(path)) {
        continue;
      }

      final content = context.files[path] ?? '';
      final lines = content.split('\n');
      for (var i = 0; i < lines.length; i++) {
        final lineNumber = i + 1;
        final line = lines[i];

        for (final m in re.allMatches(line)) {
          final url = m.group(0)!;
          if (_isIgnoredFrameworkUrl(url)) {
            continue;
          }
          context.detectedUrls.add(url);

          if (url.contains('localhost') ||
              url.contains('127.0.0.1') ||
              url.contains('example.com') ||
              url.contains('yourdomain.com')) {
            final key = 'URL001|$path|$lineNumber|$url';
            if (reported.add(key)) {
              issues.add(Issue(
                id: 'URL001',
                title: 'Placeholder/development URL detected',
                file: path,
                line: lineNumber,
                severity: 'high',
                message: 'Found URL: $url',
                suggestion: 'Replace with production URLs before release.',
                checkType: RuleCheckType.autoCheck,
              ));
            }
          }

          if (url.startsWith('http://')) {
            final key = 'URL002|$path|$lineNumber|$url';
            if (reported.add(key)) {
              issues.add(Issue(
                id: 'URL002',
                title: 'Non-HTTPS URL detected',
                file: path,
                line: lineNumber,
                severity: 'high',
                message: 'Insecure URL detected: $url',
                suggestion: 'Use HTTPS endpoints.',
                checkType: RuleCheckType.autoCheck,
              ));
            }
          }
        }
      }
    }

    if (_networkEnabled()) {
      issues.add(Issue(
        id: 'URL003',
        title: 'Network URL verification enabled',
        file: 'releaseguard runtime',
        severity: 'low',
        message: 'Network HEAD probing mode requested; implement endpoint reachability checks if needed.',
        suggestion: 'Keep static checks as default for deterministic CI scans.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    return issues;
  }

  bool _networkEnabled() {
    final raw = Platform.environment['RELEASEGUARD_NETWORK_CHECK'] ?? 'false';
    return raw.toLowerCase() == 'true' || raw == '1';
  }

  bool _isSourceOrConfigFile(String path) {
    return path.endsWith('.dart') ||
        path.endsWith('.yaml') ||
        path.endsWith('.yml') ||
        path.endsWith('.plist');
  }

  bool _isIgnoredFrameworkUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('schemas.android.com') ||
        lower.contains('apple.com/dtds') ||
        lower == 'http://www.apple.com/dtds/propertylist-1.0.dtd' ||
        lower == 'http://schemas.android.com/apk/res/android';
  }
}
