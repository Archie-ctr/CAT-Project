import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Study Planner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.light,
        ),
      ),
      home: const StudyPlannerHome(),
    );
  }
}

// Database Helper
class DatabaseHelper {
  static const String _base = 'http://localhost/studyplanner/api.php';

  static Future<int> insertGoal(String subject, int hours, String priority, String? deadline) async {
    final res = await http.post(
      Uri.parse(_base),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'subject': subject,
        'hours': hours,
        'priority': priority,
        'deadline': deadline,
      }),
    );
    return jsonDecode(res.body)['id'];
  }

  static Future<List<Map<String, dynamic>>> getAllGoals() async {
    final res = await http.get(Uri.parse(_base));
    return List<Map<String, dynamic>>.from(jsonDecode(res.body));
  }

  static Future<void> updateGoalDone(int id, bool done) async {
    await http.put(
      Uri.parse('$_base?id=$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'done': done ? 1 : 0}),
    );
  }

  static Future<void> updateHoursStudied(int id, int hoursStudied) async {
    await http.put(
      Uri.parse('$_base?id=$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'hours_studied': hoursStudied}),
    );
  }

  static Future<void> updateGoal(int id, String subject, int hours, String priority, String? deadline) async {
    await http.put(
      Uri.parse('$_base?id=$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'subject': subject,
        'hours': hours,
        'priority': priority,
        'deadline': deadline,
      }),
    );
  }

  static Future<void> deleteGoal(int id) async {
    await http.delete(Uri.parse('$_base?id=$id'));
  }
}

enum Priority { high, medium, low }

extension PriorityExtension on Priority {
  String get label {
    switch (this) {
      case Priority.high:
        return 'High';
      case Priority.medium:
        return 'Medium';
      case Priority.low:
        return 'Low';
    }
  }

  Color get color {
    switch (this) {
      case Priority.high:
        return Colors.red;
      case Priority.medium:
        return Colors.orange;
      case Priority.low:
        return Colors.green;
    }
  }

  static Priority fromString(String value) {
    switch (value.toLowerCase()) {
      case 'high':
        return Priority.high;
      case 'medium':
        return Priority.medium;
      default:
        return Priority.low;
    }
  }
}

class StudyPlannerHome extends StatefulWidget {
  const StudyPlannerHome({super.key});

  @override
  State<StudyPlannerHome> createState() => _StudyPlannerHomeState();
}

