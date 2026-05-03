import 'package:releaseguard/core/analyzer_engine.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    print('Usage: releaseguard analyze <path>');
    return;
  }

  final command = args[0];

  if (command == 'analyze') {
    final path = args.length > 1 ? args[1] : '.';

    print('🚀 ReleaseGuard started');
    print('📁 Target path: $path');

    final engine = AnalyzerEngine(path);
    engine.run();

    print('\n✅ Scan complete');
  } else {
    print('❌ Unknown command');
  }
}
