import 'dart:io';

import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class AssetScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final files = context.assetFiles;

    for (final path in files) {
      final file = File(path);
      if (!file.existsSync()) {
        continue;
      }

      final stat = file.statSync();
      if (stat.size == 0) {
        issues.add(Issue(
          id: 'AST001',
          title: 'Empty asset file detected',
          file: path,
          severity: 'medium',
          message: 'Asset file is empty.',
          suggestion: 'Replace or remove empty asset file.',
          checkType: RuleCheckType.autoCheck,
        ));
      }

      if (stat.size > 5 * 1024 * 1024) {
        issues.add(Issue(
          id: 'AST002',
          title: 'Oversized asset file',
          file: path,
          severity: 'low',
          message: 'Asset is larger than 5MB and may hurt quality/performance review.',
          suggestion: 'Optimize image/media size.',
          checkType: RuleCheckType.autoCheck,
        ));
      }

      if (RegExp(r'(placeholder|sample|demo|test|lorem)', caseSensitive: false).hasMatch(path)) {
        issues.add(Issue(
          id: 'AST003',
          title: 'Placeholder asset filename detected',
          file: path,
          severity: 'medium',
          message: 'Asset name suggests placeholder/test content.',
          suggestion: 'Verify production-ready asset content.',
          checkType: RuleCheckType.autoCheck,
        ));
      }
    }

    final androidIcon = File(
      context.absolutePath('android/app/src/main/res/mipmap-hdpi/ic_launcher.png'),
    );
    if (androidIcon.existsSync() && androidIcon.statSync().size < 3000) {
      issues.add(Issue(
        id: 'AST004',
        title: 'Launcher icon may be default or low-detail',
        file: androidIcon.absolute.path,
        severity: 'low',
        message: 'Small launcher icon size can indicate default/generated icon risk.',
        suggestion: 'Validate branding icon assets before release.',
        checkType: RuleCheckType.semiAutoCheck,
      ));
    }

    return issues;
  }
}
