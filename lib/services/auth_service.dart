// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'firestore_service.dart';
import '../models/transaction.dart';
import '../models/categories.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirestoreService _firestoreService = FirestoreService();

  // Obtener el usuario actual
  User? get currentUser => _auth.currentUser;

  // Stream de cambios de autenticación
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Registro con email y contraseña
  Future<Map<String, dynamic>> registerWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      // Validaciones básicas
      if (email.isEmpty || !email.contains('@')) {
        return {
          'success': false,
          'message': 'Por favor ingresa un correo válido'
        };
      }

      if (password.length < 6) {
        return {
          'success': false,
          'message': 'La contraseña debe tener al menos 6 caracteres'
        };
      }

      if (name.trim().isEmpty) {
        return {
          'success': false,
          'message': 'Por favor ingresa tu nombre'
        };
      }

      // Crear usuario en Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Actualizar el displayName del usuario
      await userCredential.user?.updateDisplayName(name.trim());

      // Crear documento en Firestore con datos iniciales
      await _firestoreService.createUserDocument(
        uid: userCredential.user!.uid,
        email: email.trim(),
        name: name.trim(),
      );

      return {
        'success': true,
        'message': 'Cuenta creada exitosamente',
        'user': userCredential.user
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Error al crear la cuenta';
      
      switch (e.code) {
        case 'email-already-in-use':
          message = 'Este correo ya está registrado';
          break;
        case 'invalid-email':
          message = 'Correo electrónico inválido';
          break;
        case 'operation-not-allowed':
          message = 'Operación no permitida';
          break;
        case 'weak-password':
          message = 'La contraseña es muy débil';
          break;
        case 'network-request-failed':
          message = 'Error de red. Verifica tu conexión';
          break;
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // Login con email y contraseña
  Future<Map<String, dynamic>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      if (email.isEmpty || password.isEmpty) {
        return {
          'success': false,
          'message': 'Por favor completa todos los campos'
        };
      }

      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      // Verificar que el documento del usuario exista en Firestore
      final userDoc = await _firestoreService.getUserData(userCredential.user!.uid);
      if (userDoc == null) {
        // Si no existe, crear el documento
        await _firestoreService.createUserDocument(
          uid: userCredential.user!.uid,
          email: email.trim(),
          name: userCredential.user?.displayName ?? 'Usuario',
        );
      }

      return {
        'success': true,
        'message': 'Inicio de sesión exitoso',
        'user': userCredential.user
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Error al iniciar sesión';
      
      switch (e.code) {
        case 'user-not-found':
          message = 'No existe una cuenta con este correo';
          break;
        case 'wrong-password':
          message = 'Contraseña incorrecta';
          break;
        case 'invalid-email':
          message = 'Correo electrónico inválido';
          break;
        case 'user-disabled':
          message = 'Esta cuenta ha sido deshabilitada';
          break;
        case 'too-many-requests':
          message = 'Demasiados intentos. Intenta más tarde';
          break;
        case 'network-request-failed':
          message = 'Error de red. Verifica tu conexión';
          break;
        case 'invalid-credential':
          message = 'Credenciales inválidas. Verifica tu correo y contraseña';
          break;
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Cambiar contraseña
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        return {'success': false, 'message': 'No hay usuario autenticado'};
      }

      if (newPassword.length < 6) {
        return {
          'success': false,
          'message': 'La nueva contraseña debe tener al menos 6 caracteres'
        };
      }

      // Re-autenticar al usuario
      String email = user.email!;
      AuthCredential credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );

      await user.reauthenticateWithCredential(credential);

      // Cambiar la contraseña
      await user.updatePassword(newPassword);

      return {
        'success': true,
        'message': 'Contraseña actualizada exitosamente'
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Error al cambiar la contraseña';
      
      switch (e.code) {
        case 'wrong-password':
          message = 'La contraseña actual es incorrecta';
          break;
        case 'weak-password':
          message = 'La nueva contraseña es muy débil';
          break;
        case 'requires-recent-login':
          message = 'Por seguridad, vuelve a iniciar sesión';
          break;
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // Enviar email de recuperación de contraseña
  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    try {
      if (email.isEmpty || !email.contains('@')) {
        return {
          'success': false,
          'message': 'Por favor ingresa un correo válido'
        };
      }

      await _auth.sendPasswordResetEmail(email: email.trim());

      return {
        'success': true,
        'message': 'Correo de recuperación enviado. Revisa tu bandeja de entrada'
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Error al enviar correo de recuperación';
      
      switch (e.code) {
        case 'user-not-found':
          message = 'No existe una cuenta con este correo';
          break;
        case 'invalid-email':
          message = 'Correo electrónico inválido';
          break;
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {
        'success': false,
        'message': 'Error inesperado: ${e.toString()}'
      };
    }
  }

  // Subir foto de perfil a Firebase Storage
  Future<Map<String, dynamic>> uploadProfilePhoto(File imageFile) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        return {'success': false, 'message': 'No hay usuario autenticado'};
      }

      // Crear referencia única para la imagen
      String fileName = 'profile_${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference storageRef = _storage.ref().child('profile_images/$fileName');

      // Subir el archivo
      UploadTask uploadTask = storageRef.putFile(imageFile);
      TaskSnapshot snapshot = await uploadTask;

      // Obtener la URL de descarga
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // Actualizar el photoURL en Firebase Auth
      await user.updatePhotoURL(downloadUrl);

      // Actualizar en Firestore
      await _firestoreService.updateUserProfileImage(user.uid, downloadUrl);

      return {
        'success': true,
        'message': 'Foto actualizada exitosamente',
        'photoUrl': downloadUrl
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error al subir la foto: ${e.toString()}'
      };
    }
  }

  // Actualizar nombre del usuario
  Future<Map<String, dynamic>> updateUserName(String newName) async {
    try {
      User? user = _auth.currentUser;
      if (user == null) {
        return {'success': false, 'message': 'No hay usuario autenticado'};
      }

      if (newName.trim().isEmpty) {
        return {
          'success': false,
          'message': 'El nombre no puede estar vacío'
        };
      }

      // Actualizar en Firebase Auth
      await user.updateDisplayName(newName.trim());

      // Actualizar en Firestore
      await _firestoreService.updateUserName(user.uid, newName.trim());

      return {
        'success': true,
        'message': 'Nombre actualizado exitosamente'
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error al actualizar el nombre: ${e.toString()}'
      };
    }
  }
}