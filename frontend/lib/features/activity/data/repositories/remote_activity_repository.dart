import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/activity_item.dart';
import '../../domain/repositories/activity_repository.dart';

class RemoteActivityRepository implements ActivityRepository {
  final ApiClient apiClient;

  RemoteActivityRepository(this.apiClient);

  @override
  Future<Result<List<ActivityItem>>> getActivityFeed() async {
    try {
      final response = await apiClient.getJson('/activity/feed');
      if (response is List) {
        final feed = response.map((item) {
          final data = item as Map<String, dynamic>;
          final type = _parseActivityType(data['type']);
          final actions = _parseActions(data['availableActions']);
          return ActivityItem(
            id: data['id']?.toString() ?? '',
            type: type,
            title: data['title']?.toString() ?? '',
            description: data['description']?.toString() ?? '',
            timestamp: data['timestamp']?.toString() ?? '',
            availableActions: actions,
            isArchived: data['isArchived'] == true,
          );
        }).toList();
        return Result.success(feed);
      }
      return Result.failure(const ServerFailure('Unexpected response loading activity feed.'));
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (error) {
      return Result.failure(ServerFailure('Unable to load activity feed: $error'));
    }
  }

  @override
  Future<Result<void>> actOnRequest(
    String activityId,
    ActivityActionType action,
  ) async {
    try {
      await apiClient.postJson(
        '/activity/$activityId/actions',
        body: {'action': action.name},
      );
      return Result.success(null);
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (error) {
      return Result.failure(ServerFailure(error.toString()));
    }
  }

  ActivityItemType _parseActivityType(dynamic raw) {
    final value = raw?.toString().toLowerCase();
    switch (value) {
      case 'rentrequest':
      case 'rent_request':
      case 'rent request':
        return ActivityItemType.rentRequest;
      case 'returnoverdue':
      case 'return_overdue':
      case 'return overdue':
        return ActivityItemType.returnOverdue;
      case 'favoriteupdate':
      case 'favorite_update':
      case 'favorite update':
        return ActivityItemType.favoriteUpdate;
      case 'purchaseconfirmation':
      case 'purchase_confirmation':
      case 'purchase confirmation':
        return ActivityItemType.purchaseConfirmation;
      case 'follower':
      default:
        return ActivityItemType.follower;
    }
  }

  List<ActivityActionType> _parseActions(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((entry) => entry?.toString().toLowerCase())
        .whereType<String>()
        .map((value) {
          switch (value) {
            case 'approve':
              return ActivityActionType.approve;
            case 'deny':
              return ActivityActionType.deny;
            case 'returnnow':
            case 'return_now':
            case 'return now':
              return ActivityActionType.returnNow;
            case 'vieworder':
            case 'view_order':
            case 'view order':
              return ActivityActionType.viewOrder;
            default:
              return ActivityActionType.viewOrder;
          }
        })
        .toList();
  }
}
