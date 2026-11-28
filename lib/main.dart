import 'menu_page.dart';
import 'history_page.dart';

import 'package:flutter/material.dart';

import 'database_helper.dart';

void main() {
  runApp(const ChickenRepublicApp());
}

class ChickenRepublicApp extends StatelessWidget {
  const ChickenRepublicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chicken Republic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final budgetController = TextEditingController();
  final Map<int, int> selectedFoods = {};

  late Future<List<Map<String, dynamic>>> foodsFuture;

  DateTime selectedDate = DateTime.now();
  int budget = 0;
  int total = 0;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    foodsFuture = DatabaseHelper.instance.getFoods();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  String get formattedDate => selectedDate.toIso8601String().substring(0, 10);

  // Allow the user to select a meal plan date.
  Future<void> selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (date != null && mounted) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  // Display feedback to the user.
  void showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Validate and apply the daily budget.
  void setBudget() {
    final amount = int.tryParse(budgetController.text.trim());

    if (amount == null || amount <= 0) {
      showMessage('Enter a valid budget.');
      return;
    }

    if (amount < total) {
      showMessage('Budget cannot be below the selected total.');
      return;
    }

    setState(() {
      budget = amount;
    });

    FocusScope.of(context).unfocus();
    showMessage('Daily budget updated.');
  }

  // Prevent selections that exceed the daily budget.
  void addFood(Map<String, dynamic> food) {
    final int id = food['id'];
    final int price = food['price'];

    if (budget <= 0) {
      showMessage('Set your daily budget first.');
      return;
    }

    if (total + price > budget) {
      showMessage('Cannot add item: daily budget exceeded!');
      return;
    }

    setState(() {
      selectedFoods[id] = (selectedFoods[id] ?? 0) + 1;
      total += price;
    });
  }

  // Remove one quantity of a selected food item.
  void removeFood(Map<String, dynamic> food) {
    final int id = food['id'];
    final int price = food['price'];
    final quantity = selectedFoods[id] ?? 0;

    if (quantity == 0) return;

    setState(() {
      if (quantity == 1) {
        selectedFoods.remove(id);
      } else {
        selectedFoods[id] = quantity - 1;
      }

      total -= price;
    });
  }

  // Validate and save the selected meal plan.
  Future<void> savePlan() async {
    if (isSaving) return;

    if (budget <= 0 || selectedFoods.isEmpty) {
      showMessage('Set a budget and select food items first.');
      return;
    }

    if (total > budget) {
      showMessage('Selected total exceeds the budget.');
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final foods = await foodsFuture;
      final items = <Map<String, dynamic>>[];

      for (final food in foods) {
        final quantity = selectedFoods[food['id']] ?? 0;

        if (quantity > 0) {
          items.add({
            'food_name': food['name'],
            'price': food['price'],
            'quantity': quantity,
          });
        }
      }

      final orderId = await DatabaseHelper.instance.saveOrderPlan(
        formattedDate,
        budget,
        items,
      );

      if (!mounted) return;

      setState(() {
        selectedFoods.clear();
        total = 0;
      });

      showMessage('Meal plan #$orderId saved successfully!');
    } catch (error) {
      if (!mounted) return;

      showMessage('Unable to save meal plan.');
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chicken Republic'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Manage Menu',
            icon: const Icon(Icons.restaurant_menu),
            onPressed: isSaving
                ? null
                : () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MenuPage()),
                    );

                    if (!mounted) return;

                    setState(() {
                      selectedFoods.clear();
                      total = 0;
                      foodsFuture = DatabaseHelper.instance.getFoods();
                    });
                  },
          ),
          IconButton(
            tooltip: 'Meal Plan History',
            icon: const Icon(Icons.history),
            onPressed: isSaving
                ? null
                : () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HistoryPage(),
                      ),
                    );
                  },
          ),
        ],
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ElevatedButton.icon(
            onPressed: isSaving ? null : savePlan,
            icon: const Icon(Icons.save),
            label: Text(isSaving ? 'Saving...' : 'Save Meal Plan'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
        ),
      ),

      body: AbsorbPointer(
        absorbing: isSaving,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.yellow,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 65,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Daily Meal Planner',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: budgetController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Daily Budget (₦)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: setBudget,
                    child: const Text('Set Budget'),
                  ),
                ],
              ),
            ),

            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: Text('Date: $formattedDate'),
              trailing: TextButton(
                onPressed: selectDate,
                child: const Text('Select Date'),
              ),
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Colors.red.shade50,
              child: Column(
                children: [
                  Text('Budget: ₦$budget'),
                  Text('Selected Total: ₦$total'),
                  Text(
                    'Remaining: ₦${budget - total}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: foodsFuture,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final foods = snapshot.data!;

                  return ListView.builder(
                    itemCount: foods.length,
                    itemBuilder: (context, index) {
                      final food = foods[index];
                      final quantity = selectedFoods[food['id']] ?? 0;

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: ListTile(
                          title: Text(food['name']),
                          subtitle: Text('₦${food['price']}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: quantity > 0
                                    ? () => removeFood(food)
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text('$quantity'),
                              IconButton(
                                onPressed: () => addFood(food),
                                icon: const Icon(
                                  Icons.add_circle,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
