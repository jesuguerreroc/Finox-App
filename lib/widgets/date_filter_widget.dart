// widgets/date_filter_widget.dart
import 'package:flutter/material.dart';
import '../models/transaction.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../models/categories.dart';
import '../models/date_filter.dart';
import '../models/goal.dart';

class DateFilterWidget extends StatefulWidget {
  final DateFilter currentFilter;
  final Function(DateFilter) onFilterChanged;

  const DateFilterWidget({
    Key? key,
    required this.currentFilter,
    required this.onFilterChanged,
  }) : super(key: key);

  @override
  State<DateFilterWidget> createState() => _DateFilterWidgetState();
}

class _DateFilterWidgetState extends State<DateFilterWidget> {
  late DateFilter _currentFilter;

  @override
  void initState() {
    super.initState();
    _currentFilter = widget.currentFilter;
  }

  @override
  void didUpdateWidget(DateFilterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentFilter != widget.currentFilter) {
      _currentFilter = widget.currentFilter;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.filter_list, size: 20, color: Colors.grey),
              const SizedBox(width: 8),
              const Text(
                'Filtrar por:',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip(
                  context,
                  'Hoy',
                  DateFilterType.day,
                  Icons.today,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Esta semana',
                  DateFilterType.week,
                  Icons.date_range,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Este mes',
                  DateFilterType.month,
                  Icons.calendar_month,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Personalizado',
                  DateFilterType.custom,
                  Icons.calendar_today,
                ),
                const SizedBox(width: 8),
                _buildFilterChip(
                  context,
                  'Todo',
                  DateFilterType.all,
                  Icons.all_inclusive,
                ),
              ],
            ),
          ),
          if (_currentFilter.type == DateFilterType.custom &&
              _currentFilter.startDate != null &&
              _currentFilter.endDate != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF6B7FFF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF6B7FFF).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.date_range,
                      size: 16,
                      color: Color(0xFF6B7FFF),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${DateFormat('dd/MM/yyyy').format(_currentFilter.startDate!)} - ${DateFormat('dd/MM/yyyy').format(_currentFilter.endDate!)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF6B7FFF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    BuildContext context,
    String label,
    DateFilterType type,
    IconData icon,
  ) {
    final isSelected = _currentFilter.type == type;

    return GestureDetector(
      onTap: () {
        if (type == DateFilterType.custom) {
          _openCustomDatePicker();
        } else {
          DateFilter newFilter;
          switch (type) {
            case DateFilterType.day:
              newFilter = DateFilter.today();
              break;
            case DateFilterType.week:
              newFilter = DateFilter.thisWeek();
              break;
            case DateFilterType.month:
              newFilter = DateFilter.thisMonth();
              break;
            case DateFilterType.all:
              newFilter = DateFilter.all();
              break;
            default:
              newFilter = DateFilter.all();
          }
          setState(() {
            _currentFilter = newFilter;
          });
          widget.onFilterChanged(newFilter);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6B7FFF) : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6B7FFF)
                : Colors.grey[300]!,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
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

  void _openCustomDatePicker() async {
    try {
      final now = DateTime.now();
      
      DateTimeRange? picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
        initialDateRange: _currentFilter.type == DateFilterType.custom &&
                _currentFilter.startDate != null &&
                _currentFilter.endDate != null
            ? DateTimeRange(
                start: _currentFilter.startDate!,
                end: _currentFilter.endDate!,
              )
            : null,
        helpText: 'Selecciona el rango de fechas',
        saveText: 'Guardar',
        cancelText: 'Cancelar',
        builder: (BuildContext context, Widget? child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF6B7FFF),
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: Colors.black,
              ),
              textButtonTheme: TextButtonThemeData(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF6B7FFF),
                ),
              ),
            ),
            child: child!,
          );
        },
      );

      if (picked != null) {
        setState(() {
          _currentFilter = DateFilter.custom(picked.start, picked.end);
        });
        widget.onFilterChanged(_currentFilter);
      }
    } catch (e) {
      print('Error al abrir date picker: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al abrir el calendario: $e')),
        );
      }
    }
  }
}