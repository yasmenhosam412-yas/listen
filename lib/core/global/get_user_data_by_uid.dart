import 'package:cloud_firestore/cloud_firestore.dart';

import '../../screens/auth/data/models/user_model.dart';

class GetUserDataByUID {
  final String uid;

  GetUserDataByUID({required this.uid});

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserModel?> call() async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists && doc.data() != null) {
        return UserModel.fromJson(doc.data()!);
      } else {
        print('❌ User not found');
        return null;
      }
    } catch (e) {
      print('🔥 Error fetching user: $e');
      return null;
    }
  }
}
