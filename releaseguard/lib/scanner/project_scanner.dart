import 'dart:io';

class ProjectScanner {
  final String path;

  ProjectScanner(this.path);

  bool scan() {
    final dir = Directory(path);

    if (!dir.existsSync()) {
      print('❌ Project path not found: $path');
      return false;
    }

    print('\n🔍 Checking project structure...\n');

    var valid = true;
    valid = _checkFolder('lib') && valid;
    valid = _checkFile('pubspec.yaml') && valid;

    // Keep existing behavior as informational checks.
    _checkFolder('android');
    _checkFolder('ios');

    return valid;
  }

  bool _checkFolder(String name) {
    final folder = Directory('$path/$name');

    if (folder.existsSync()) {
      print('✅ $name found');
      return true;
    }

    print('❌ $name NOT found');
    return false;
  }

  bool _checkFile(String name) {
    final file = File('$path/$name');

    if (file.existsSync()) {
      print('✅ $name found');
      return true;
    }

    print('❌ $name NOT found');
    return false;
  }
}
