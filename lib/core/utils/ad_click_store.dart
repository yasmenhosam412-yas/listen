import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Total taps on each home promo, shown on the recommendations dashboard.
class AdClickStore {
  AdClickStore._();

  static const playo = 'playo';
  static const remindery = 'remindery';
  static const pocketly = 'pocketly';

  static const _names = {
    playo: 'PLAYO',
    remindery: 'Remindery',
    pocketly: 'Pocketly',
  };

  static Future<void> record(String adId) async {
    final id = adId.trim();
    final name = _names[id];
    if (name == null) return;
    try {
      await FirebaseFirestore.instance.collection('ad_clicks').doc(id).set({
        'name': name,
        'clicks': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      if (kDebugMode) print('Ad click failed for $id: $e');
    }
  }
}
