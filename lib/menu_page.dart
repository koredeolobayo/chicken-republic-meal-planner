import 'package:flutter/material.dart';
import 'database_helper.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  late Future<List<Map<String, dynamic>>> foodsFuture;

  @override
  void initState() {
    super.initState();
    foodsFuture = DatabaseHelper.instance.getFoods();
  }

  // Refresh the menu after database changes.
  void refreshMenu() {
    setState(() {
      foodsFuture = DatabaseHelper.instance.getFoods();
    });
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Display a form for adding or editing food.
  Future<void> foodForm([Map<String, dynamic>? food]) async {
    final nameController = TextEditingController(
      text: food?['name'] ?? '',
    );

    final priceController = TextEditingController(
      text: food == null ? '' : food['price'].toString(),
    );

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            food == null ? 'Add Food Item' : 'Edit Food Item',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Food Name',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a food name';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Price (₦)',
                  ),
                  validator: (value) {
                    final price = int.tryParse(value ?? '');

                    if (price == null || price <= 0) {
                      return 'Enter a valid price';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    final name = nameController.text.trim();
    final price = int.tryParse(priceController.text);

    if (result != true || price == null || !mounted) return;

    try {
      if (food == null) {
        await DatabaseHelper.instance.addFood(name, price);
      } else {
        await DatabaseHelper.instance.updateFood(
          food['id'],
          name,
          price,
        );
      }

      if (!mounted) return;

      refreshMenu();

      showMessage(
        food == null
            ? 'Food item added successfully.'
            : 'Food item updated successfully.',
      );
    } catch (error) {
      if (!mounted) return;
      showMessage('Unable to save food item.');
    }
  }

  // Confirm and delete a food item.
  Future<void> deleteFood(Map<String, dynamic> food) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Food Item'),
          content: Text(
            'Delete ${food['name']} from the menu?',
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
      await DatabaseHelper.instance.deleteFood(food['id']);

      if (!mounted) return;

      refreshMenu();
      showMessage('Food item deleted successfully.');
    } catch (error) {
      if (!mounted) return;
      showMessage('Unable to delete food item.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Menu'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => foodForm(),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Food'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.yellow,
            padding: const EdgeInsets.all(16),
            child: const Text(
              'Chicken Republic Menu',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: foodsFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load menu.'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final foods = snapshot.data!;

                if (foods.isEmpty) {
                  return const Center(
                    child: Text('No food items available.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: foods.length,
                  itemBuilder: (context, index) {
                    final food = foods[index];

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
                              tooltip: 'Edit Food',
                              onPressed: () => foodForm(food),
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.blue,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete Food',
                              onPressed: () => deleteFood(food),
                              icon: const Icon(
                                Icons.delete,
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
    );
  }
}