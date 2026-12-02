import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/address.dart';
import '../../domain/repositories/address_repository.dart';
import '../models/address_model.dart';

class RemoteAddressRepository implements AddressRepository {
  final ApiClient apiClient;

  RemoteAddressRepository(this.apiClient);

  @override
  Future<Result<List<Address>>> getSavedAddresses() async {
    try {
      final response = await apiClient.getJson('/addresses');
      if (response is List) {
        final addresses = response
            .map(
              (item) =>
                  AddressModel.fromJson(Map<String, dynamic>.from(item as Map)),
            )
            .toList();
        return Result.success(addresses);
      }
      return Result.failure(const ServerFailure('Unexpected response loading saved addresses.'));
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to load saved addresses: $e'));
    }
  }

  @override
  Future<Result<void>> addNewAddress(Address address) async {
    try {
      await apiClient.postJson(
        '/addresses',
        body: AddressModel.fromEntity(address).toJson(),
      );
      return Result.success(null);
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to save address: $e'));
    }
  }

  @override
  Future<Result<void>> editAddress(Address address) async {
    try {
      await apiClient.putJson(
        '/addresses/${address.id}',
        body: AddressModel.fromEntity(address).toJson(),
      );
      return Result.success(null);
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to update address: $e'));
    }
  }

  @override
  Future<Result<void>> selectAddress(String id) async {
    try {
      await apiClient.putJson('/addresses/$id/select');
      return Result.success(null);
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to select address: $e'));
    }
  }

  @override
  Future<Result<void>> deleteAddress(String id) async {
    try {
      await apiClient.deleteJson('/addresses/$id');
      return Result.success(null);
    } on Failure catch (error) {
      return Result.failure(error);
    } catch (e) {
      return Result.failure(ServerFailure('Unable to delete address: $e'));
    }
  }
}
