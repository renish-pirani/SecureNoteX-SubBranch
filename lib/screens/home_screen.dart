import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/data_provider.dart';
import '../models/secure_entry.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_widgets.dart';
import 'add_entry_screen.dart';
import 'entry_detail_screen.dart';
import 'statistics_screen.dart';

/// Home screen that displays decrypted secure entries from SQLite database
/// Includes navigation, search, and entry management functionality
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  List<SecureEntry> _filteredEntries = [];
  bool _isSearching = false;
  int _selectedTabIndex = -1;

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: SecureEntryType.values.length + 1, vsync: this);
    _loadData();
  }

  void _loadData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dataProvider = Provider.of<DataProvider>(context, listen: false);
      dataProvider.loadAllEntries();
      // Add sample data in debug mode if no entries exist
      if (!const bool.fromEnvironment('dart.vm.product')) {
        dataProvider.addSampleData();
      }
    });
  }

  Future<void> _refreshData() async {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    await dataProvider.refresh();
  }

  Future<void> _refreshEntries() async {
    await _refreshData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _buildNewBody(),
      floatingActionButton: _buildSimpleAddButton(),
    );
  }

  Widget _buildNewBody() {
    return Consumer<DataProvider>(
      builder: (context, dataProvider, child) {
        return SafeArea(
          child: Column(
            children: [
              _buildSimpleHeader(),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshEntries,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeCard(),
                        const SizedBox(height: 20),
                        _buildQuickActionsGrid(),
                        const SizedBox(height: 20),
                        _buildMyVaultSection(dataProvider),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.refresh, color: AppTheme.primaryBlue),
              title: const Text('Refresh'),
              onTap: () {
                Navigator.pop(context);
                _handleMenuAction('refresh');
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.analytics, color: AppTheme.primaryPurple),
              title: const Text('Statistics'),
              onTap: () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const StatisticsScreen(),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppTheme.errorRed),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pop(context);
                _handleMenuAction('logout');
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Categories',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkGray,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: SecureEntryType.values.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildFilterChip('All', -1, Icons.apps);
                }
                final type = SecureEntryType.values[index - 1];
                return _buildFilterChip(
                  type.displayName,
                  index - 1,
                  _getIconData(type),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _getIconData(SecureEntryType type) {
    switch (type) {
      case SecureEntryType.personalNote:
        return Icons.note_alt;
      case SecureEntryType.loginCredentials:
        return Icons.login;
      case SecureEntryType.paymentCard:
        return Icons.credit_card;
      case SecureEntryType.identityDocument:
        return Icons.badge;
      case SecureEntryType.secureNote:
        return Icons.lock_outline;
      case SecureEntryType.bankAccount:
        return Icons.account_balance;
      case SecureEntryType.socialMedia:
        return Icons.share;
      case SecureEntryType.workCredentials:
        return Icons.work;
      case SecureEntryType.personalInfo:
        return Icons.person;
      case SecureEntryType.other:
        return Icons.folder;
    }
  }

  Widget _buildFilterChip(String label, int index, IconData icon) {
    final isSelected = _selectedTabIndex == index;
    final color = index == -1
        ? AppTheme.primaryBlue
        : Color(int.parse(SecureEntryType.values[index].colorHex.substring(1),
                radix: 16) +
            0xFF000000);

    return Container(
      width: 80,
      height: 70,
      margin: const EdgeInsets.only(right: 12),
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.1) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : AppTheme.lightGray,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? color.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.05),
                blurRadius: isSelected ? 8 : 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20,
                color: isSelected ? color : AppTheme.mediumGray,
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? color : AppTheme.mediumGray,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearchState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 300,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppTheme.mediumGray.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(
                  Icons.search_off,
                  size: 40,
                  color: AppTheme.mediumGray,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'No Results Found',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkGray,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'No entries match "${_searchController.text.length > 25 ? '${_searchController.text.substring(0, 25)}...' : _searchController.text}"',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.mediumGray,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: GradientButton(
                  text: 'Clear Search',
                  icon: Icons.clear,
                  onPressed: () {
                    _searchController.clear();
                    _performSearch('');
                  },
                  height: 48,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabView(DataProvider dataProvider) {
    List<SecureEntry> entries;

    if (_selectedTabIndex == -1) {
      entries = dataProvider.entries;
    } else {
      final type = SecureEntryType.values[_selectedTabIndex];
      entries = dataProvider.getEntriesByType(type);
    }

    if (entries.isEmpty) {
      return _buildEmptyFilterState();
    }

    return Expanded(
      child: RefreshIndicator(
        onRefresh: _refreshData,
        color: AppTheme.primaryBlue,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            return _buildEntryCard(entries[index]);
          },
        ),
      ),
    );
  }

  Widget _buildEmptyFilterState() {
    final typeName = _selectedTabIndex == -1
        ? 'entries'
        : SecureEntryType.values[_selectedTabIndex].displayName.toLowerCase();

    return Expanded(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 300,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.mediumGray.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Icon(
                    _selectedTabIndex == -1
                        ? Icons.folder_open
                        : Icons.filter_list_off,
                    size: 40,
                    color: AppTheme.mediumGray,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'No $typeName found',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.darkGray,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedTabIndex == -1
                      ? 'Start by adding your first secure entry to begin protecting your digital life'
                      : 'No entries of this type have been added yet',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppTheme.mediumGray,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: GradientButton(
                    text: 'Add Entry',
                    icon: Icons.add,
                    onPressed: _addNewEntry,
                    height: 48,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEntryCard(SecureEntry entry) {
    final color = Color(
        int.parse(entry.type.colorHex.substring(1), radix: 16) + 0xFF000000);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: AppTheme.cardGradient,
        borderRadius: AppTheme.cardRadius,
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: AppTheme.lightGray.withValues(alpha: 0.3),
          width: 0.5,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _viewEntry(entry),
          borderRadius: AppTheme.cardRadius,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        color.withValues(alpha: 0.9),
                        color,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      entry.type.icon,
                      style: const TextStyle(
                        fontSize: 24,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: AppTheme.darkGray,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: color.withValues(alpha: 0.2),
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              entry.type.displayName,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Updated ${_formatDate(entry.updatedAt)}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppTheme.mediumGray,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.lightGray.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: AppTheme.softShadow,
                  ),
                  child: PopupMenuButton<String>(
                    onSelected: (value) => _handleEntryAction(value, entry),
                    icon: const Icon(
                      Icons.more_vert,
                      color: AppTheme.mediumGray,
                      size: 18,
                    ),
                    padding: EdgeInsets.zero,
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.visibility,
                                size: 16, color: AppTheme.primaryBlue),
                            SizedBox(width: 8),
                            Text('View', style: TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit,
                                size: 16, color: AppTheme.primaryPurple),
                            SizedBox(width: 8),
                            Text('Edit', style: TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete,
                                color: AppTheme.errorRed, size: 16),
                            SizedBox(width: 8),
                            Text('Delete',
                                style: TextStyle(
                                    color: AppTheme.errorRed, fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    return CustomFAB(
      onPressed: _addNewEntry,
      icon: Icons.add_rounded,
      tooltip: 'Add New Entry',
    );
  }

  // Helper methods
  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _filteredEntries.clear();
      }
    });
  }

  void _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() {
        _filteredEntries.clear();
      });
      return;
    }

    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final results = await dataProvider.searchEntries(query);

    setState(() {
      _filteredEntries = results;
    });
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'refresh':
        final dataProvider = Provider.of<DataProvider>(context, listen: false);
        dataProvider.refresh();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Refreshing vault...'),
            backgroundColor: AppTheme.successGreen,
          ),
        );
        break;
      case 'statistics':
        _showStatistics();
        break;
      case 'logout':
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        _logout(authProvider);
        break;
    }
  }

  void _handleEntryAction(String action, SecureEntry entry) {
    switch (action) {
      case 'view':
        _viewEntry(entry);
        break;
      case 'edit':
        _editEntry(entry);
        break;
      case 'delete':
        _deleteEntry(entry);
        break;
    }
  }

  void _addNewEntry() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEntryScreen(),
      ),
    );

    // Refresh data if entry was added successfully
    if (result == true && mounted) {
      final dataProvider = Provider.of<DataProvider>(context, listen: false);
      dataProvider.refresh();
    }
  }

  void _viewEntry(SecureEntry entry) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EntryDetailScreen(entry: entry),
      ),
    );
  }

  void _editEntry(SecureEntry entry) async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEntryScreen(entryToEdit: entry),
      ),
    );

    // Refresh data if entry was updated successfully
    if (result == true && mounted) {
      final dataProvider = Provider.of<DataProvider>(context, listen: false);
      dataProvider.refresh();
    }
  }

  void _deleteEntry(SecureEntry entry) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Are you sure you want to delete "${entry.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              if (!mounted) return;

              final dataProvider =
                  Provider.of<DataProvider>(context, listen: false);
              final scaffoldMessenger = ScaffoldMessenger.of(context);

              final success = await dataProvider.deleteEntry(entry.id!);

              if (mounted) {
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(
                        success ? 'Entry deleted' : 'Failed to delete entry'),
                    backgroundColor: success ? Colors.green : Colors.red,
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showStatistics() {
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final stats = dataProvider.getStatistics();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Statistics'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Entries: ${stats['total']}'),
            Text('Added Today: ${stats['today']}'),
            Text('Added This Week: ${stats['thisWeek']}'),
            Text('Added This Month: ${stats['thisMonth']}'),
            const SizedBox(height: 16),
            const Text('By Type:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            ...SecureEntryType.values.map((type) => Text(
                  '${type.displayName}: ${stats['byType'][type] ?? 0}',
                )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _logout(AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              authProvider.logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  // New UI Components for better user experience
  Widget _buildSimpleHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppTheme.primaryBlue,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          const Text(
            'AccessVault',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => _showSearchDialog(),
            icon: const Icon(Icons.search, color: Colors.white),
          ),
          IconButton(
            onPressed: () => _showDrawer(),
            icon: const Icon(Icons.menu, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Your digital vault is secure and ready.',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: _buildActionCard(
                    'Add Password',
                    Icons.lock,
                    AppTheme.accentBlue,
                    () => _addNewEntryWithType(
                        SecureEntryType.loginCredentials))),
            const SizedBox(width: 12),
            Expanded(
                child: _buildActionCard(
                    'Add Note',
                    Icons.note,
                    AppTheme.accentGreen,
                    () => _addNewEntryWithType(SecureEntryType.personalNote))),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
                child: _buildActionCard(
                    'Add Card',
                    Icons.credit_card,
                    AppTheme.accentPurple,
                    () => _addNewEntryWithType(SecureEntryType.paymentCard))),
            const SizedBox(width: 12),
            Expanded(
                child: _buildActionCard('Statistics', Icons.analytics,
                    AppTheme.accentOrange, () => _navigateToStatistics())),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(
      String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyVaultSection(DataProvider dataProvider) {
    final entries = dataProvider.entries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Vault',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => _showAllEntries(),
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          _buildEmptyState()
        else
          ...entries.take(5).map((entry) => _buildSimpleEntryCard(entry)),
      ],
    );
  }

  Widget _buildSimpleEntryCard(SecureEntry entry) {
    return GestureDetector(
      onTap: () => _viewEntry(entry),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getEntryColor(entry.type).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _getEntryIcon(entry.type),
                color: _getEntryColor(entry.type),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    entry.type.displayName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppTheme.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppTheme.sectionBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.lock_outline,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          SizedBox(height: 16),
          Text(
            'Your vault is empty',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add your first entry to get started',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleAddButton() {
    return FloatingActionButton(
      onPressed: _addNewEntry,
      backgroundColor: AppTheme.primaryBlue,
      child: const Icon(Icons.add, color: Colors.white),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Vault'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search entries...',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            _performSearch(value);
          },
          onSubmitted: (value) {
            Navigator.of(context).pop();
            if (value.isNotEmpty) {
              _navigateToSearchResults(value);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.lightGray,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'AccessVault Menu',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    _buildMenuOption(
                      icon: Icons.analytics,
                      title: 'Statistics',
                      subtitle: 'View vault analytics',
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToStatistics();
                      },
                    ),
                    _buildMenuOption(
                      icon: Icons.help,
                      title: 'Help & Support',
                      subtitle: 'Get help and support',
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToHelp();
                      },
                    ),
                    _buildMenuOption(
                      icon: Icons.info,
                      title: 'About',
                      subtitle: 'App version and info',
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToAbout();
                      },
                    ),
                    _buildMenuOption(
                      icon: Icons.logout,
                      title: 'Logout',
                      subtitle: 'Sign out securely',
                      onTap: () {
                        Navigator.pop(context);
                        _showLogoutConfirmation();
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllEntries() {
    // Navigate to all entries view - could show a full list screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('All Entries'),
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
          ),
          body: Consumer<DataProvider>(
            builder: (context, dataProvider, child) {
              final entries = dataProvider.entries;
              if (entries.isEmpty) {
                return const Center(
                  child: Text('No entries found'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                itemBuilder: (context, index) {
                  return _buildSimpleEntryCard(entries[index]);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _navigateToStatistics() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StatisticsScreen()),
    );
  }

  void _navigateToSearchResults(String query) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('Search: "$query"'),
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
          ),
          body: Consumer<DataProvider>(
            builder: (context, dataProvider, child) {
              final filteredEntries = dataProvider.entries
                  .where((entry) =>
                      entry.title.toLowerCase().contains(query.toLowerCase()) ||
                      entry.content.toLowerCase().contains(query.toLowerCase()))
                  .toList();

              if (filteredEntries.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.search_off,
                        size: 64,
                        color: AppTheme.textTertiary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No results found for "$query"',
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredEntries.length,
                itemBuilder: (context, index) {
                  return _buildSimpleEntryCard(filteredEntries[index]);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Color _getEntryColor(SecureEntryType type) {
    switch (type) {
      case SecureEntryType.loginCredentials:
        return AppTheme.accentBlue;
      case SecureEntryType.personalNote:
        return AppTheme.accentGreen;
      case SecureEntryType.paymentCard:
        return AppTheme.accentPurple;
      case SecureEntryType.identityDocument:
        return AppTheme.accentOrange;
      case SecureEntryType.secureNote:
        return AppTheme.accentTeal;
      case SecureEntryType.bankAccount:
        return AppTheme.accentBlue;
      case SecureEntryType.socialMedia:
        return AppTheme.accentRed;
      case SecureEntryType.workCredentials:
        return AppTheme.primaryBlue;
      case SecureEntryType.personalInfo:
        return AppTheme.accentGreen;
      case SecureEntryType.other:
        return AppTheme.mediumGray;
    }
  }

  IconData _getEntryIcon(SecureEntryType type) {
    switch (type) {
      case SecureEntryType.loginCredentials:
        return Icons.login;
      case SecureEntryType.personalNote:
        return Icons.note_alt;
      case SecureEntryType.paymentCard:
        return Icons.credit_card;
      case SecureEntryType.identityDocument:
        return Icons.badge;
      case SecureEntryType.secureNote:
        return Icons.lock_outline;
      case SecureEntryType.bankAccount:
        return Icons.account_balance;
      case SecureEntryType.socialMedia:
        return Icons.share;
      case SecureEntryType.workCredentials:
        return Icons.work;
      case SecureEntryType.personalInfo:
        return Icons.person;
      case SecureEntryType.other:
        return Icons.folder;
    }
  }

  Widget _buildMenuOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppTheme.primaryBlue.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: AppTheme.primaryBlue,
          size: 24,
        ),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 14,
          color: AppTheme.textSecondary,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: AppTheme.textTertiary,
      ),
      onTap: onTap,
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text(
            'Are you sure you want to logout? You will need to authenticate again to access your vault.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              authProvider.logout();
            },
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _addNewEntryWithType(SecureEntryType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEntryScreen(
          initialType: type,
        ),
      ),
    );
  }

  void _navigateToHelp() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Help & Support'),
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHelpCard(
                  'Getting Started',
                  'Learn how to use AccessVault',
                  Icons.play_circle_outline,
                  () => _showHelpDialog(
                      'Getting Started',
                      'Welcome to AccessVault!\n\n'
                          '1. Tap the + button to add new entries\n'
                          '2. Use Quick Actions for common entry types\n'
                          '3. Search your vault using the search icon\n'
                          '4. Access settings through the menu\n\n'
                          'Your data is encrypted with AES 256-bit encryption.'),
                ),
                _buildHelpCard(
                  'Security Features',
                  'Learn about encryption and biometrics',
                  Icons.security,
                  () => _showHelpDialog(
                      'Security Features',
                      'AccessVault uses military-grade security:\n\n'
                          '• AES 256-bit encryption\n'
                          '• Biometric authentication\n'
                          '• Secure local storage\n'
                          '• No cloud storage by default\n\n'
                          'Your master password is never stored.'),
                ),
                _buildHelpCard(
                  'Entry Types',
                  'Different types of data you can store',
                  Icons.folder,
                  () => _showHelpDialog(
                      'Entry Types',
                      'AccessVault supports multiple entry types:\n\n'
                          '• Login Credentials - Usernames and passwords\n'
                          '• Personal Notes - Private text notes\n'
                          '• Payment Cards - Credit/debit card info\n'
                          '• Identity Documents - ID and passport info\n'
                          '• Bank Accounts - Banking information\n'
                          '• And more...'),
                ),
                _buildHelpCard(
                  'Contact Support',
                  'Get help from our team',
                  Icons.support_agent,
                  () => _showHelpDialog(
                      'Contact Support',
                      'Need help? Contact us:\n\n'
                          'Email: support@accessvault.com\n'
                          'Website: www.accessvault.com\n\n'
                          'We typically respond within 24 hours.'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToAbout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('About AccessVault'),
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: Colors.white,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 32),
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(
                    Icons.security,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'AccessVault',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your Personal Digital Fortress',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 32),
                _buildInfoRow('Version', '1.0.0'),
                _buildInfoRow('Build', '2024.01.15'),
                _buildInfoRow('Encryption', 'AES 256-bit'),
                _buildInfoRow('Platform', 'Flutter'),
                const SizedBox(height: 32),
                const Text(
                  'Developed with ❤️ for your security and privacy',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppTheme.textTertiary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHelpCard(
      String title, String subtitle, IconData icon, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primaryBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppTheme.primaryBlue),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
