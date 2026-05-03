import '../reporters/console_reporter.dart';
import '../scanner/project_scanner.dart';
import '../scanners/android_manifest_scanner.dart';
import '../scanners/asset_scanner.dart';
import '../scanners/config_scanner.dart';
import '../scanners/dart_file_scanner.dart';
import '../scanners/ios_scanner.dart';
import '../scanners/manual_checklist_scanner.dart';
import '../scanners/pubspec_scanner.dart';
import '../scanners/scanner.dart';
import '../scanners/url_scanner.dart';
import 'issue_manager.dart';
import 'scan_context.dart';

class AnalyzerEngine {
  final String projectPath;

  AnalyzerEngine(this.projectPath);

  void run() {
    final projectScanner = ProjectScanner(projectPath);
    final ready = projectScanner.scan();
    if (!ready) {
      return;
    }

    final context = ScanContext(projectPath);
    context.load();

    final issueManager = IssueManager();
    final scanners = <Scanner>[
      DartFileScanner(),
      AndroidManifestScanner(),
      IosScanner(),
      PubspecScanner(),
      AssetScanner(),
      UrlScanner(),
      ConfigScanner(),
      ManualChecklistScanner(),
    ];

    for (final scanner in scanners) {
      issueManager.addAll(scanner.scan(context));
    }

    final reporter = ConsoleReporter();
    reporter.printIssues(issueManager.getSortedIssues());
    reporter.printSummary(
      total: issueManager.total,
      summaryBySeverity: issueManager.summaryBySeverity(),
      summaryByCheckType: issueManager.summaryByCheckType(),
      appStoreRisk: issueManager.appStoreRisk(),
      googlePlayRisk: issueManager.googlePlayRisk(),
    );
  }
}
