import '../core/scan_context.dart';
import '../models/issue.dart';

abstract class Scanner {
  List<Issue> scan(ScanContext context);
}
