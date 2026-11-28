import 'package:flutter/material.dart';
import 'database_helper.dart';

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

  // Search saved meal plans using a selected date.
  Future<void> searchByDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date == null || !mounted) return;

    setState(() {
      searchDate = date.toIso8601String().substring(0, 10);
      plansFuture =
          DatabaseHelper.instance.getPlansByDate(searchDate!);
    });
  }

  // Remove the date filter and display all plans.
  void showAllPlans() {
    setState(() {
      searchDate = null;
      plansFuture = DatabaseHelper.instance.getOrderPlans();
    });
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
                Text(
                  'Meal Plan #${plan['id']}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                Text('Date: ${plan['date']}'),
                Text('Budget: ₦${plan['budget']}'),
                const Divider(),
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item['food_name']} x${item['quantity']}',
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