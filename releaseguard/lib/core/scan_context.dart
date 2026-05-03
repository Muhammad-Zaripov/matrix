import 'dart:io';

class ScanContext {
  final String projectPath;
  final String projectRootPath;
  final Map<String, String> files = <String, String>{};
  final Map<String, Set<String>> signals = <String, Set<String>>{};
  final Set<String> detectedUrls = <String>{};
  final Set<String> _excludedPrefixes = <String>{
    'releaseguard/',
    'build/',
    '.dart_tool/',
    '.git/',
    '.idea/',
    'ios/Pods/',
    'android/.gradle/',
  };

  ScanContext(this.projectPath)
      : projectRootPath = _normalizeRootPath(
          Directory(projectPath).absolute.uri.normalizePath().toFilePath(),
        );

  void load() {
    _loadFileByRelative('releaseguard.yaml');
    _loadExcludeConfigFromReleaseguardYaml();

    final directFiles = <String>{
      'android/app/src/main/AndroidManifest.xml',
      'android/app/build.gradle',
      'android/app/build.gradle.kts',
      'android/build.gradle',
      'android/build.gradle.kts',
      'ios/Runner/Info.plist',
      'ios/Podfile',
      'pubspec.yaml',
      'releaseguard.yaml',
    };

    final allFiles = Directory(projectRootPath)
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => f.absolute.path.replaceAll('\\', '/'));

