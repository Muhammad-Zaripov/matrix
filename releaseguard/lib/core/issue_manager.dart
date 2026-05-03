import '../models/issue.dart';
import '../models/rule_check_type.dart';

class IssueManager {
  final List<Issue> _issues = <Issue>[];
  final Set<String> _seen = <String>{};

  void add(Issue issue) {
    final key = '${issue.id}|${issue.file}|${issue.line ?? 0}|${issue.message}|${issue.checkType.name}';
    if (_seen.add(key)) {
      _issues.add(issue);
    }
  }

  void addAll(Iterable<Issue> issues) {
    for (final issue in issues) {
      add(issue);
    }
  }

  List<Issue> getSortedIssues() {
    final sorted = List<Issue>.from(_issues);
    sorted.sort((a, b) {
      final severityCompare = _severityRank(a.severity).compareTo(_severityRank(b.severity));
      if (severityCompare != 0) {
        return severityCompare;
      }
      final fileCompare = a.file.compareTo(b.file);
      if (fileCompare != 0) {
        return fileCompare;
      }
      return (a.line ?? 0).compareTo(b.line ?? 0);
    });
    return sorted;
  }

  Map<String, int> summaryBySeverity() {
    final summary = <String, int>{'critical': 0, 'high': 0, 'medium': 0, 'low': 0};
    for (final issue in _issues) {
      final severity = issue.severity.toLowerCase();
      summary[severity] = (summary[severity] ?? 0) + 1;
    }
    return summary;
  }

  Map<String, int> summaryByCheckType() {
    final summary = <String, int>{'AUTO_CHECK': 0, 'SEMI_AUTO_CHECK': 0, 'MANUAL_CHECK': 0};
    for (final issue in _issues) {
      final label = _checkTypeLabel(issue.checkType);
      summary[label] = (summary[label] ?? 0) + 1;
    }
    return summary;
  }

  String appStoreRisk() => _storeRisk(store: 'App Store');

  String googlePlayRisk() => _storeRisk(store: 'Google Play');

  int get total => _issues.length;

  int _severityRank(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return 0;
      case 'high':
        return 1;
      case 'medium':
        return 2;
      case 'low':
        return 3;
      default:
        return 4;
    }
  }

  String _storeRisk({required String store}) {
    var score = 0;
    for (final issue in _issues) {
      if (!_storeMatches(issue.store, store)) {
        continue;
      }
      score += _scoreForSeverity(issue.severity);
      if (issue.checkType == RuleCheckType.autoCheck) {
        score += 1;
      }
    }

    if (score >= 20) {
      return 'high';
    }
    if (score >= 9) {
      return 'medium';
    }
    return 'low';
  }

  bool _storeMatches(String issueStore, String targetStore) {
    if (issueStore == targetStore) {
      return true;
    }
    return issueStore.contains('App Store / Google Play');
  }

  int _scoreForSeverity(String severity) {
    switch (severity.toLowerCase()) {
      case 'critical':
        return 8;
      case 'high':
        return 5;
      case 'medium':
        return 3;
      case 'low':
        return 1;
      default:
        return 0;
    }
  }

  String _checkTypeLabel(RuleCheckType type) {
    switch (type) {
      case RuleCheckType.autoCheck:
        return 'AUTO_CHECK';
      case RuleCheckType.semiAutoCheck:
        return 'SEMI_AUTO_CHECK';
      case RuleCheckType.manualCheck:
        return 'MANUAL_CHECK';
    }
  }
}
