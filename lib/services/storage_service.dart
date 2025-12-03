// lib/services/storage_service.dart - ACTUALIZADO
import '../models/transaction.dart';
import 'firestore_data_service.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';

class StorageService {
  static final FirestoreDataService _firestoreService = FirestoreDataService();

  // ==================== TRANSACCIONES ====================
  
  static Future<List<Transaction>> getTransactions() async {
    return await _firestoreService.getTransactions();
  }

  static Future<List<Transaction>> getFilteredTransactions(DateFilter filter) async {
    return await _firestoreService.getFilteredTransactions(filter);
  }

  static Future<List<Transaction>> getGoalTransactions(
    String goalId, {
    DateFilter? filter,
  }) async {
    return await _firestoreService.getGoalTransactions(goalId, filter: filter);
  }

  static Future<List<Transaction>> getGeneralTransactions({
    DateFilter? filter,
  }) async {
    return await _firestoreService.getGeneralTransactions(filter: filter);
  }

  static Future<void> saveTransaction(Transaction transaction) async {
    return await _firestoreService.saveTransaction(transaction);
  }

  static Future<void> updateTransaction(Transaction transaction) async {
    return await _firestoreService.updateTransaction(transaction);
  }

  static Future<void> deleteTransaction(String id) async {
    return await _firestoreService.deleteTransaction(id);
  }

  // ==================== METAS ====================
  
  static Future<List<Goal>> getGoals() async {
    return await _firestoreService.getGoals();
  }

  static Future<Goal?> getGoalById(String id) async {
    return await _firestoreService.getGoalById(id);
  }

  static Future<void> saveGoal(Goal goal) async {
    return await _firestoreService.saveGoal(goal);
  }

  static Future<void> updateGoal(Goal updatedGoal) async {
    return await _firestoreService.updateGoal(updatedGoal);
  }

  static Future<void> deleteGoal(String id) async {
    return await _firestoreService.deleteGoal(id);
  }

  // 🔥 ACTUALIZADO: Ahora con parámetro registerInDashboard
  static Future<void> addToGoal(
    String goalId,
    double amount,
    String description, {
    bool registerInDashboard = false,
  }) async {
    return await _firestoreService.addToGoal(
      goalId,
      amount,
      description,
      registerInDashboard: registerInDashboard,
    );
  }

  // 🔥 ACTUALIZADO: Ahora con parámetro registerInDashboard
  static Future<void> withdrawFromGoal(
    String goalId,
    double amount,
    String description, {
    bool registerInDashboard = false,
  }) async {
    return await _firestoreService.withdrawFromGoal(
      goalId,
      amount,
      description,
      registerInDashboard: registerInDashboard,
    );
  }

  // ==================== ESTADÍSTICAS ====================
  
  static Future<Map<String, double>> getTotals({
    DateFilter? filter,
    String? goalId,
  }) async {
    return await _firestoreService.getTotals(filter: filter, goalId: goalId);
  }

  static Future<Map<String, double>> getExpensesByCategory({
    DateFilter? filter,
    String? goalId,
  }) async {
    return await _firestoreService.getExpensesByCategory(
      filter: filter,
      goalId: goalId,
    );
  }

  // ==================== UTILIDADES ====================

  static Future<bool> hasUserData() async {
    return await _firestoreService.hasUserData();
  }

  static Future<void> deleteAllUserData() async {
    return await _firestoreService.deleteAllUserData();
  }

  static FirestoreDataService get firestoreService => _firestoreService;
}