import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/services/api_service.dart';
import '../../../home/data/models/book_model.dart';
import '../../../home/domain/entities/book.dart';
import 'provider_portfolio_event.dart';
import 'provider_portfolio_state.dart';

class ProviderPortfolioBloc
    extends Bloc<ProviderPortfolioEvent, ProviderPortfolioState> {
  ProviderPortfolioBloc() : super(ProviderPortfolioInitial()) {
    on<ProviderPortfolioStarted>(_onStarted);
  }

  Future<void> _onStarted(
    ProviderPortfolioStarted event,
    Emitter<ProviderPortfolioState> emit,
  ) async {
    emit(ProviderPortfolioLoading());
    try {
      final res = await ApiService.get('/provider/inventory');
      if (res.statusCode == 200 && res.data is List) {
        final providerBooks = (res.data as List)
            .whereType<Map>()
            .map((item) => BookModel.fromJson(Map<String, dynamic>.from(item)))
            .cast<Book>()
            .toList();

        final rawName = ApiService.userName?.trim() ?? '';
        final providerName = rawName.isNotEmpty ? rawName : 'Provider Portfolio';

        if (providerBooks.isEmpty) {
          emit(const ProviderPortfolioError('No published books in your portfolio yet.'));
        } else {
          emit(
            ProviderPortfolioLoaded(
              providerName: providerName,
              featuredBook: providerBooks.first,
              books: providerBooks,
            ),
          );
        }
      } else {
        emit(const ProviderPortfolioError('Unable to load provider portfolio.'));
      }
    } catch (e) {
      emit(ProviderPortfolioError('Unable to load provider portfolio: $e'));
    }
  }
}
