import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:libri_flow/core/data/favorites_data_source.dart';
import 'package:libri_flow/core/error/failures.dart';
import 'package:libri_flow/core/network/api_client.dart';
import 'package:libri_flow/core/utils/result.dart';
import 'package:libri_flow/features/activity/data/repositories/remote_activity_repository.dart';
import 'package:libri_flow/features/book_details/data/repositories/remote_book_repository.dart';
import 'package:libri_flow/features/delivery_address/data/repositories/remote_address_repository.dart';
import 'package:libri_flow/features/favorites/data/repositories/remote_favorites_repository.dart';
import 'package:libri_flow/features/library/data/repositories/remote_library_repository.dart';
import 'package:libri_flow/features/order_history/data/repositories/remote_orders_repository.dart';
import 'package:libri_flow/features/order_history/domain/entities/order.dart';
import 'package:libri_flow/features/order_history/domain/entities/order_history_stats.dart';
import 'package:libri_flow/features/order_history/domain/repositories/orders_repository.dart';
import 'package:libri_flow/features/order_history/domain/usecases/get_order_stats.dart';
import 'package:libri_flow/features/order_history/domain/usecases/get_orders.dart';
import 'package:libri_flow/features/order_history/presentation/bloc/orders_bloc.dart';
import 'package:libri_flow/features/order_history/presentation/pages/order_history_page.dart';
import 'package:libri_flow/features/profile/data/repositories/remote_profile_repository.dart';

class _FailingOrdersRepository implements OrdersRepository {
  @override
  Future<Result<List<Order>>> getOrders({String? filter}) async =>
      Result.failure(const ServerFailure('Network timeout'));

  @override
  Future<Result<OrderHistoryStats>> getStats() async =>
      Result.failure(const ServerFailure('Network timeout'));
}

void main() {
  test('Remote repositories surface failures instead of silent mock fallbacks', () async {
    final failingHttp = MockClient((_) async => http.Response('{"detail":"down"}', 503));
    final client = ApiClient(baseUrl: 'https://example.test', httpClient: failingHttp);
    final favsDs = FavoritesDataSource();

    final addrRes = await RemoteAddressRepository(client).getSavedAddresses();
    final profileRes = await RemoteProfileRepository(client).getProfileSummary();
    final activityRes = await RemoteActivityRepository(client).getActivityFeed();
    final bookRes = await RemoteBookRepository(client, favsDs).getBookDetails('1');
    final favRes = await RemoteFavoritesRepository(client, favsDs).getFavorites();
    final rentalRes = await RemoteLibraryRepository(client).getActiveRentals();
    final ordersRes = await RemoteOrdersRepository(client).getOrders(filter: 'All History');

    expect(addrRes.isFailure, isTrue);
    expect(profileRes.isFailure, isTrue);
    expect(activityRes.isFailure, isTrue);
    expect(bookRes.isFailure, isTrue);
    expect(favRes.isFailure, isTrue);
    expect(rentalRes.isFailure, isTrue);
    expect(ordersRes.isFailure, isTrue);
  });

  testWidgets('OrderHistoryPage renders error retry UI when orders fail to load', (tester) async {
    final repo = _FailingOrdersRepository();
    final bloc = OrdersBloc(
      getOrders: GetOrders(repo),
      getOrderStats: GetOrderStats(repo),
    )..add(OrdersStarted());
    addTearDown(() async {
      await bloc.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<OrdersBloc>.value(
          value: bloc,
          child: const OrderHistoryPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Could not load order history'), findsOneWidget);
    expect(find.text('Network timeout'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
