import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/services/api_service.dart';
import '../../domain/entities/profile_summary.dart';
import '../../domain/repositories/profile_repository.dart';

class RemoteProfileRepository implements ProfileRepository {
  final ApiClient apiClient;

  RemoteProfileRepository(this.apiClient);

  @override
  Future<Result<ProfileSummary>> getProfileSummary() async {
    try {
      final response = await apiClient.getJson('/profile/summary');
      if (response is Map<String, dynamic>) {
        return Result.success(
          ProfileSummary(
            name: response['name']?.toString() ?? (ApiService.userName ?? 'Reader'),
            level: response['level']?.toString() ?? 'Reader',
            avatarUrl: response['avatarUrl']?.toString() ?? '',
            booksBorrowedCount: response['booksBorrowedCount'] is int
                ? response['booksBorrowedCount'] as int
                : int.tryParse(
                        response['booksBorrowedCount']?.toString() ?? '0',
                      ) ??
                      0,
            booksSharedCount: response['booksSharedCount'] is int
                ? response['booksSharedCount'] as int
                : int.tryParse(
                        response['booksSharedCount']?.toString() ?? '0',
                      ) ??
                      0,
            isAdmin: response['is_admin'] == true,
          ),
        );
      }
      return Result.failure(const ServerFailure('Unable to load profile summary.'));
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to load profile summary: $e'));
    }
  }
}
