// lib/models/transaction.dart
class Transaction {
  final String id;
  final String type; // 'income' o 'expense'
  final double amount;
  final String category;
  final String description;
  final DateTime date;
  final String? goalId;

  Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.description,
    required this.date,
    this.goalId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'amount': amount,
      'category': category,
      'description': description,
      'date': date.toIso8601String(),
      'goalId': goalId,
    };
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      type: json['type'],
      amount: json['amount'],
      category: json['category'],
      description: json['description'],
      date: DateTime.parse(json['date']),
      goalId: json['goalId'],
    );
  }

  Transaction copyWith({
    String? id,
    String? type,
    double? amount,
    String? category,
    String? description,
    DateTime? date,
    String? goalId,
  }) {
    return Transaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      description: description ?? this.description,
      date: date ?? this.date,
      goalId: goalId ?? this.goalId,
    );
  }
}