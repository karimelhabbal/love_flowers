import 'package:equatable/equatable.dart';

import '../../domain/entities/category.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/store_content.dart';

enum HomeStatus { initial, loading, ready, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.categories = const [],
    this.featured = const [],
    this.newArrivals = const [],
    this.content = const {},
    this.message,
  });

  final HomeStatus status;
  final List<CategoryEntity> categories;
  final List<ProductEntity> featured;
  final List<ProductEntity> newArrivals;
  final Map<String, StoreContentEntity> content;
  final String? message;

  HomeState copyWith({
    HomeStatus? status,
    List<CategoryEntity>? categories,
    List<ProductEntity>? featured,
    List<ProductEntity>? newArrivals,
    Map<String, StoreContentEntity>? content,
    String? message,
    bool clearMessage = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      categories: categories ?? this.categories,
      featured: featured ?? this.featured,
      newArrivals: newArrivals ?? this.newArrivals,
      content: content ?? this.content,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
    status,
    categories,
    featured,
    newArrivals,
    content,
    message,
  ];
}