class _StudyPlannerHomeState extends State<StudyPlannerHome> {
  final List<Map<String, dynamic>> _goals = [];
  List<Map<String, dynamic>> _filteredGoals = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filterPriority = 'All';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadGoalsFromDatabase();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGoalsFromDatabase() async {
    try {
      final List<Map<String, dynamic>> rows = await DatabaseHelper.getAllGoals();
      
      if (mounted) {
        setState(() {
          _goals.clear();
          for (var row in rows) {
            _goals.add({
              'id': int.parse(row['id'].toString()),
              'subject': row['subject'],
              'hours': int.parse(row['hours'].toString()),
              'done': row['done'].toString() == '1',
              'priority': row['priority'] ?? 'low',
              'deadline': row['deadline'],
              'hoursStudied': int.tryParse(row['hours_studied']?.toString() ?? '0') ?? 0,
            });
          }
          _sortGoals();
          _applyFilters();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar('Error loading goals: $e', isError: true);
      }
    }
  }

  void _sortGoals() {
    _goals.sort((a, b) {
      if (a['done'] != b['done']) return a['done'] ? 1 : -1;
      final priorityOrder = {'high': 0, 'medium': 1, 'low': 2};
      final aPriority = priorityOrder[a['priority']] ?? 2;
      final bPriority = priorityOrder[b['priority']] ?? 2;
      return aPriority.compareTo(bPriority);
    });
  }

  void _applyFilters() {
    setState(() {
      _filteredGoals = _goals.where((goal) {
        final matchesSearch = _searchQuery.isEmpty ||
            goal['subject'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
        final matchesPriority = _filterPriority == 'All' ||
            goal['priority'].toString().toLowerCase() == _filterPriority.toLowerCase();
        return matchesSearch && matchesPriority;
      }).toList();
    });
  }

  void _onSearch(String query) {
    setState(() => _searchQuery = query);
    _applyFilters();
  }

  void _onFilterChange(String priority) {
    setState(() => _filterPriority = priority);
    _applyFilters();
  }

  void _onToggleDone(int index) async {
    final goal = _filteredGoals[index];
    if (!goal.containsKey('id')) return;
    
    final bool newDoneStatus = !goal['done'];
    final int id = goal['id'];

    try {
      await DatabaseHelper.updateGoalDone(id, newDoneStatus);
      
      if (mounted) {
        setState(() {
          _goals.firstWhere((g) => g['id'] == id)['done'] = newDoneStatus;
          _sortGoals();
          _applyFilters();
        });
        _showSnackBar(newDoneStatus ? 'Goal completed! 🎉' : 'Goal marked as unfinished');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error updating goal: $e', isError: true);
      }
    }
  }

  void _onLogHours(int index) async {
    final goal = _filteredGoals[index];
    if (!goal.containsKey('id')) return;

    final controller = TextEditingController(
      text: goal['hoursStudied'].toString(),
    );

    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Studied Hours'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Hours studied',
            hintText: 'e.g., 3',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final val = int.tryParse(controller.text.trim());
              if (val != null && val >= 0) Navigator.pop(context, val);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (result == null || !mounted) return;

    try {
      await DatabaseHelper.updateHoursStudied(goal['id'], result);
      setState(() {
        _goals.firstWhere((g) => g['id'] == goal['id'])['hoursStudied'] = result;
        _applyFilters();
      });
      _showSnackBar('Hours updated!');
    } catch (e) {
      _showSnackBar('Error updating hours: $e', isError: true);
    }
  }

  void _onDeleteGoal(int index) async {
    final goal = _filteredGoals[index];
    if (!goal.containsKey('id')) return;
    
    final bool? confirmed = await _showDeleteConfirmDialog(goal['subject']);
    if (confirmed != true) return;
    
    final int id = goal['id'];

    try {
      await DatabaseHelper.deleteGoal(id);
      
      if (mounted) {
        setState(() {
          _goals.removeWhere((g) => g['id'] == id);
          _applyFilters();
        });
        _showSnackBar('Goal deleted');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error deleting goal: $e', isError: true);
      }
    }
  }

  void _onEditGoal(int index) async {
    final goal = _filteredGoals[index];
    if (!goal.containsKey('id')) return;
    
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => AddGoalScreen(goalToEdit: goal),
      ),
    );

    if (result != null && mounted) {
      try {
        await DatabaseHelper.updateGoal(
          goal['id'],
          result['subject'],
          result['hours'],
          result['priority'],
          result['deadline'],
        );
        
        setState(() {
          final idx = _goals.indexWhere((g) => g['id'] == goal['id']);
          if (idx != -1) {
            _goals[idx]['subject'] = result['subject'];
            _goals[idx]['hours'] = result['hours'];
            _goals[idx]['priority'] = result['priority'];
            _goals[idx]['deadline'] = result['deadline'];
          }
          _sortGoals();
          _applyFilters();
        });
        
        _showSnackBar('Goal updated');
      } catch (e) {
        _showSnackBar('Error updating goal: $e', isError: true);
      }
    }
  }

  void _onAddGoal() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddGoalScreen()),
    );

    if (result != null && mounted) {
      try {
        final int newId = await DatabaseHelper.insertGoal(
          result['subject'],
          result['hours'],
          result['priority'],
          result['deadline'],
        );

        setState(() {
          _goals.add({
            'id': newId,
            'subject': result['subject'],
            'hours': result['hours'],
            'done': false,
            'priority': result['priority'],
            'deadline': result['deadline'],
            'hoursStudied': 0,
          });
          _sortGoals();
          _applyFilters();
        });

        _showSnackBar('Goal added successfully!');
      } catch (e) {
        _showSnackBar('Error adding goal: $e', isError: true);
      }
    }
  }

  Future<bool?> _showDeleteConfirmDialog(String subject) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "$subject"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF6366F1),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  String get _greeting {
    // Rwanda is UTC+2
    final rwandaTime = DateTime.now().toUtc().add(const Duration(hours: 2));
    final hour = rwandaTime.hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  int get totalGoals => _goals.length;
  int get totalHours => _goals.fold(0, (sum, item) => sum + (item['hours'] as int));
  int get completedGoals => _goals.where((item) => item['done'] == true).length;
  int get totalHoursStudied => _goals.fold(0, (sum, item) => sum + ((item['hoursStudied'] ?? 0) as int));

  double get completionPercentage =>
      totalGoals == 0 ? 0.0 : (completedGoals / totalGoals) * 100;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          _buildStatsCard(),
          _buildSearchFilterBar(),
          _buildGoalsList(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onAddGoal,
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add, size: 22),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    _greeting,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'My Study Planner',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      backgroundColor: const Color(0xFF6366F1),
    );
  }

  Widget _buildStatsCard() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Card(
          elevation: 2,
          shadowColor: const Color(0xFF6366F1).withAlpha(51),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatItem(label: 'Goals', value: '$totalGoals', icon: Icons.flag, color: const Color(0xFF6366F1)),
                    _StatItem(label: 'Planned', value: '${totalHours}h', icon: Icons.schedule, color: Colors.orange),
                    _StatItem(label: 'Studied', value: '${totalHoursStudied}h', icon: Icons.trending_up, color: Colors.green),
                    _StatItem(label: 'Done', value: '$completedGoals', icon: Icons.check_circle, color: Colors.teal),
                  ],
                ),
                const SizedBox(height: 10),
                _buildProgressBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Overall Progress', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey)),
            Text(
              '${completionPercentage.toStringAsFixed(0)}%',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: completionPercentage == 100 ? Colors.green : const Color(0xFF6366F1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: completionPercentage / 100,
            minHeight: 8,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(
              completionPercentage == 100 ? Colors.green : const Color(0xFF6366F1),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchFilterBar() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _onSearch,
              decoration: InputDecoration(
                hintText: 'Search goals...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    isSelected: _filterPriority == 'All',
                    onTap: () => _onFilterChange('All'),
                  ),
                  _FilterChip(
                    label: 'High',
                    isSelected: _filterPriority == 'high',
                    onTap: () => _onFilterChange('high'),
                    color: Colors.red,
                  ),
                  _FilterChip(
                    label: 'Medium',
                    isSelected: _filterPriority == 'medium',
                    onTap: () => _onFilterChange('medium'),
                    color: Colors.orange,
                  ),
                  _FilterChip(
                    label: 'Low',
                    isSelected: _filterPriority == 'low',
                    onTap: () => _onFilterChange('low'),
                    color: Colors.green,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsList() {
    if (_isLoading) {
      return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
    }

    if (_filteredGoals.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment_turned_in_outlined, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text(
                  _goals.isEmpty ? 'No goals yet!' : 'No matching goals',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[600]),
                ),
                const SizedBox(height: 6),
                Text(
                  _goals.isEmpty ? 'Tap the button below to add your first study goal' : 'Try adjusting your search or filter',
                  style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final goal = _filteredGoals[index];
            return _GoalCard(
              goal: goal,
              onToggle: () => _onToggleDone(index),
              onEdit: () => _onEditGoal(index),
              onDelete: () => _onDeleteGoal(index),
              onLogHours: () => _onLogHours(index),
            );
          },
          childCount: _filteredGoals.length,
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatItem({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withAlpha(26), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;

  const _FilterChip({required this.label, required this.isSelected, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: isSelected,
        onSelected: (_) => onTap(),
        selectedColor: (color ?? const Color(0xFF6366F1)).withAlpha(51),
        checkmarkColor: color ?? const Color(0xFF6366F1),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        labelStyle: TextStyle(
          fontSize: 12,
          color: isSelected ? (color ?? const Color(0xFF6366F1)) : Colors.grey[700],
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final Map<String, dynamic> goal;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onLogHours;

  const _GoalCard({required this.goal, required this.onToggle, required this.onEdit, required this.onDelete, required this.onLogHours});

  IconData _getSubjectIcon(String subject) {
    final s = subject.toLowerCase();
    if (s.contains('math')) return Icons.calculate;
    if (s.contains('science') || s.contains('physics') || s.contains('chemistry') || s.contains('biology')) return Icons.science;
    if (s.contains('history')) return Icons.history_edu;
    if (s.contains('english') || s.contains('language') || s.contains('literature')) return Icons.menu_book;
    if (s.contains('art') || s.contains('draw') || s.contains('paint')) return Icons.palette;
    if (s.contains('music')) return Icons.music_note;
    if (s.contains('computer') || s.contains('programming') || s.contains('code')) return Icons.computer;
    if (s.contains('geography')) return Icons.public;
    if (s.contains('econom') || s.contains('business')) return Icons.trending_up;
    return Icons.book;
  }

  @override
  Widget build(BuildContext context) {
    final subject = goal['subject'];
    final hours = goal['hours'];
    final hoursStudied = goal['hoursStudied'] ?? 0;
    final isDone = goal['done'];
    final priority = PriorityExtension.fromString(goal['priority'] ?? 'low');
    final deadline = goal['deadline'];
    final progress = hours > 0 ? (hoursStudied / hours).clamp(0.0, 1.0) : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 2,
        shadowColor: Colors.black12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border(
              left: BorderSide(color: priority.color, width: 3),
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1).withAlpha(26),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(_getSubjectIcon(subject), color: const Color(0xFF6366F1), size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              subject,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isDone ? Colors.grey : Colors.black87,
                                decoration: isDone ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(Icons.schedule, size: 12, color: Colors.grey[500]),
                                const SizedBox(width: 3),
                                Text(
                                  '$hoursStudied / $hours hrs',
                                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: isDone ? Colors.green : Colors.grey,
                          size: 22,
                        ),
                        onPressed: onToggle,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress >= 1.0 ? Colors.green : const Color(0xFF6366F1),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _PriorityBadge(priority: priority),
                      if (deadline != null && deadline.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _DeadlineBadge(deadline: deadline),
                      ],
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.timer_outlined, size: 18, color: Colors.green),
                        onPressed: onLogHours,
                        tooltip: 'Log Hours',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: Colors.blue),
                        onPressed: onEdit,
                        tooltip: 'Edit',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: onDelete,
                        tooltip: 'Delete',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final Priority priority;

  const _PriorityBadge({required this.priority});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: priority.color.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag, size: 10, color: priority.color),
          const SizedBox(width: 3),
          Text(
            priority.label,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: priority.color),
          ),
        ],
      ),
    );
  }
}

class _DeadlineBadge extends StatelessWidget {
  final String deadline;

  const _DeadlineBadge({required this.deadline});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.blue.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today, size: 10, color: Colors.blue),
          const SizedBox(width: 3),
          Text(
            deadline,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.blue),
          ),
        ],
      ),
    );
  }
}

