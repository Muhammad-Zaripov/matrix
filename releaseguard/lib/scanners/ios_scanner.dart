import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class IosScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final path = context.absolutePath('ios/Runner/Info.plist');
    final plist = context.contentByRelative('ios/Runner/Info.plist');
    if (plist == null || plist.isEmpty) {
      return issues;
    }

    const requiredPrivacyKeys = <String>[
      'NSCameraUsageDescription',
      'NSMicrophoneUsageDescription',
      'NSLocationWhenInUseUsageDescription',
      'NSPhotoLibraryUsageDescription',
    ];

    for (final key in requiredPrivacyKeys) {
      if (plist.contains(key) && _isEmptyPurposeString(plist, key)) {
        issues.add(Issue(
          id: 'IOS001',
          title: 'Empty iOS privacy purpose string',
          file: path,
          severity: 'high',
          message: '$key appears present with empty/placeholder description.',
          suggestion: 'Provide clear user-facing reason for permission usage.',
          checkType: RuleCheckType.autoCheck,
          store: 'App Store',
        ));
      }
    }

    if (plist.contains('NSAppTransportSecurity') && plist.contains('NSAllowsArbitraryLoads') && plist.contains('<true/>')) {
      issues.add(Issue(
        id: 'IOS002',
        title: 'ATS arbitrary loads enabled',
        file: path,
        severity: 'high',
        message: 'NSAllowsArbitraryLoads=true weakens App Transport Security.',
        suggestion: 'Prefer domain-specific ATS exceptions and HTTPS.',
        checkType: RuleCheckType.autoCheck,
        store: 'App Store',
      ));
    }

    if (plist.contains('UIBackgroundModes')) {
      issues.add(Issue(
        id: 'IOS003',
        title: 'iOS background modes enabled',
        file: path,
        severity: 'medium',
        message: 'Background modes are enabled and may trigger extra review scrutiny.',
        suggestion: 'Ensure declared modes map to real user-facing behavior.',
        checkType: RuleCheckType.semiAutoCheck,
        store: 'App Store',
      ));
    }

    if (context.hasSignal('auth', 'third_party_sign_in') && !plist.contains('com.apple.developer.applesignin')) {
      issues.add(Issue(
        id: 'IOS004',
        title: 'Third-party sign-in detected without Apple sign-in signal',
        file: path,
        severity: 'high',
        message: 'Google/Facebook style sign-in usage detected in code.',
        suggestion: 'Verify Sign in with Apple requirement applicability and implementation.',
        checkType: RuleCheckType.semiAutoCheck,
        store: 'App Store',
      ));
    }

    if ((plist.contains('FaceID') || plist.contains('LAContext')) && !plist.contains('NSFaceIDUsageDescription')) {
      issues.add(Issue(
        id: 'IOS005',
        title: 'Face ID usage description may be missing',
        file: path,
        severity: 'high',
        message: 'Face ID related signal detected without NSFaceIDUsageDescription.',
        suggestion: 'Add NSFaceIDUsageDescription with a clear purpose string.',
        checkType: RuleCheckType.semiAutoCheck,
        store: 'App Store',
      ));
    }

    if (_hasTrackingDeps(context) && !plist.contains('NSUserTrackingUsageDescription')) {
      issues.add(Issue(
        id: 'IOS006',
        title: 'Tracking-related dependency without ATT usage string',
        file: path,
        severity: 'high',
        message: 'Tracking/ads dependency found but NSUserTrackingUsageDescription missing.',
        suggestion: 'Add ATT disclosure string and validate ATT flow.',
        checkType: RuleCheckType.semiAutoCheck,
        store: 'App Store',
      ));
    }

    if (RegExp(r'CFBundleDisplayName</key>\s*<string>\s*(demo|test|sample)', caseSensitive: false)
        .hasMatch(plist)) {
      issues.add(Issue(
        id: 'IOS007',
        title: 'Bundle display name looks like placeholder',
        file: path,
        severity: 'medium',
        message: 'CFBundleDisplayName appears to use demo/test placeholder text.',
        suggestion: 'Replace with production app name.',
        checkType: RuleCheckType.autoCheck,
        store: 'App Store',
      ));
    }

    return issues;
  }

  bool _isEmptyPurposeString(String plist, String key) {
    final re = RegExp('<key>$key</key>\\s*<string>(.*?)</string>', dotAll: true);
    final match = re.firstMatch(plist);
    if (match == null) {
      return true;
    }
    final value = (match.group(1) ?? '').trim().toLowerCase();
    return value.isEmpty || value == 'todo' || value == 'tbd' || value == 'placeholder';
  }

  bool _hasTrackingDeps(ScanContext context) {
    final pubspec =
        context.contentByRelative('pubspec.yaml')?.toLowerCase() ?? '';
    return pubspec.contains('google_mobile_ads') ||
        pubspec.contains('facebook_audience_network') ||
        pubspec.contains('appsflyer') ||
        pubspec.contains('firebase_analytics');
  }
}
