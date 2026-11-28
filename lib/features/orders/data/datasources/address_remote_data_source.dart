import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/address.dart';

class AddressRemoteDataSource {
  AddressRemoteDataSource(this._client);

  final SupabaseClient? _client;

  SupabaseClient get _db {
    final client = _client;
    if (client == null || !AppConstants.isSupabaseConfigured) {
      throw StateError('Supabase is not configured');
    }
    return client;
  }

  String get _userId {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw StateError('Not signed in');
    return id;
  }

  Future<List<AddressEntity>> getAddresses() async {
    final rows = await _db
        .from('customer_addresses')
        .select('*')
        .eq('customer_id', _userId)
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);
    return rows
        .map((row) => AddressEntity.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  /// Only active zones belonging to active branches can be used by
  /// checkout_cart. Clients must not guess fees or minimums.
  Future<List<DeliveryZoneEntity>> getZones() async {
    // checkout_cart resolves the store's single default branch. Zones from
    // any other branch would be stored on the address but rejected at
    // checkout, so only the default branch is selectable here.
    final branch = await _db
        .from('branches')
        .select('id')
        .eq('is_active', true)
        .eq('is_default', true)
        .limit(1)
        .maybeSingle();
    final branchId = branch?['id'] as String?;
    if (branchId == null) return const <DeliveryZoneEntity>[];
    final rows = await _db
        .from('delivery_zones')
        .select('*')
        .eq('branch_id', branchId)
        .eq('is_active', true)
        .order('sort_order');
    return rows
        .map((row) =>
            DeliveryZoneEntity.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<AddressEntity> saveAddress(AddressEntity address) async {
    final payload = <String, dynamic>{
      ...address.toMap(),
      'customer_id': _userId,
    }..remove('id');

    final Map<String, dynamic> row;
    if (address.id.isEmpty) {
      row = Map<String, dynamic>.from(
        await _db
            .from('customer_addresses')
            .insert(payload)
            .select('*')
            .single(),
      );
    } else {
      row = Map<String, dynamic>.from(
        await _db
            .from('customer_addresses')
            .update(payload)
            .eq('id', address.id)
            .eq('customer_id', _userId)
            .select('*')
            .single(),
      );
    }

    if (address.isDefault) {
      await _db
          .from('customer_addresses')
          .update(<String, dynamic>{'is_default': false})
          .eq('customer_id', _userId)
          .neq('id', row['id'] as String);
    }
    return AddressEntity.fromMap(row);
  }

  Future<void> deleteAddress(String id) => _db
      .from('customer_addresses')
      .delete()
      .eq('id', id)
      .eq('customer_id', _userId);

  Future<void> setDefaultAddress(String id) async {
    await _db
        .from('customer_addresses')
        .update(<String, dynamic>{'is_default': true})
        .eq('id', id)
        .eq('customer_id', _userId);
    await _db
        .from('customer_addresses')
        .update(<String, dynamic>{'is_default': false})
        .eq('customer_id', _userId)
        .neq('id', id);
  }
}