// Add/Edit Goal Screen
class AddGoalScreen extends StatefulWidget {
  final Map<String, dynamic>? goalToEdit;

  const AddGoalScreen({super.key, this.goalToEdit});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  late TextEditingController _subjectController;
  late TextEditingController _hoursController;
  late TextEditingController _deadlineController;
  String? _subjectError;
  String? _hoursError;
  Priority _selectedPriority = Priority.medium;

  bool get _isEditing => widget.goalToEdit != null;

  @override
  void initState() {
    super.initState();
    final goal = widget.goalToEdit;
    _subjectController = TextEditingController(text: goal?['subject'] ?? '');
    _hoursController = TextEditingController(text: goal?['hours']?.toString() ?? '');
    _deadlineController = TextEditingController(text: goal?['deadline'] ?? '');
    if (goal != null) {
      _selectedPriority = PriorityExtension.fromString(goal['priority'] ?? 'medium');
    }
  }

  void _onSave() {
    final subjectText = _subjectController.text.trim();
    final hoursText = _hoursController.text.trim();
    final deadlineText = _deadlineController.text.trim();

    setState(() {
      _subjectError = null;
      _hoursError = null;
    });

    bool isValid = true;

    if (subjectText.isEmpty) {
      setState(() => _subjectError = 'Subject name cannot be empty');
      isValid = false;
    }

    if (hoursText.isEmpty) {
      setState(() => _hoursError = 'Hours cannot be empty');
      isValid = false;
    } else {
      final int? hoursVal = int.tryParse(hoursText);
      if (hoursVal == null) {
        setState(() => _hoursError = 'Please enter a valid number');
        isValid = false;
      } else if (hoursVal <= 0) {
        setState(() => _hoursError = 'Hours must be greater than zero');
        isValid = false;
      }
    }

    if (isValid) {
      Navigator.pop(context, {
        'subject': subjectText,
        'hours': int.parse(hoursText),
        'priority': _selectedPriority.label.toLowerCase(),
        'deadline': deadlineText.isNotEmpty ? deadlineText : null,
      });
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _hoursController.dispose();
    _deadlineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 90,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
            title: Text(
              _isEditing ? 'Edit Goal' : 'Add Goal',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
            ),
            backgroundColor: const Color(0xFF6366F1),
            foregroundColor: Colors.white,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _subjectController,
                    decoration: InputDecoration(
                      labelText: 'Subject Name',
                      hintText: 'e.g., Mathematics',
                      errorText: _subjectError,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
                      ),
                      prefixIcon: const Icon(Icons.book, size: 20),
                      filled: true,
                      fillColor: Colors.grey[50],
                      isDense: true,
                    ),
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _hoursController,
                    decoration: InputDecoration(
                      labelText: 'Study Hours',
                      hintText: 'e.g., 10',
                      errorText: _hoursError,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
                      ),
                      prefixIcon: const Icon(Icons.timer, size: 20),
                      filled: true,
                      fillColor: Colors.grey[50],
                      isDense: true,
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _deadlineController,
                    decoration: InputDecoration(
                      labelText: 'Deadline (Optional)',
                      hintText: 'e.g., Dec 15',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
                      ),
                      prefixIcon: const Icon(Icons.calendar_today, size: 20),
                      filled: true,
                      fillColor: Colors.grey[50],
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Priority', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Row(
                    children: Priority.values.map((priority) {
                      final isSelected = _selectedPriority == priority;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: priority != Priority.low ? 8 : 0,
                          ),
                          child: InkWell(
                            onTap: () => setState(() => _selectedPriority = priority),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: isSelected ? priority.color.withAlpha(26) : Colors.grey[50],
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected ? priority.color : Colors.grey[300]!,
                                  width: isSelected ? 2 : 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.flag,
                                    size: 18,
                                    color: isSelected ? priority.color : Colors.grey,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    priority.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected ? priority.color : Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 2,
                    ),
                    child: Text(
                      _isEditing ? 'Update Goal' : 'Save Goal',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(fontSize: 14, color: Colors.grey)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}