import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'payment_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  List<Map<String, dynamic>> cartItems = [];
  final Set<int> selectedItems = {};
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final cartSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .orderBy('addedAt', descending: true)
          .get();

      setState(() {
        cartItems = cartSnapshot.docs.map((doc) {
          final data = doc.data();
          return {
            ...data,
            'id': doc.id, // Store document ID for deletion
            'quantity': data['quantity'] ?? 1,
            'price': _parsePrice(data['price']),
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading cart items: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  double _parsePrice(dynamic price) {
    if (price == null) return 0.0;
    if (price is double) return price;
    if (price is int) return price.toDouble();
    if (price is String) {
      return double.tryParse(price) ?? 0.0;
    }
    return 0.0;
  }

  Future<void> _updateQuantity(int index, int newQuantity) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final item = cartItems[index];
    final String itemId = item['id'];

    try {
      if (newQuantity > 0) {
        // Update quantity in Firestore
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('cart')
            .doc(itemId)
            .update({
              'quantity': newQuantity,
              'updatedAt': FieldValue.serverTimestamp(),
            });

        setState(() {
          cartItems[index]['quantity'] = newQuantity;
        });
      } else {
        // Remove item if quantity becomes 0
        await _removeItem(index);
      }
    } catch (e) {
      print('Error updating quantity: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error updating quantity. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // UPDATED: Proper Firestore delete functionality
  Future<void> _removeItem(int index) async {
    final user = _auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login to manage cart"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final item = cartItems[index];
    final String itemId = item['id'];

    try {
      // Remove from Firestore
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart')
          .doc(itemId)
          .delete();

      // Remove from local state
      setState(() {
        cartItems.removeAt(index);
        selectedItems.remove(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${item["name"]} removed from cart"),
          duration: const Duration(milliseconds: 800),
        ),
      );
    } catch (e) {
      print('Error removing item: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error removing item. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _removePurchasedItems(List<Map<String, dynamic>> purchasedItems) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Remove purchased items from Firestore
      final batch = _firestore.batch();
      final cartRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('cart');

      for (final purchasedItem in purchasedItems) {
        // Find the corresponding item in cartItems to get the document ID
        final cartItem = cartItems.firstWhere(
          (item) => item['name'] == purchasedItem['name'],
          orElse: () => {},
        );

        if (cartItem.isNotEmpty && cartItem.containsKey('id')) {
          final docRef = cartRef.doc(cartItem['id']);
          batch.delete(docRef);
        }
      }

      await batch.commit();

      // Update local state
      setState(() {
        cartItems.removeWhere(
          (item) => purchasedItems.any(
            (purchased) => purchased['name'] == item['name'],
          ),
        );
        selectedItems.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Order placed successfully. Items removed from cart."),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error removing purchased items: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error updating cart after purchase."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  double get totalPrice {
    return selectedItems.fold(0.0, (sum, index) {
      if (index >= cartItems.length) return sum;
      final item = cartItems[index];
      final price = _parsePrice(item['price']);
      final quantity = (item['quantity'] as int?) ?? 1;
      return sum + (price * quantity);
    });
  }

  @override
  Widget build(BuildContext context) {
    const textColor = Colors.black87;
    const headerColor = Color(0xFF2E2E2E);
    const backgroundColor = Color.fromARGB(255, 156, 156, 156);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(40),
            bottomRight: Radius.circular(40),
          ),
          child: AppBar(
            title: const Text(
              "Your Cart",
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: headerColor,
            elevation: 5,
            centerTitle: true,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: headerColor))
          : cartItems.isEmpty
          ? const Center(
              child: Text(
                "Your cart is empty",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: ListView.builder(
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        final isSelected = selectedItems.contains(index);
                        final price = _parsePrice(item['price']);
                        final quantity = (item['quantity'] as int?) ?? 1;
                        final itemTotal = price * quantity;

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black26,
                                offset: Offset(0, 2),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                item['image'] ?? '',
                                width: 70,
                                height: 70,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 70,
                                    height: 70,
                                    color: Colors.grey[200],
                                    child: const Icon(
                                      Icons.shopping_cart,
                                      color: Colors.grey,
                                    ),
                                  );
                                },
                              ),
                            ),
                            title: Text(
                              item['name']?.toString() ?? 'Unknown Item',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: textColor,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  'Rs ${price.toStringAsFixed(2)} × $quantity = Rs ${itemTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    // Minus button
                                    IconButton(
                                      icon: const Icon(
                                        Icons.remove_circle,
                                        color: Colors.black87,
                                      ),
                                      onPressed: () {
                                        _updateQuantity(index, quantity - 1);
                                      },
                                    ),
                                    // Quantity display
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.black26,
                                        ),
                                      ),
                                      child: Text(
                                        quantity.toString(),
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                    // Plus button
                                    IconButton(
                                      icon: const Icon(
                                        Icons.add_circle,
                                        color: Colors.black87,
                                      ),
                                      onPressed: () {
                                        _updateQuantity(index, quantity + 1);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Selection checkbox
                                Checkbox(
                                  value: isSelected,
                                  activeColor: Colors.black87,
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        selectedItems.add(index);
                                      } else {
                                        selectedItems.remove(index);
                                      }
                                    });
                                  },
                                ),
                                // Delete button - NOW FULLY FUNCTIONAL
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.redAccent,
                                  ),
                                  onPressed: () {
                                    _removeItem(index);
                                  },
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                // Checkout section
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Total: Rs ${totalPrice.toStringAsFixed(2)}",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          if (selectedItems.isNotEmpty)
                            Text(
                              "${selectedItems.length} item${selectedItems.length > 1 ? 's' : ''} selected",
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),
                        ],
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: headerColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: selectedItems.isEmpty
                            ? null
                            : () async {
                                final selectedList = selectedItems
                                    .map((i) => cartItems.elementAt(i))
                                    .toList();

                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PaymentPage(
                                      selectedItems: selectedList,
                                      totalPrice: totalPrice,
                                      onPaymentDone: _removePurchasedItems,
                                    ),
                                  ),
                                );
                              },
                        child: const Text(
                          "Checkout",
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