    for (final absolutePath in allFiles) {
      final relative = toRelativePath(absolutePath);
      if (relative == null) {
        continue;
      }
      if (isExcluded(absolutePath) && relative != 'releaseguard.yaml') {
        continue;
      }

      final isDart = relative.startsWith('lib/') && relative.endsWith('.dart');
      final isAsset = relative.startsWith('assets/');
      final isDirect = directFiles.contains(relative);
      if (!isDart && !isAsset && !isDirect) {
        continue;
      }

      _loadAbsoluteFile(absolutePath, allowBinary: isAsset);
    }
  }

  List<String> get dartFiles =>
      _filesByPrefixAndExtAbsolute('lib/', '.dart');

  List<String> get assetFiles => _filesByPrefixAbsolute('assets/');

  void addSignal(String group, String value) {
    signals.putIfAbsent(group, () => <String>{}).add(value);
  }

  bool hasSignal(String group, String value) {
    return signals[group]?.contains(value) ?? false;
  }

  bool hasAnySignal(String group) {
    return (signals[group]?.isNotEmpty ?? false);
  }

  String? content(String absolutePath) => files[_normalizePath(absolutePath)];

  String? contentByRelative(String relativePath) {
    final absolute = absolutePath(relativePath);
    return files[absolute];
  }

  bool hasFile(String absolutePath) =>
      files.containsKey(_normalizePath(absolutePath));

  bool isExcluded(String filePath) {
    final normalizedInput = _normalizePath(filePath);
    final relative = _asRelativeIfPossible(normalizedInput);
    final candidate = relative ?? normalizedInput;

    for (final rawPattern in _excludedPrefixes) {
      final pattern = rawPattern.endsWith('/')
          ? rawPattern.substring(0, rawPattern.length - 1)
          : rawPattern;
      final patternSegments =
          pattern.split('/').where((s) => s.isNotEmpty).toList();
      if (patternSegments.isEmpty) {
        continue;
      }
      if (_containsSegmentSequence(candidate, patternSegments)) {
        return true;
      }
    }

    return false;
  }

  List<String> _filesByPrefixAbsolute(String relativePrefix) {
    final result = <String>[];
    for (final key in files.keys) {
      final relative = toRelativePath(key);
      if (relative != null && relative.startsWith(relativePrefix)) {
        result.add(key);
      }
    }
    result.sort();
    return result;
  }

  List<String> _filesByPrefixAndExtAbsolute(String relativePrefix, String ext) {
    final result = <String>[];
    for (final key in files.keys) {
      final relative = toRelativePath(key);
      if (relative != null &&
          relative.startsWith(relativePrefix) &&
          relative.endsWith(ext)) {
        result.add(key);
      }
    }
    result.sort();
    return result;
  }

  String absolutePath(String relativePath) {
    final clean = relativePath.replaceAll('\\', '/');
    if (clean.startsWith('/')) {
      return _normalizePath(
        File(clean).absolute.uri.normalizePath().toFilePath(),
      );
    }
    return _normalizePath(
      File('$projectRootPath/$clean').absolute.uri.normalizePath().toFilePath(),
    );
  }

  String? toRelativePath(String absolutePath) {
    final normalized = _normalizePath(absolutePath);
    final prefix = '$projectRootPath/';
    if (!normalized.startsWith(prefix)) {
      if (normalized == projectRootPath) {
        return '';
      }
      return null;
    }
    return normalized.substring(prefix.length);
  }

  void _loadFileByRelative(String relativePath) {
    if (relativePath != 'releaseguard.yaml' &&
        isExcluded(absolutePath(relativePath))) {
      return;
    }
    _loadAbsoluteFile(absolutePath(relativePath));
  }

  void _loadAbsoluteFile(String absolutePath, {bool allowBinary = false}) {
    final file = File(_normalizePath(absolutePath));
    if (!file.existsSync()) {
      return;
    }
    final normalized = file.absolute.uri
        .normalizePath()
        .toFilePath()
        .replaceAll('\\', '/');
    if (!allowBinary) {
      files[normalized] = file.readAsStringSync();
    } else {
      try {
        files[normalized] = file.readAsStringSync();
      } catch (_) {
        files[normalized] = '';
      }
    }
  }

  void _loadExcludeConfigFromReleaseguardYaml() {
    final content = contentByRelative('releaseguard.yaml');
    if (content == null || content.trim().isEmpty) {
      return;
    }

    final lines = content.split('\n');
    var inScan = false;
    var inExclude = false;
    var excludeIndent = 0;

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) {
        continue;
      }

      final indent = rawLine.length - rawLine.trimLeft().length;

      if (trimmed == 'scan:') {
        inScan = true;
        inExclude = false;
        continue;
      }

      if (inScan && indent == 0 && trimmed.endsWith(':') && trimmed != 'scan:') {
        inScan = false;
        inExclude = false;
      }

      if (!inScan) {
        continue;
      }

      if (trimmed == 'exclude:') {
        inExclude = true;
        excludeIndent = indent;
        continue;
      }

      if (inExclude) {
        if (indent <= excludeIndent && !trimmed.startsWith('- ')) {
          inExclude = false;
          continue;
        }

        if (trimmed.startsWith('- ')) {
          var value = trimmed.substring(2).trim();
          value = value.replaceAll('"', '').replaceAll("'", '');
          if (value.isEmpty) {
            continue;
          }
          if (!value.endsWith('/')) {
            value = '$value/';
          }
          _excludedPrefixes.add(value);
        }
      }
    }
  }

  String _normalizePath(String path) {
    var normalized = path.replaceAll('\\', '/');
    normalized = normalized.replaceAll(RegExp(r'/+'), '/');
    if (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  static String _normalizeRootPath(String path) {
    var normalized = path.replaceAll('\\', '/');
    normalized = normalized.replaceAll(RegExp(r'/+'), '/');
    if (normalized.length > 1 && normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  String? _asRelativeIfPossible(String path) {
    if (path.startsWith('/')) {
      return toRelativePath(path);
    }
    return path;
  }

  bool _containsSegmentSequence(String filePath, List<String> patternSegments) {
    final fileSegments = filePath.split('/').where((s) => s.isNotEmpty).toList();
    if (fileSegments.length < patternSegments.length) {
      return false;
    }

    for (var i = 0; i <= fileSegments.length - patternSegments.length; i++) {
      var matched = true;
      for (var j = 0; j < patternSegments.length; j++) {
        if (fileSegments[i + j] != patternSegments[j]) {
          matched = false;
          break;
        }
      }
      if (matched) {
        return true;
      }
    }

    return false;
  }
}
