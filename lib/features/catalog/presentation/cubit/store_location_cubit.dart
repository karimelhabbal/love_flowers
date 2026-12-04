import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/catalog_repository.dart';
import 'store_location_state.dart';

/// Reads the shop's own branch row. Kept separate from [HomeCubit] so the
/// location screen also works on a cold start (deep link, notification) without
/// having to load the whole storefront first.
class StoreLocationCubit extends Cubit<StoreLocationState> {
  StoreLocationCubit(this._repository) : super(const StoreLocationState());

  final CatalogRepository _repository;

  Future<void> load() async {
    emit(const StoreLocationState(status: StoreLocationStatus.loading));
    final result = await _repository.getStoreLocation();
    result.fold(
      (location) => emit(
        location == null
            ? const StoreLocationState(status: StoreLocationStatus.empty)
            : StoreLocationState(
                status: StoreLocationStatus.ready,
                location: location,
              ),
      ),
      (failure) => emit(
        StoreLocationState(
          status: StoreLocationStatus.failure,
          message: failure.message,
        ),
      ),
    );
  }
}
