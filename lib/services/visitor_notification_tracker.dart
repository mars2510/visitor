import '../models/visitor_model.dart';
import '../utils/constants.dart';

class VisitorNotificationTracker {
  final Set<int> _seenVisitorIds = {};
  bool _hasInitialSnapshot = false;

  List<VisitorModel> findNewVisitors({
    required List<VisitorModel> visitors,
    required String userRole,
    required String userPos,
    required String posName,
  }) {
    final candidates = visitors.where((visitor) {
      if (userRole == 'utama') return visitor.status == STATUS_MASUK;
      if (visitor.status != STATUS_DALAM_KUNJUNGAN) return false;
      final nextDestination = visitor.nextDestination;
      return nextDestination != null &&
          nextDestination.matchesPos(userPos, posName) &&
          nextDestination.isWaiting;
    }).toList();

    if (!_hasInitialSnapshot) {
      _seenVisitorIds.addAll(candidates.map((visitor) => visitor.id));
      _hasInitialSnapshot = true;
      return const [];
    }

    final newVisitors = candidates
        .where((visitor) => _seenVisitorIds.add(visitor.id))
        .toList();
    return newVisitors;
  }
}
