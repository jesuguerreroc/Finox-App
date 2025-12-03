// screens/add_transaction_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../models/goal.dart';
import '../services/storage_service.dart';
import '../utils/categories.dart';

class AddTransactionScreen extends StatefulWidget {
  final String? transactionType;

  const AddTransactionScreen({
    Key? key,
    this.transactionType,
  }) : super(key: key);

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late String _transactionType;
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  Goal? _selectedGoal;
  List<Goal> _availableGoals = [];
  bool _isLoadingGoals = true;

  @override
  void initState() {
    super.initState();
    _transactionType = widget.transactionType ?? 'expense';
    _loadGoals();
    
    // Agregar listener para formatear el monto mientras se escribe
    _amountController.addListener(_formatAmount);
  }

  Future<void> _loadGoals() async {
    final goals = await StorageService.getGoals();
    setState(() {
      _availableGoals = goals;
      _isLoadingGoals = false;
    });
  }

  void _formatAmount() {
    String text = _amountController.text.replaceAll('.', '').replaceAll(',', '');
    
    if (text.isEmpty) return;
    
    final number = int.tryParse(text);
    if (number == null) return;

    final formatter = NumberFormat('#,###', 'es_CO');
    final formatted = formatter.format(number);
    
    // Actualizar solo si es diferente para evitar loop
    if (formatted != _amountController.text) {
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  @override
  void dispose() {
    _amountController.removeListener(_formatAmount);
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  List<String> get _categories {
    return _transactionType == 'expense'
        ? Categories.expenseCategories
        : Categories.incomeCategories;
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6B7FFF),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _showGoalSelector() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Asociar a una meta',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Esta transacción afectará el progreso de la meta seleccionada',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.grey),
              title: const Text('Sin meta asociada'),
              trailing: _selectedGoal == null
                  ? const Icon(Icons.check, color: Color(0xFF6B7FFF))
                  : null,
              onTap: () {
                setState(() {
                  _selectedGoal = null;
                });
                Navigator.pop(context);
              },
            ),
            const Divider(),
            if (_availableGoals.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text(
                    'No tienes metas creadas',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ),
              )
            else
              ...(_availableGoals.map((goal) {
                final isSelected = _selectedGoal?.id == goal.id;
                return ListTile(
                  leading: Icon(
                    Icons.flag,
                    color: isSelected
                        ? const Color(0xFF6B7FFF)
                        : Colors.grey,
                  ),
                  title: Text(goal.name),
                  subtitle: Text(
                    '${goal.progress.toStringAsFixed(0)}% completado',
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: Color(0xFF6B7FFF))
                      : null,
                  onTap: () {
                    setState(() {
                      _selectedGoal = goal;
                    });
                    Navigator.pop(context);
                  },
                );
              }).toList()),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _saveTransaction() async {
    if (_amountController.text.isEmpty ||
        _selectedCategory == null ||
        _descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor completa todos los campos'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Remover separadores de miles antes de parsear
    final cleanAmount = _amountController.text.replaceAll('.', '').replaceAll(',', '');
    final amount = double.parse(cleanAmount);

    // Validar si es ingreso a una meta y excede el límite
    if (_selectedGoal != null && _transactionType == 'income') {
      final remainingAmount = _selectedGoal!.targetAmount - _selectedGoal!.currentAmount;
      
      if (amount > remainingAmount) {
        final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No puedes agregar más de ${formatter.format(remainingAmount)}\n'
              'Ya alcanzaste tu meta de ${_selectedGoal!.name}'
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
        return;
      }
    }

    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: _transactionType,
      amount: amount,
      category: _selectedCategory!,
      description: _descriptionController.text,
      date: _selectedDate,
      goalId: _selectedGoal?.id,
    );

    await StorageService.saveTransaction(transaction);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _selectedGoal != null
                ? 'Transacción guardada y asociada a "${_selectedGoal!.name}"'
                : 'Transacción guardada exitosamente',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agregar Transacción'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Selector de tipo
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _transactionType = 'income';
                          _selectedCategory = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _transactionType == 'income'
                              ? Colors.green
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_downward,
                              color: _transactionType == 'income'
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Ingreso',
                              style: TextStyle(
                                color: _transactionType == 'income'
                                    ? Colors.white
                                    : Colors.grey,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _transactionType = 'expense';
                          _selectedCategory = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: _transactionType == 'expense'
                              ? Colors.red
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.arrow_upward,
                              color: _transactionType == 'expense'
                                  ? Colors.white
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Gasto',
                              style: TextStyle(
                                color: _transactionType == 'expense'
                                    ? Colors.white
                                    : Colors.grey,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // Monto con formato
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                prefixText: '\$ ',
                prefixStyle: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                hintText: '0',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey[400]),
              ),
            ),

            const Divider(height: 32),

            // Categoría
            const Text(
              'Categoría',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategory = category;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF6B7FFF)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Categories.getCategoryIcon(category),
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          category,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Descripción
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Descripción',
                hintText: 'Ej: Almuerzo en restaurante',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 24),

            // Fecha
            InkWell(
              onTap: () => _selectDate(context),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: Color(0xFF6B7FFF)),
                    const SizedBox(width: 12),
                    Text(
                      DateFormat('d MMMM, yyyy').format(_selectedDate),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Meta asociada (opcional)
            InkWell(
              onTap: _showGoalSelector,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _selectedGoal != null
                        ? const Color(0xFF6B7FFF)
                        : Colors.grey[300]!,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: _selectedGoal != null
                      ? const Color(0xFF6B7FFF).withOpacity(0.05)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.flag,
                      color: _selectedGoal != null
                          ? const Color(0xFF6B7FFF)
                          : Colors.grey,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedGoal != null
                                ? 'Meta: ${_selectedGoal!.name}'
                                : 'Asociar a una meta (opcional)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: _selectedGoal != null
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: _selectedGoal != null
                                  ? const Color(0xFF6B7FFF)
                                  : Colors.grey[700],
                            ),
                          ),
                          if (_selectedGoal != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Esta transacción afectará el progreso',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),

            // Botón guardar
            ElevatedButton(
              onPressed: _saveTransaction,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B7FFF),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Guardar Transacción',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}