import 'package:flutter/material.dart';
import 'database_helper.dart';

class EditPlanPage extends StatefulWidget {
  final Map<String, dynamic> plan;
  final List<Map<String, dynamic>> items;

  const EditPlanPage({
    super.key,
    required this.plan,
    required this.items,
  });

  @override
  State<EditPlanPage> createState() => _EditPlanPageState();
}

class _EditPlanPageState extends State<EditPlanPage> {
  late TextEditingController budgetController;
  late DateTime selectedDate;
  late List<Map<String, dynamic>> selectedItems;
  late Future<List<Map<String, dynamic>>> foodsFuture;

  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    budgetController = TextEditingController(
      text: widget.plan['budget'].toString(),
    );

    selectedDate = DateTime.parse(widget.plan['date']);

    selectedItems = widget.items
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    foodsFuture = DatabaseHelper.instance.getFoods();
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  int get budget =>
      int.tryParse(budgetController.text.trim()) ?? 0;

  int get total {
    int amount = 0;

    for (final item in selectedItems) {
      amount += (item['price'] as int) *
          (item['quantity'] as int);
    }

    return amount;
  }

  String get formattedDate =>
      selectedDate.toIso8601String().substring(0, 10);

  void showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Change the saved meal plan date.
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

  // Add food without exceeding the updated budget.
  void addFood(Map<String, dynamic> food) {
    final price = food['price'] as int;

    if (budget <= 0 || total + price > budget) {
      showMessage('Cannot add item: daily budget exceeded!');
      return;
    }

    final index = selectedItems.indexWhere(
      (item) =>
          item['food_name'] == food['name'] &&
          item['price'] == food['price'],
    );

    setState(() {
      if (index >= 0) {
        selectedItems[index]['quantity']++;
      } else {
        selectedItems.add({
          'food_name': food['name'],
          'price': food['price'],
          'quantity': 1,
        });
      }
    });
  }

  void increaseQuantity(int index) {
    final price = selectedItems[index]['price'] as int;

    if (total + price > budget) {
      showMessage('Daily budget exceeded!');
      return;
    }

    setState(() {
      selectedItems[index]['quantity']++;
    });
  }

  void decreaseQuantity(int index) {
    setState(() {
      if (selectedItems[index]['quantity'] == 1) {
        selectedItems.removeAt(index);
      } else {
        selectedItems[index]['quantity']--;
      }
    });
  }

  // Validate and save changes to the existing plan.
  Future<void> updatePlan() async {
    if (isSaving) return;

    if (budget <= 0 || selectedItems.isEmpty) {
      showMessage('Enter a valid budget and select food.');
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
      await DatabaseHelper.instance.updateOrderPlan(
        widget.plan['id'],
        formattedDate,
        budget,
        selectedItems,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      showMessage('Unable to update meal plan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Plan #${widget.plan['id']}'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: ElevatedButton.icon(
            onPressed: isSaving ? null : updatePlan,
            icon: const Icon(Icons.save),
            label: Text(
              isSaving ? 'Updating...' : 'Update Meal Plan',
            ),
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
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            TextField(
              controller: budgetController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Daily Budget (₦)',
                border: OutlineInputBorder(),
              ),
            ),

            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: Text('Date: $formattedDate'),
              trailing: TextButton(
                onPressed: selectDate,
                child: const Text('Change Date'),
              ),
            ),

            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.yellow.shade100,
              child: Column(
                children: [
                  Text('Budget: ₦$budget'),
                  Text('Total: ₦$total'),
                  Text(
                    'Remaining: ₦${budget - total}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: total > budget
                          ? Colors.red
                          : Colors.green,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Selected Foods',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            if (selectedItems.isEmpty)
              const Text('No food items selected.'),

            ...List.generate(selectedItems.length, (index) {
              final item = selectedItems[index];

              return Card(
                child: ListTile(
                  title: Text(item['food_name']),
                  subtitle: Text('₦${item['price']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => decreaseQuantity(index),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('${item['quantity']}'),
                      IconButton(
                        onPressed: () => increaseQuantity(index),
                        icon: const Icon(
                          Icons.add_circle,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            const Divider(),

            const Text(
              'Add More Food',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: foodsFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Unable to load menu.');
                }

                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }

                return Column(
                  children: snapshot.data!.map((food) {
                    return ListTile(
                      title: Text(food['name']),
                      subtitle: Text('₦${food['price']}'),
                      trailing: IconButton(
                        onPressed: () => addFood(food),
                        icon: const Icon(
                          Icons.add_circle,
                          color: Colors.red,
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}