import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'analysis_page.dart';
import 'dashboard_page.dart';
import 'goals_page.dart';
import 'models/expense.dart';
import 'profile_page.dart';
import 'services/expense_service.dart';
import 'services/local_profile_photo_service.dart';
import 'transactions_page.dart';

/// Main MoneyNest app shell hosting the five bottom navigation tabs and
/// sharing a single live Firestore expense stream across Dashboard,
/// Transactions, and Analysis.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({
    super.key,
    required this.uid,
    required this.profileData,
    required this.monthlyIncome,
  });

  final String uid;
  final Map<String, dynamic> profileData;
  final double monthlyIncome;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  final ExpenseService _expenseService = ExpenseService();
  final LocalProfilePhotoService _profilePhotoStorage =
      LocalProfilePhotoService();
  String? _localProfilePhotoPath;
  late Stream<List<Expense>> _expensesStream;
  int _selectedIndex = 0;

  static const List<String> _titles = [
    'MoneyNest',
    'Transactions',
    'Goals',
    'Analysis',
    'Profile',
  ];

  @override
  void initState() {
    super.initState();
    _expensesStream = _expenseService.expensesStream(widget.uid);
    _loadLocalProfilePhoto(widget.uid);
  }

  @override
  void didUpdateWidget(covariant MainNavigationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _expensesStream = _expenseService.expensesStream(widget.uid);
      _localProfilePhotoPath = null;
      _loadLocalProfilePhoto(widget.uid);
    }
  }

  Future<void> _loadLocalProfilePhoto(String uid) async {
    try {
      final path = await _profilePhotoStorage.photoPathFor(uid);
      if (mounted && uid == widget.uid) {
        setState(() => _localProfilePhotoPath = path);
      }
    } catch (error, stackTrace) {
      debugPrint('Could not load local profile photo: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _onLocalProfilePhotoChanged(String? path) {
    setState(() => _localProfilePhotoPath = path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE5E7EB),
      appBar: AppBar(
        title: Text(
          _titles[_selectedIndex],
          style: GoogleFonts.getFont(
            'Manrope',
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF182B59),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: StreamBuilder<List<Expense>>(
        stream: _expensesStream,
        builder: (context, snapshot) {
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData;
          final expenses = snapshot.data ?? const <Expense>[];
          final errorMessage = snapshot.hasError
              ? 'Could not load expenses. Please check your connection and make sure updated Firestore rules are deployed.'
              : null;

          final pages = [
            DashboardPage(
              uid: widget.uid,
              fullName:
                  (widget.profileData['fullName'] as String?) ??
                  'MoneyNest User',
              localProfilePhotoPath: _localProfilePhotoPath,
              monthlyIncome: widget.monthlyIncome,
              expenses: expenses,
              isLoadingExpenses: isLoading,
              expensesError: errorMessage,
            ),
            TransactionsPage(
              uid: widget.uid,
              expenses: expenses,
              isLoading: isLoading,
              errorMessage: errorMessage,
            ),
            GoalsPage(uid: widget.uid),
            AnalysisPage(
              expenses: expenses,
              isLoading: isLoading,
              errorMessage: errorMessage,
            ),
            ProfilePage(
              uid: widget.uid,
              profileData: widget.profileData,
              monthlyIncome: widget.monthlyIncome,
              localProfilePhotoPath: _localProfilePhotoPath,
              onLocalPhotoChanged: _onLocalProfilePhotoChanged,
            ),
          ];

          return IndexedStack(index: _selectedIndex, children: pages);
        },
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFE5E7EB),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return GoogleFonts.getFont(
              'Manrope',
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? const Color(0xFF182B59)
                  : const Color(0xFF374151),
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: isSelected
                  ? const Color(0xFF182B59)
                  : const Color(0xFF374151),
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Transactions',
            ),
            NavigationDestination(
              icon: Icon(Icons.flag_outlined),
              selectedIcon: Icon(Icons.flag),
              label: 'Goals',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Analysis',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
