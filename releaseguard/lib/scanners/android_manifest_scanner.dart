import '../core/scan_context.dart';
import '../models/issue.dart';
import '../models/rule_check_type.dart';
import 'scanner.dart';

class AndroidManifestScanner implements Scanner {
  @override
  List<Issue> scan(ScanContext context) {
    final issues = <Issue>[];
    final manifestPath = context.absolutePath(
      'android/app/src/main/AndroidManifest.xml',
    );
    final manifest = context.contentByRelative(
      'android/app/src/main/AndroidManifest.xml',
    );
    if (manifest == null || manifest.isEmpty) {
      return issues;
    }

    final sensitivePermissions = <String, List<String>>{
      'android.permission.CAMERA': ['camera', 'imagepicker'],
      'android.permission.RECORD_AUDIO': ['audio', 'record', 'microphone'],
      'android.permission.ACCESS_FINE_LOCATION': ['location', 'geolocator'],
      'android.permission.ACCESS_BACKGROUND_LOCATION': ['background location', 'geofence'],
      'android.permission.READ_CONTACTS': ['contacts'],
      'android.permission.READ_SMS': ['sms'],
      'android.permission.READ_CALL_LOG': ['call log'],
      'android.permission.CALL_PHONE': ['phone', 'tel:'],
    };

    final dartIndex = context.dartFiles.map((f) => context.content(f) ?? '').join('\n').toLowerCase();
    final lines = manifest.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineNumber = i + 1;

      for (final entry in sensitivePermissions.entries) {
        final permission = entry.key;
        if (!line.contains(permission)) {
          continue;
        }

        final used = entry.value.any((token) => dartIndex.contains(token));
        final isBackgroundLocation = permission == 'android.permission.ACCESS_BACKGROUND_LOCATION';
        final isSensitiveGroup = permission.contains('SMS') || permission.contains('CALL_LOG') || permission.contains('CONTACTS');

        issues.add(Issue(
          id: 'AND001',
          title: 'Sensitive Android permission declared',
          file: manifestPath,
          line: lineNumber,
          severity: used ? 'high' : 'medium',
          message: used
              ? 'Permission $permission declared with related code usage.'
              : 'Permission $permission declared but no clear related Dart usage found.',
          suggestion: used
              ? 'Ensure policy disclosure and runtime rationale are complete.'
              : 'Remove permission if unused or implement explicit in-app justification.',
          checkType: used ? RuleCheckType.semiAutoCheck : RuleCheckType.autoCheck,
          store: 'Google Play',
        ));

        if (isBackgroundLocation) {
          issues.add(Issue(
            id: 'AND002',
            title: 'Background location permission detected',
            file: manifestPath,
            line: lineNumber,
            severity: 'high',
            message: 'Background location is highly scrutinized by Google Play review.',
            suggestion: 'Provide strong user value explanation and minimize background access.',
            checkType: RuleCheckType.semiAutoCheck,
            store: 'Google Play',
          ));
        }

        if (isSensitiveGroup) {
          issues.add(Issue(
            id: 'AND003',
            title: 'High-risk contacts/SMS/call-log permission',
            file: manifestPath,
            line: lineNumber,
            severity: 'high',
            message: 'Permission group requires strict policy alignment and declared core use case.',
            suggestion: 'Validate policy eligibility and remove if not essential.',
            checkType: RuleCheckType.semiAutoCheck,
            store: 'Google Play',
          ));
        }
      }

      if (line.contains('android:usesCleartextTraffic="true"')) {
        issues.add(Issue(
          id: 'AND004',
          title: 'Cleartext traffic enabled',
          file: manifestPath,
          line: lineNumber,
          severity: 'high',
          message: 'android:usesCleartextTraffic is enabled.',
          suggestion: 'Disable cleartext traffic and use HTTPS only.',
          checkType: RuleCheckType.autoCheck,
          store: 'Google Play',
        ));
      }

      if (RegExp(r'android:exported="true"').hasMatch(line)) {
        final hasPermissionGuard = line.contains('android:permission=');
        if (!hasPermissionGuard) {
          issues.add(Issue(
            id: 'AND005',
            title: 'Exported component without permission guard',
            file: manifestPath,
            line: lineNumber,
            severity: 'medium',
            message: 'Exported component detected without explicit permission in same tag line.',
            suggestion: 'Review exported components and restrict access where possible.',
            checkType: RuleCheckType.semiAutoCheck,
            store: 'Google Play',
          ));
        }
      }
    }

