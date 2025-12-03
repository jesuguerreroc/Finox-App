// lib/services/firestore_data_service.dart - CORREGIDO ✅
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/transaction.dart';
import '../models/transaction.dart' as app_models;
import '../models/goal.dart';
import '../models/date_filter.dart';

class FirestoreDataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  CollectionReference? get _transactionsCollection {
    if (_userId == null) return null;
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('transactions');
  }

  CollectionReference? get _goalsCollection {
    if (_userId == null) return null;
    return _firestore.collection('users').doc(_userId).collection('goals');
  }

  // ==================== TRANSACCIONES ====================

  Future<void> saveTransaction(app_models.Transaction transaction) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      await _transactionsCollection!.doc(transaction.id).set({
        'id': transaction.id,
        'type': transaction.type,
        'amount': transaction.amount,
        'category': transaction.category,
        'description': transaction.description,
        'date': Timestamp.fromDate(transaction.date),
        'goalId': transaction.goalId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 🔥 CORREGIDO: Solo actualizar la meta si tiene goalId
      if (transaction.goalId != null && transaction.goalId!.isNotEmpty) {
        await _updateGoalAmount(
          transaction.goalId!,
          transaction.amount,
          transaction.type,
        );
      }

      print('✅ Transacción guardada: ${transaction.id}');
      print('   - Tipo: ${transaction.type}');
      print('   - Monto: ${transaction.amount}');
      print('   - GoalId: ${transaction.goalId}');
      print('   - Descripción: ${transaction.description}');
    } catch (e) {
      print('❌ Error guardando transacción: $e');
      rethrow;
    }
  }

  Future<List<app_models.Transaction>> getTransactions() async {
    if (_userId == null) return [];

    try {
      final querySnapshot = await _transactionsCollection!
          .orderBy('date', descending: false)
          .get();

      print('📦 Total transacciones en Firestore: ${querySnapshot.docs.length}');

      return querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return app_models.Transaction(
          id: data['id'],
          type: data['type'],
          amount: (data['amount'] as num).toDouble(),
          category: data['category'],
          description: data['description'],
          date: (data['date'] as Timestamp).toDate(),
          goalId: data['goalId'],
        );
      }).toList();
    } catch (e) {
      print('❌ Error obteniendo transacciones: $e');
      return [];
    }
  }

  Stream<List<app_models.Transaction>> getTransactionsStream() {
    if (_userId == null) return Stream.value([]);

    return _transactionsCollection!
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return app_models.Transaction(
          id: data['id'],
          type: data['type'],
          amount: (data['amount'] as num).toDouble(),
          category: data['category'],
          description: data['description'],
          date: (data['date'] as Timestamp).toDate(),
          goalId: data['goalId'],
        );
      }).toList();
    });
  }

  Future<List<app_models.Transaction>> getFilteredTransactions(
      DateFilter filter) async {
    if (_userId == null) return [];

    try {
      final querySnapshot = await _transactionsCollection!
          .orderBy('date', descending: false)
          .get();

      List<app_models.Transaction> transactions = querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return app_models.Transaction(
          id: data['id'],
          type: data['type'],
          amount: (data['amount'] as num).toDouble(),
          category: data['category'],
          description: data['description'],
          date: (data['date'] as Timestamp).toDate(),
          goalId: data['goalId'],
        );
      }).toList();

      if (filter.type != DateFilterType.all &&
          filter.startDate != null &&
          filter.endDate != null) {
        transactions = transactions.where((transaction) {
          return transaction.date.isAfter(filter.startDate!.subtract(const Duration(seconds: 1))) &&
              transaction.date.isBefore(filter.endDate!);
        }).toList();
      }

      return transactions;
    } catch (e) {
      print('❌ Error obteniendo transacciones filtradas: $e');
      return [];
    }
  }

  // 🔥 CORREGIDO: Método para obtener transacciones de una meta específica
  Future<List<app_models.Transaction>> getGoalTransactions(
    String goalId, {
    DateFilter? filter,
  }) async {
    if (_userId == null) {
      print('❌ Usuario no autenticado');
      return [];
    }

    try {
      print('\n🔍 Buscando transacciones para meta: $goalId');
      
      // 🔥 IMPORTANTE: Obtener TODAS las transacciones primero
      final querySnapshot = await _transactionsCollection!
          .orderBy('date', descending: false)
          .get();

      print('📦 Total docs en Firestore: ${querySnapshot.docs.length}');

      // 🔥 Filtrar en memoria las que tienen este goalId
      List<app_models.Transaction> transactions = [];
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final docGoalId = data['goalId'];
        
        print('   📄 Doc: ${data['id']} - GoalId: $docGoalId - Comparando con: $goalId');
        
        // 🔥 CRÍTICO: Comparación exacta de goalId
        if (docGoalId != null && docGoalId.toString() == goalId.toString()) {
          print('   ✅ COINCIDE! Agregando transacción');
          transactions.add(app_models.Transaction(
            id: data['id'],
            type: data['type'],
            amount: (data['amount'] as num).toDouble(),
            category: data['category'],
            description: data['description'],
            date: (data['date'] as Timestamp).toDate(),
            goalId: data['goalId'],
          ));
        }
      }

      print('✅ Transacciones encontradas para meta $goalId: ${transactions.length}');

      // 🔥 Aplicar filtro de fecha en memoria si existe
      if (filter != null &&
          filter.type != DateFilterType.all &&
          filter.startDate != null &&
          filter.endDate != null) {
        print('🔍 Aplicando filtro de fecha: ${filter.startDate} - ${filter.endDate}');
        transactions = transactions.where((transaction) {
          final inRange = transaction.date.isAfter(filter.startDate!.subtract(const Duration(seconds: 1))) &&
              transaction.date.isBefore(filter.endDate!);
          print('   Transacción ${transaction.id}: ${transaction.date} - En rango: $inRange');
          return inRange;
        }).toList();
        print('✅ Después de filtro: ${transactions.length} transacciones');
      }

      return transactions;
    } catch (e) {
      print('❌ Error obteniendo transacciones de meta: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      return [];
    }
  }

  Future<List<app_models.Transaction>> getGeneralTransactions({
    DateFilter? filter,
  }) async {
    if (_userId == null) return [];

    try {
      final querySnapshot = await _transactionsCollection!
          .orderBy('date', descending: false)
          .get();

      List<app_models.Transaction> transactions = [];
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final goalId = data['goalId'];
        
        // Solo transacciones SIN meta (goalId null o vacío)
        if (goalId == null || goalId.toString().isEmpty) {
          transactions.add(app_models.Transaction(
            id: data['id'],
            type: data['type'],
            amount: (data['amount'] as num).toDouble(),
            category: data['category'],
            description: data['description'],
            date: (data['date'] as Timestamp).toDate(),
            goalId: data['goalId'],
          ));
        }
      }

      if (filter != null &&
          filter.type != DateFilterType.all &&
          filter.startDate != null &&
          filter.endDate != null) {
        transactions = transactions.where((transaction) {
          return transaction.date.isAfter(filter.startDate!.subtract(const Duration(seconds: 1))) &&
              transaction.date.isBefore(filter.endDate!);
        }).toList();
      }

      return transactions;
    } catch (e) {
      print('❌ Error obteniendo transacciones generales: $e');
      return [];
    }
  }

  Future<void> updateTransaction(app_models.Transaction transaction) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      final oldDoc = await _transactionsCollection!.doc(transaction.id).get();
      
      if (oldDoc.exists) {
        final oldData = oldDoc.data() as Map<String, dynamic>;
        final oldGoalId = oldData['goalId'];
        final oldAmount = (oldData['amount'] as num).toDouble();
        final oldType = oldData['type'];

        if (oldGoalId != null) {
          final revertType = oldType == 'income' ? 'expense' : 'income';
          await _updateGoalAmount(oldGoalId, oldAmount, revertType);
        }
      }

      await _transactionsCollection!.doc(transaction.id).update({
        'type': transaction.type,
        'amount': transaction.amount,
        'category': transaction.category,
        'description': transaction.description,
        'date': Timestamp.fromDate(transaction.date),
        'goalId': transaction.goalId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (transaction.goalId != null) {
        await _updateGoalAmount(
          transaction.goalId!,
          transaction.amount,
          transaction.type,
        );
      }

      print('✅ Transacción actualizada: ${transaction.id}');
    } catch (e) {
      print('❌ Error actualizando transacción: $e');
      rethrow;
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      final doc = await _transactionsCollection!.doc(transactionId).get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final goalId = data['goalId'];
        final amount = (data['amount'] as num).toDouble();
        final type = data['type'];

        if (goalId != null) {
          final revertType = type == 'income' ? 'expense' : 'income';
          await _updateGoalAmount(goalId, amount, revertType);
        }

        await _transactionsCollection!.doc(transactionId).delete();
        print('✅ Transacción eliminada: $transactionId');
      }
    } catch (e) {
      print('❌ Error eliminando transacción: $e');
      rethrow;
    }
  }

  // ==================== METAS ====================

  Future<void> saveGoal(Goal goal) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      await _goalsCollection!.doc(goal.id).set({
        'id': goal.id,
        'name': goal.name,
        'targetAmount': goal.targetAmount,
        'currentAmount': goal.currentAmount,
        'description': goal.description,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Meta guardada: ${goal.id}');
    } catch (e) {
      print('❌ Error guardando meta: $e');
      rethrow;
    }
  }

  Future<List<Goal>> getGoals() async {
    if (_userId == null) return [];

    try {
      final querySnapshot = await _goalsCollection!
          .orderBy('createdAt', descending: false)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Goal(
          id: data['id'],
          name: data['name'],
          targetAmount: (data['targetAmount'] as num).toDouble(),
          currentAmount: (data['currentAmount'] as num).toDouble(),
          description: data['description'],
        );
      }).toList();
    } catch (e) {
      print('❌ Error obteniendo metas: $e');
      return [];
    }
  }

  Stream<List<Goal>> getGoalsStream() {
    if (_userId == null) return Stream.value([]);

    return _goalsCollection!
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return Goal(
          id: data['id'],
          name: data['name'],
          targetAmount: (data['targetAmount'] as num).toDouble(),
          currentAmount: (data['currentAmount'] as num).toDouble(),
          description: data['description'],
        );
      }).toList();
    });
  }

  Future<Goal?> getGoalById(String id) async {
    if (_userId == null) return null;

    try {
      final doc = await _goalsCollection!.doc(id).get();
      
      if (!doc.exists) return null;
      
      final data = doc.data() as Map<String, dynamic>;
      return Goal(
        id: data['id'],
        name: data['name'],
        targetAmount: (data['targetAmount'] as num).toDouble(),
        currentAmount: (data['currentAmount'] as num).toDouble(),
        description: data['description'],
      );
    } catch (e) {
      print('❌ Error obteniendo meta: $e');
      return null;
    }
  }

  Future<void> updateGoal(Goal goal) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      await _goalsCollection!.doc(goal.id).update({
        'name': goal.name,
        'targetAmount': goal.targetAmount,
        'currentAmount': goal.currentAmount,
        'description': goal.description,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Meta actualizada: ${goal.id}');
    } catch (e) {
      print('❌ Error actualizando meta: $e');
      rethrow;
    }
  }

  Future<void> deleteGoal(String goalId) async {
    if (_userId == null) {
      throw Exception('Usuario no autenticado');
    }

    try {
      final transactions = await getGoalTransactions(goalId);
      
      for (var transaction in transactions) {
        await _transactionsCollection!.doc(transaction.id).delete();
      }

      await _goalsCollection!.doc(goalId).delete();
      print('✅ Meta eliminada: $goalId');
    } catch (e) {
      print('❌ Error eliminando meta: $e');
      rethrow;
    }
  }

  Future<void> _updateGoalAmount(
    String goalId,
    double amount,
    String type,
  ) async {
    if (_userId == null) return;

    try {
      final goal = await getGoalById(goalId);
      if (goal == null) {
        print('⚠️ Meta no encontrada: $goalId');
        return;
      }

      double newAmount = goal.currentAmount;
      if (type == 'income') {
        newAmount += amount;
      } else {
        newAmount -= amount;
      }

      newAmount = newAmount.clamp(0, double.infinity);

      await _goalsCollection!.doc(goalId).update({
        'currentAmount': newAmount,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      print('✅ Meta actualizada automáticamente: $goalId');
      print('   - Monto anterior: ${goal.currentAmount}');
      print('   - Monto nuevo: $newAmount');
    } catch (e) {
      print('❌ Error actualizando monto de meta: $e');
    }
  }

  // 🔥 CORREGIDO: Agregar dinero a meta + registro en dashboard
  Future<void> addToGoal(
    String goalId,
    double amount,
    String description, {
    bool registerInDashboard = false,
  }) async {
    print('\n💰 === AGREGAR A META ===');
    print('Meta ID: $goalId');
    print('Monto: $amount');
    print('Descripción: $description');
    print('Registrar en dashboard: $registerInDashboard');

    // 🔥 Transacción vinculada a la meta (INGRESO a la meta)
    final goalTransaction = app_models.Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'income',
      amount: amount,
      category: 'Ahorro Meta',
      description: description,
      date: DateTime.now(),
      goalId: goalId,
    );

    print('📝 Guardando transacción de meta...');
    await saveTransaction(goalTransaction);
    print('✅ Transacción de meta guardada');

    // 🔥 SI registerInDashboard = true, crear transacción en dashboard
    if (registerInDashboard) {
      final goal = await getGoalById(goalId);
      final dashboardTransaction = app_models.Transaction(
        id: '${DateTime.now().millisecondsSinceEpoch}_dashboard',
        type: 'expense', // Es gasto en el dashboard
        amount: amount,
        category: 'Ahorro',
        description: 'Ahorro para: ${goal?.name ?? "Meta"} - $description',
        date: DateTime.now(),
        goalId: null, // NO vinculada a meta
      );

      print('📝 Guardando transacción en dashboard...');
      await saveTransaction(dashboardTransaction);
      print('✅ Transacción registrada en dashboard');
    }

    print('🎉 === OPERACIÓN COMPLETADA ===\n');
  }

  // 🔥 CORREGIDO: Retirar dinero de meta + registro en dashboard
  Future<void> withdrawFromGoal(
    String goalId,
    double amount,
    String description, {
    bool registerInDashboard = false,
  }) async {
    print('\n💸 === RETIRAR DE META ===');
    print('Meta ID: $goalId');
    print('Monto: $amount');
    print('Descripción: $description');
    print('Registrar en dashboard: $registerInDashboard');

    // 🔥 Transacción vinculada a la meta (GASTO/RETIRO de la meta)
    final goalTransaction = app_models.Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: 'expense',
      amount: amount,
      category: 'Retiro Meta',
      description: description,
      date: DateTime.now(),
      goalId: goalId,
    );

    print('📝 Guardando transacción de retiro...');
    await saveTransaction(goalTransaction);
    print('✅ Transacción de retiro guardada');

    // 🔥 SI registerInDashboard = true, crear transacción en dashboard
    if (registerInDashboard) {
      final goal = await getGoalById(goalId);
      final dashboardTransaction = app_models.Transaction(
        id: '${DateTime.now().millisecondsSinceEpoch}_dashboard',
        type: 'income', // Es ingreso en el dashboard
        amount: amount,
        category: 'Retiro de Meta',
        description: 'Retiro de: ${goal?.name ?? "Meta"} - $description',
        date: DateTime.now(),
        goalId: null, // NO vinculada a meta
      );

      print('📝 Guardando transacción en dashboard...');
      await saveTransaction(dashboardTransaction);
      print('✅ Transacción registrada en dashboard');
    }

    print('🎉 === OPERACIÓN COMPLETADA ===\n');
  }

  // ==================== ESTADÍSTICAS ====================

  Future<Map<String, double>> getTotals({
    DateFilter? filter,
    String? goalId,
  }) async {
    List<app_models.Transaction> transactions;

    if (goalId != null) {
      transactions = await getGoalTransactions(goalId, filter: filter);
    } else if (filter != null) {
      transactions = await getFilteredTransactions(filter);
    } else {
      transactions = await getTransactions();
    }

    double income = transactions
        .where((t) => t.type == 'income')
        .fold(0, (sum, t) => sum + t.amount);

    double expenses = transactions
        .where((t) => t.type == 'expense')
        .fold(0, (sum, t) => sum + t.amount);

    return {
      'income': income,
      'expenses': expenses,
      'balance': income - expenses,
    };
  }

  Future<Map<String, double>> getExpensesByCategory({
    DateFilter? filter,
    String? goalId,
  }) async {
    List<app_models.Transaction> transactions;

    if (goalId != null) {
      transactions = await getGoalTransactions(goalId, filter: filter);
    } else if (filter != null) {
      transactions = await getFilteredTransactions(filter);
    } else {
      transactions = await getTransactions();
    }

    final Map<String, double> categoryTotals = {};

    for (var transaction in transactions) {
      if (transaction.type == 'expense') {
        categoryTotals[transaction.category] =
            (categoryTotals[transaction.category] ?? 0) + transaction.amount;
      }
    }

    return categoryTotals;
  }

  // ==================== UTILIDADES ====================

  Future<bool> hasUserData() async {
    if (_userId == null) return false;

    try {
      final transactions = await getTransactions();
      return transactions.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<void> deleteAllUserData() async {
    if (_userId == null) return;

    try {
      final transactionsSnapshot = await _transactionsCollection!.get();
      for (var doc in transactionsSnapshot.docs) {
        await doc.reference.delete();
      }

      final goalsSnapshot = await _goalsCollection!.get();
      for (var doc in goalsSnapshot.docs) {
        await doc.reference.delete();
      }

      print('✅ Todos los datos del usuario eliminados');
    } catch (e) {
      print('❌ Error eliminando datos: $e');
      rethrow;
    }
  }
}