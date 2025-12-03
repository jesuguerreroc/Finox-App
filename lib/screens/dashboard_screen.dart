// screens/dashboard_screen.dart
import 'package:flutter/material.dart';
import '../screens/ocr_scanner_screen.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../services/storage_service.dart';
import '../widgets/date_filter_widget.dart';
import 'add_transaction_screen.dart';
import 'chatbot_screen.dart';
import 'transactions_list_screen.dart';
import '../models/transaction.dart';
import '../models/categories.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';


class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateFilter _currentFilter = DateFilter.thisMonth();
  bool _isFabMenuOpen = false;
  
  // Variable para controlar el tipo de transacciones mostradas
  String _selectedTransactionType = 'all'; // 'all', 'income', 'expense'

  @override
void initState() {
  super.initState();
  // Usuarios nuevos comienzan con cuenta limpia
}

  String _formatCurrency(double amount) {
    final formatter = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
    return formatter.format(amount);
  }

  void _addTransaction(String type) async {
    setState(() => _isFabMenuOpen = false);
    
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transactionType: type),
      ),
    );
    
    // No necesitamos hacer nada aquí, el StreamBuilder se actualizará automáticamente
    if (result == true && mounted) {
      // Opcional: mostrar un mensaje de confirmación
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transacción guardada correctamente'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _onFilterChanged(DateFilter newFilter) {
    setState(() {
      _currentFilter = newFilter;
    });
  }

  // Función para filtrar transacciones por tipo
  List<Transaction> _filterByType(List<Transaction> transactions) {
    if (_selectedTransactionType == 'all') {
      return transactions;
    } else if (_selectedTransactionType == 'income') {
      return transactions.where((t) => t.type == 'income').toList();
    } else {
      return transactions.where((t) => t.type == 'expense').toList();
    }
  }

  // Calcular totales basados en las transacciones filtradas
  Map<String, double> _calculateTotals(List<Transaction> transactions) {
    double income = 0;
    double expenses = 0;

    for (var transaction in transactions) {
      if (transaction.type == 'income') {
        income += transaction.amount;
      } else {
        expenses += transaction.amount;
      }
    }

    return {
      'income': income,
      'expenses': expenses,
      'balance': income - expenses,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Transaction>>(
          // Usar StreamBuilder para actualizaciones en tiempo real
          stream: StorageService.firestoreService.getTransactionsStream(),
          builder: (context, snapshot) {
            // Mostrar loading mientras se cargan los datos
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF6B7FFF),
                ),
              );
            }

            // Manejar errores
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 60,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Error al cargar transacciones',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      snapshot.error.toString(),
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            }

            // Obtener todas las transacciones
            final allTransactions = snapshot.data ?? [];
            
            // Filtrar por fecha
            final filteredByDate = allTransactions.where((transaction) {
              return _currentFilter.isInRange(transaction.date);
            }).toList();

            // Filtrar transacciones sin meta (solo generales)
            final generalTransactions = filteredByDate
                .where((t) => t.goalId == null)
                .toList();

            // Filtrar por tipo (all, income, expense)
            final displayTransactions = _filterByType(generalTransactions);

            // Calcular totales
            final totals = _calculateTotals(filteredByDate.where((t) => t.goalId == null).toList());

            // Ordenar por fecha (más recientes primero)
            displayTransactions.sort((a, b) => b.date.compareTo(a.date));

            return RefreshIndicator(
              onRefresh: () async {
                // El StreamBuilder se actualizará automáticamente
                await Future.delayed(const Duration(milliseconds: 500));
              },
              color: const Color(0xFF6B7FFF),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Header con gradiente
                  SliverToBoxAdapter(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF6B7FFF),
                            const Color(0xFF8B9FFF),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Dashboard',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _currentFilter.displayText,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.9),
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${displayTransactions.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Balance General',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatCurrency(totals['balance'] ?? 0),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: _buildSummaryCard(
                                  'Ingresos',
                                  _formatCurrency(totals['income'] ?? 0),
                                  Colors.white.withOpacity(0.2),
                                  Icons.arrow_downward,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildSummaryCard(
                                  'Gastos',
                                  _formatCurrency(totals['expenses'] ?? 0),
                                  Colors.white.withOpacity(0.2),
                                  Icons.arrow_upward,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 8)),

                  // Filtro de fechas
                  SliverToBoxAdapter(
                    child: DateFilterWidget(
                      currentFilter: _currentFilter,
                      onFilterChanged: _onFilterChanged,
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // Filtro por tipo de transacción
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTypeFilter(
                              'Todas',
                              'all',
                              Icons.list_alt,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTypeFilter(
                              'Ingresos',
                              'income',
                              Icons.arrow_downward,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTypeFilter(
                              'Gastos',
                              'expense',
                              Icons.arrow_upward,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // Encabezado de transacciones
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Transacciones (${displayTransactions.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (generalTransactions.length > 10)
                            TextButton(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TransactionsListScreen(
                                      initialFilter: _currentFilter,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Ver todas'),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 12)),

                  // Lista de transacciones
                  displayTransactions.isEmpty
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 80,
                                  color: Colors.grey[300],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No hay transacciones',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _selectedTransactionType == 'all'
                                      ? 'en ${_currentFilter.displayText.toLowerCase()}'
                                      : _selectedTransactionType == 'income'
                                          ? 'de ingresos'
                                          : 'de gastos',
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                ElevatedButton.icon(
                                  onPressed: () => _addTransaction('expense'),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Agregar Transacción'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF6B7FFF),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final transaction = displayTransactions[index];
                                return _buildTransactionItem(transaction);
                              },
                              childCount: displayTransactions.length,
                            ),
                          ),
                        ),

                  const SliverToBoxAdapter(child: SizedBox(height: 100)),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: _buildFabMenu(),
    );
  }

  Widget _buildTypeFilter(String label, String type, IconData icon) {
    final isSelected = _selectedTransactionType == type;
    Color color;
    
    if (type == 'income') {
      color = Colors.green;
    } else if (type == 'expense') {
      color = Colors.red;
    } else {
      color = const Color(0xFF6B7FFF);
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTransactionType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.grey[700],
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : Colors.grey[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFabMenu() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (_isFabMenuOpen) ...[
          FloatingActionButton(
            heroTag: 'fab_ingreso',
            onPressed: () => _addTransaction('income'),
            backgroundColor: Colors.green,
            child: const Icon(Icons.arrow_downward, color: Colors.white),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'fab_gasto',
            onPressed: () => _addTransaction('expense'),
            backgroundColor: Colors.red,
            child: const Icon(Icons.arrow_upward, color: Colors.white),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            heroTag: 'fab_ocr',
            onPressed: () async {
              setState(() => _isFabMenuOpen = false);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const OcrScannerScreen(),
                ),
              );
              if (result == true && mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Transacción guardada desde OCR ✓'),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            backgroundColor: Colors.orange,
            child: const Icon(Icons.document_scanner, color: Colors.white),
          ),
          const SizedBox(height: 16),
            FloatingActionButton(
  heroTag: 'fab_ai',
  onPressed: () async {
    setState(() => _isFabMenuOpen = false);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ChatBotScreen(),  // ⬅️ Cambiar aquí
      ),
    );
  },
  backgroundColor: Colors.purple,
  child: const Icon(Icons.smart_toy, color: Colors.white),
),
          const SizedBox(height: 16),
        ],
        FloatingActionButton(
          onPressed: () {
            setState(() {
              _isFabMenuOpen = !_isFabMenuOpen;
            });
          },
          backgroundColor: const Color(0xFF6B7FFF),
          child: Icon(
            _isFabMenuOpen ? Icons.close : Icons.add,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItem(Transaction transaction) {
    final isIncome = transaction.type == 'income';
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isIncome 
              ? Colors.green.withOpacity(0.3)
              : Colors.red.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isIncome
                  ? Colors.green.withOpacity(0.1)
                  : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              Categories.getCategoryIcon(transaction.category),
              style: const TextStyle(fontSize: 24),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      transaction.category,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      ' • ',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    Text(
                      DateFormat('d MMM, yyyy').format(transaction.date),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'}${_formatCurrency(transaction.amount)}',
                style: TextStyle(
                  color: isIncome ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isIncome
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isIncome ? 'Ingreso' : 'Gasto',
                  style: TextStyle(
                    color: isIncome ? Colors.green : Colors.red,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}