// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction.dart';
import '../models/categories.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Crear documento de usuario en Firestore
  Future<void> createUserDocument({
    required String uid,
    required String email,
    required String name,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'profileImage': '',
        'coins': 0,
        'score': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error creating user document: $e');
      rethrow;
    }
  }

  // Obtener datos del usuario
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>?;
      }
      return null;
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  // Stream de datos del usuario (para actualizaciones en tiempo real)
  Stream<Map<String, dynamic>?> getUserDataStream(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            return doc.data() as Map<String, dynamic>?;
          }
          return null;
        });
  }

  // Actualizar nombre del usuario
  Future<void> updateUserName(String uid, String newName) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'name': newName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user name: $e');
      rethrow;
    }
  }

  // Actualizar imagen de perfil
  Future<void> updateUserProfileImage(String uid, String imageUrl) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'profileImage': imageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating profile image: $e');
      rethrow;
    }
  }

  // Actualizar puntos/monedas del usuario
  Future<void> updateUserCoins(String uid, int coins) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'coins': coins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user coins: $e');
      rethrow;
    }
  }

  // Actualizar score del usuario
  Future<void> updateUserScore(String uid, int score) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'score': score,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating user score: $e');
      rethrow;
    }
  }

  // Incrementar monedas
  Future<void> incrementCoins(String uid, int amount) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'coins': FieldValue.increment(amount),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error incrementing coins: $e');
      rethrow;
    }
  }

  // Incrementar score
  Future<void> incrementScore(String uid, int amount) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'score': FieldValue.increment(amount),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error incrementing score: $e');
      rethrow;
    }
  }

  // Verificar si el documento del usuario existe
  Future<bool> userDocumentExists(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(uid).get();
      return doc.exists;
    } catch (e) {
      print('Error checking user document: $e');
      return false;
    }
  }

  // Eliminar usuario (si es necesario)
  Future<void> deleteUserDocument(String uid) async {
    try {
      await _firestore.collection('users').doc(uid).delete();
    } catch (e) {
      print('Error deleting user document: $e');
      rethrow;
    }
  }
}