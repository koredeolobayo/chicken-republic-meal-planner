import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'edit_plan_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<Map<String, dynamic>>> plansFuture;
  String? searchDate;

  @override
  void initState() {
    super.initState();
    plansFuture = DatabaseHelper.instance.getOrderPlans();
  }

  // Refresh plans while preserving the current date filter.
  void refreshPlans() {
    setState(() {
      plansFuture = searchDate == null
          ? DatabaseHelper.instance.getOrderPlans()
          : DatabaseHelper.instance.getPlansByDate(searchDate!);
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Search meal plans by date.
  Future<void> searchByDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) return;

    searchDate = date.toIso8601String().substring(0, 10);
    refreshPlans();
  }

  void showAllPlans() {
    searchDate = null;
    refreshPlans();
  }

  // Open the editing screen for an existing meal plan.
  Future<void> editPlan(
    Map<String, dynamic> plan,
    List<Map<String, dynamic>> items,
  ) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditPlanPage(
          plan: plan,
          items: items,
        ),
      ),
    );

    if (updated == true && mounted) {
      showAllPlans();
      showMessage('Meal plan updated successfully.');
    }
  }

  // Confirm and delete a saved meal plan.
  Future<void> deletePlan(Map<String, dynamic> plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Meal Plan'),
          content: Text(
            'Delete meal plan #${plan['id']} '
            'for ${plan['date']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.instance.deleteOrderPlan(plan['id']);

      if (!mounted) return;

      refreshPlans();
      showMessage('Meal plan deleted successfully.');
    } catch (error) {
      if (!mounted) return;

      showMessage('Unable to delete meal plan.');
    }
  }

  Widget buildPlanCard(Map<String, dynamic> plan) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DatabaseHelper.instance.getOrderItems(plan['id']),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Unable to load order items.');
        }

        if (!snapshot.hasData) {
          return const LinearProgressIndicator();
        }

        final items = snapshot.data!;
        int total = 0;

        for (final item in items) {
          total += (item['price'] as int) *
              (item['quantity'] as int);
        }

        return Card(
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Meal Plan #${plan['id']}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit Meal Plan',
                      onPressed: () => editPlan(plan, items),
                      icon: const Icon(
                        Icons.edit,
                        color: Colors.blue,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete Meal Plan',
                      onPressed: () => deletePlan(plan),
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),

                Text('Date: ${plan['date']}'),
                Text('Budget: ₦${plan['budget']}'),

                const Divider(),

                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['food_name']} '
                            'x${item['quantity']}',
                          ),
                        ),
                        Text(
                          '₦${item['price'] * item['quantity']}',
                        ),
                      ],
                    ),
                  ),
                ),

                const Divider(),

                Text(
                  'Total: ₦$total',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  'Remaining: ₦${plan['budget'] - total}',
                  style: const TextStyle(color: Colors.green),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal Plan History'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.yellow,
            padding: const EdgeInsets.all(16),
            child: Text(
              searchDate == null
                  ? 'All Saved Meal Plans'
                  : 'Results for $searchDate',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: searchByDate,
                  icon: const Icon(Icons.search),
                  label: const Text('Search by Date'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: showAllPlans,
                  child: const Text('Show All'),
                ),
              ],
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: plansFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load meal plans.'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final plans = snapshot.data!;

                if (plans.isEmpty) {
                  return Center(
                    child: Text(
                      searchDate == null
                          ? 'No saved meal plans.'
                          : 'No meal plans found for $searchDate.',
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: plans.length,
                  itemBuilder: (context, index) {
                    return buildPlanCard(plans[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}