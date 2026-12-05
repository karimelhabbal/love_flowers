import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/store_content.dart';
import '../../domain/repositories/catalog_repository.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  HomeCubit(this._repository) : super(const HomeState());

  final CatalogRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: HomeStatus.loading, clearMessage: true));
    // Start the three reads together; awaiting them in order keeps the types
    // while avoiding three sequential round trips.
    final categoriesFuture = _repository.getCategories();
    final featuredFuture = _repository.getFeatured();
    final arrivalsFuture = _repository.getNewArrivals();
    var content = <String, StoreContentEntity>{};
    try {
      content = await _repository.getStoreContent();
    } catch (_) {
      content = <String, StoreContentEntity>{};
    }

    final categories = await categoriesFuture;
    final featured = await featuredFuture;
    final arrivals = await arrivalsFuture;

    String? error;
    categories.fold((_) {}, (failure) => error = failure.message);
    featured.fold((_) {}, (failure) => error ??= failure.message);
    arrivals.fold((_) {}, (failure) => error ??= failure.message);

    if (error != null) {
      emit(HomeState(status: HomeStatus.failure, message: error));
      return;
    }

    emit(
      HomeState(
        status: HomeStatus.ready,
        categories: categories.valueOrNull ?? const [],
        featured: featured.valueOrNull ?? const [],
        newArrivals: arrivals.valueOrNull ?? const [],
        content: content,
      ),
    );
  }
}
