import 'package:equatable/equatable.dart';

import '../../domain/entities/store_location.dart';

enum StoreLocationStatus { initial, loading, ready, empty, failure }

class StoreLocationState extends Equatable {
  const StoreLocationState({
    this.status = StoreLocationStatus.initial,
    this.location,
    this.message,
  });

  final StoreLocationStatus status;
  final StoreLocation? location;
  final String? message;

  @override
  List<Object?> get props => [status, location, message];
}