    if (context.hasAnySignal('network') && !manifest.contains('android.permission.INTERNET')) {
      issues.add(Issue(
        id: 'AND006',
        title: 'INTERNET permission may be missing',
        file: manifestPath,
        severity: 'medium',
        message: 'Network/API usage detected in Dart code, but INTERNET permission not found.',
        suggestion: 'Add INTERNET permission if app performs network requests.',
        checkType: RuleCheckType.autoCheck,
        store: 'Google Play',
      ));
    }

    final appGradle = context.contentByRelative('android/app/build.gradle') ??
        context.contentByRelative('android/app/build.gradle.kts') ??
        '';
    final rootGradle = context.contentByRelative('android/build.gradle') ??
        context.contentByRelative('android/build.gradle.kts') ??
        '';
    issues.addAll(
      _scanGradle(appGradle, context.absolutePath('android/app/build.gradle')),
    );
    issues.addAll(
      _scanGradle(rootGradle, context.absolutePath('android/build.gradle')),
    );

    return issues;
  }

  List<Issue> _scanGradle(String text, String file) {
    if (text.isEmpty) {
      return const <Issue>[];
    }

    final issues = <Issue>[];

    final targetSdkMatch = RegExp(r'targetSdk(?:Version)?\s*[= ]\s*(\d+)').firstMatch(text);
    if (targetSdkMatch != null) {
      final targetSdk = int.tryParse(targetSdkMatch.group(1) ?? '0') ?? 0;
      if (targetSdk > 0 && targetSdk < 34) {
        issues.add(Issue(
          id: 'AND007',
          title: 'targetSdkVersion appears outdated',
          file: file,
          severity: 'high',
          message: 'Detected targetSdkVersion $targetSdk, which may be below current Play requirements.',
          suggestion: 'Upgrade targetSdkVersion to latest supported Play requirement.',
          checkType: RuleCheckType.autoCheck,
          store: 'Google Play',
        ));
      }
    }

    final minSdkMatch = RegExp(r'minSdk(?:Version)?\s*[= ]\s*(\d+)').firstMatch(text);
    if (minSdkMatch != null) {
      final minSdk = int.tryParse(minSdkMatch.group(1) ?? '0') ?? 0;
      if (minSdk > 0 && minSdk < 21) {
        issues.add(Issue(
          id: 'AND008',
          title: 'Very old minSdkVersion detected',
          file: file,
          severity: 'low',
          message: 'minSdkVersion $minSdk may increase compatibility and policy risk.',
          suggestion: 'Consider raising minSdkVersion to modern baseline.',
          checkType: RuleCheckType.semiAutoCheck,
          store: 'Google Play',
        ));
      }
    }

    if (text.contains('debuggable true') || text.contains('debuggable = true')) {
      issues.add(Issue(
        id: 'AND009',
        title: 'Debuggable build flag enabled',
        file: file,
        severity: 'critical',
        message: 'Release config appears debuggable.',
        suggestion: 'Ensure release builds are not debuggable.',
        checkType: RuleCheckType.autoCheck,
        store: 'Google Play',
      ));
    }

    if (RegExp(r'com\.android\.tools\.build:gradle:(\d+\.\d+)').hasMatch(text)) {
      final version = RegExp(r'com\.android\.tools\.build:gradle:([\d.]+)').firstMatch(text)?.group(1) ?? '';
      final major = int.tryParse(version.split('.').first) ?? 0;
      if (major > 0 && major < 8) {
        issues.add(Issue(
          id: 'AND010',
          title: 'Old Android Gradle plugin version detected',
          file: file,
          severity: 'medium',
          message: 'AGP version $version appears old.',
          suggestion: 'Upgrade Android Gradle plugin to currently supported release.',
          checkType: RuleCheckType.semiAutoCheck,
          store: 'Google Play',
        ));
      }
    }

    if (text.contains('assembleRelease') && text.contains('apk')) {
      issues.add(Issue(
        id: 'AND011',
        title: 'APK-oriented release hints detected',
        file: file,
        severity: 'low',
        message: 'Build script contains APK-centric release hints.',
        suggestion: 'Verify AAB publishing readiness for Play Console.',
        checkType: RuleCheckType.semiAutoCheck,
        store: 'Google Play',
      ));
    }

    return issues;
  }
}
