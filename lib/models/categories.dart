// lib/utils/categories.dart - ACTUALIZADO
class Categories {
  static const List<String> expenseCategories = [
    'Alimentos',
    'Transporte',
    'Entretenimiento',
    'Salud',
    'Educación',
    'Hogar',
    'Ropa',
    'Ahorro', // 🔥 NUEVO: Para movimientos hacia metas
    'Otros',
  ];

  static const List<String> incomeCategories = [
    'Salario',
    'Freelance',
    'Inversiones',
    'Ventas',
    'Retiro de Meta', // 🔥 NUEVO: Para retiros de metas
    'Otros',
  ];

  static const List<String> goalCategories = [
    'Ahorro Meta',
    'Retiro Meta',
  ];

  static String getCategoryIcon(String category) {
    switch (category) {
      case 'Alimentos':
        return '🍔';
      case 'Transporte':
        return '🚗';
      case 'Entretenimiento':
        return '🎮';
      case 'Salud':
        return '💊';
      case 'Educación':
        return '📚';
      case 'Hogar':
        return '🏠';
      case 'Ropa':
        return '👕';
      case 'Ahorro': // 🔥 NUEVO
        return '🎯';
      case 'Salario':
        return '💼';
      case 'Freelance':
        return '💻';
      case 'Inversiones':
        return '📈';
      case 'Ventas':
        return '🛒';
      case 'Retiro de Meta': // 🔥 NUEVO
        return '💸';
      case 'Ahorro Meta':
        return '🎯';
      case 'Retiro Meta':
        return '💰';
      default:
        return '💰';
    }
  }
}