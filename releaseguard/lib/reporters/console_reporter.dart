import '../models/issue.dart';
import 'dart:io';

class ConsoleReporter {
  void printIssues(List<Issue> issues) {
    if (issues.isEmpty) {
      print('\nNo release risks found.');
      return;
    }

    final byFile = <String, List<Issue>>{};
    for (final issue in issues) {
      byFile.putIfAbsent(issue.file, () => <Issue>[]).add(issue);
    }

    for (final entry in byFile.entries) {
      print('\n================================');
      print('File: ${entry.key}');
      print('================================');

      for (final issue in entry.value) {
        final plainLocation = formatPlainLocation(issue.file, issue.line);
        print('\n🚨 ${issue.severityLabel}: ${issue.title}');
        print('Rule: ${issue.id}');
        print('CheckType: ${issue.checkTypeLabel}');
        print('Store: ${issue.store}');
        print('📄 ${formatLocation(issue.file, issue.line)}');
        // VS Code / JetBrains-friendly problem matcher line.
        print(
          '$plainLocation: ${issue.title}',
        );
        print('Reason: ${issue.message}');
        print('Suggestion: ${issue.suggestion}');
      }
    }
  }

  String formatLocation(String file, int? line) {
    final path = File(file).absolute.path;
    if (line != null) {
      return 'vscode://file/$path:$line:1';
    }
    return 'vscode://file/$path';
  }

  String formatPlainLocation(String file, int? line) {
    final path = File(file).absolute.path;
    if (line != null) {
      return '$path:$line:1';
    }
    return path;
  }

  void printSummary({
    required int total,
    required Map<String, int> summaryBySeverity,
    required Map<String, int> summaryByCheckType,
    required String appStoreRisk,
    required String googlePlayRisk,
  }) {
    print('\n================================');
    print('ReleaseGuard Summary');
    print('================================');
    print('Total Issues: $total');
    print('Critical: ${summaryBySeverity['critical'] ?? 0}');
    print('High: ${summaryBySeverity['high'] ?? 0}');
    print('Medium: ${summaryBySeverity['medium'] ?? 0}');
    print('Low: ${summaryBySeverity['low'] ?? 0}');
    print('\nBy Check Type:');
    print('AUTO_CHECK: ${summaryByCheckType['AUTO_CHECK'] ?? 0}');
    print('SEMI_AUTO_CHECK: ${summaryByCheckType['SEMI_AUTO_CHECK'] ?? 0}');
    print('MANUAL_CHECK: ${summaryByCheckType['MANUAL_CHECK'] ?? 0}');
    print('\nStore Risk Score:');
    print('App Store Risk: $appStoreRisk');
    print('Google Play Risk: $googlePlayRisk');
  }
}
