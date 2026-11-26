import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/address.dart';
import '../../domain/repositories/address_repository.dart';
import 'address_state.dart';

class AddressCubit extends Cubit<AddressState> {
  AddressCubit(this._repository) : super(const AddressState());

  final AddressRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: AddressStatus.loading, clearMessage: true));
    final addressResult = await _repository.getAddresses();
    final zoneResult = await _repository.getZones();
    if (addressResult.isFailure) {
      emit(
        AddressState(
          status: AddressStatus.failure,
          message: addressResult.errorOrNull?.message,
        ),
      );
      return;
    }
    emit(
      AddressState(
        status: AddressStatus.ready,
        addresses: addressResult.valueOrNull ?? const [],
        zones: zoneResult.valueOrNull ?? const [],
        message: zoneResult.errorOrNull?.message,
      ),
    );
  }

  Future<AddressEntity?> save(AddressEntity address) async {
    emit(state.copyWith(status: AddressStatus.loading, clearMessage: true));
    final result = await _repository.saveAddress(address);
    return result.fold(
      (saved) {
        emit(state.copyWith(status: AddressStatus.ready));
        return saved;
      },
      (failure) {
        emit(state.copyWith(
          status: AddressStatus.failure,
          message: failure.message,
        ));
        return null;
      },
    );
  }

  Future<void> remove(String id) async {
    final result = await _repository.deleteAddress(id);
    result.fold(
      (_) => load(),
      (failure) => emit(state.copyWith(message: failure.message)),
    );
  }

  Future<void> setDefault(String id) async {
    final result = await _repository.setDefaultAddress(id);
    result.fold((_) => load(), (failure) {
      emit(state.copyWith(message: failure.message));
    });
  }
}
