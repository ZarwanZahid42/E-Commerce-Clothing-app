import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PaymentPage extends StatefulWidget {
  final List<Map<String, dynamic>> selectedItems;
  final double totalPrice;
  final Function(List<Map<String, dynamic>>) onPaymentDone;

  const PaymentPage({
    super.key,
    required this.selectedItems,
    required this.totalPrice,
    required this.onPaymentDone,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String _selectedMethod = 'Cash on Delivery';
  String? _jazzCashNumber;
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _cardNumberController = TextEditingController();
  final TextEditingController _expiryController = TextEditingController();
  final TextEditingController _cvvController = TextEditingController();

  // Delivery information controllers
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _zipCodeController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _additionalInfoController =
      TextEditingController();

  static const double deliveryCharge = 200.0;
  bool _isProcessing = false;

  // Helper method to parse price safely
  double _parsePrice(dynamic price) {
    if (price == null) return 0.0;
    if (price is double) return price;
    if (price is int) return price.toDouble();
    if (price is String) {
      return double.tryParse(price) ?? 0.0;
    }
    return 0.0;
  }

  // Calculate item total (price × quantity)
  double _calculateItemTotal(Map<String, dynamic> item) {
    final price = _parsePrice(item['price']);
    final quantity = (item['quantity'] as int?) ?? 1;
    return price * quantity;
  }

  // Calculate subtotal from all items
  double get _calculatedSubtotal {
    return widget.selectedItems.fold(0.0, (sum, item) {
      return sum + _calculateItemTotal(item);
    });
  }

  @override
  Widget build(BuildContext context) {
    const textColor = Colors.black87;
    const headerColor = Color(0xFF2E2E2E);
    final backgroundColor = const Color.fromARGB(255, 156, 156, 156);
    final grandTotal = _calculatedSubtotal + deliveryCharge;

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
              "Payment Details",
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
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column - Delivery Info & Payment Methods
            Expanded(
              flex: 1,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Delivery Information
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Delivery Information",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildDeliveryForm(),
                        ],
                      ),
                    ),

                    // Payment Methods
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Payment Method",
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildRadio("Cash on Delivery"),
                          _buildRadio("Debit/Credit Card"),
                          _buildRadio("JazzCash"),

                          // Show additional fields based on selection
                          if (_selectedMethod == "JazzCash" &&
                              _jazzCashNumber != null)
                            _buildJazzCashInfo(),
                          if (_selectedMethod == "Debit/Credit Card")
                            _buildCardFields(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Right Column - Order Summary
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  // List of items
                  Expanded(
                    child: Container(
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
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              "Order Summary (${widget.selectedItems.length} items)",
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              itemCount: widget.selectedItems.length,
                              itemBuilder: (context, index) {
                                final item = widget.selectedItems[index];
                                final price = _parsePrice(item['price']);
                                final quantity =
                                    (item['quantity'] as int?) ?? 1;
                                final itemTotal = _calculateItemTotal(item);

                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: ListTile(
                                    leading: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.asset(
                                        item['image'],
                                        width: 55,
                                        height: 55,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    title: Text(
                                      item['name'],
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item['color']} • ${item['category']}',
                                          style: const TextStyle(
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Rs ${price.toStringAsFixed(2)} × $quantity = Rs ${itemTotal.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            color: Colors.black87,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: Text(
                                      "Rs ${itemTotal.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Payment summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 6,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildAmountRow("Subtotal:", _calculatedSubtotal),
                        _buildAmountRow("Delivery Charges:", deliveryCharge),
                        const SizedBox(height: 8),
                        const Divider(color: Colors.black45, thickness: 1.5),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E2E2E),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: _buildAmountRow(
                            "GRAND TOTAL:",
                            grandTotal,
                            isBold: true,
                            textColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _isProcessing
                            ? const Center(
                                child: CircularProgressIndicator(
                                  color: Color(0xFF2E2E2E),
                                ),
                              )
                            : ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: headerColor,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: _confirmPayment,
                                child: const Text(
                                  "CONFIRM PAYMENT",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryForm() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _firstNameController,
                style: const TextStyle(color: Colors.black87),
                decoration: const InputDecoration(
                  labelText: "First Name *",
                  labelStyle: TextStyle(color: Colors.black87),
                  hintStyle: TextStyle(color: Colors.black54),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _lastNameController,
                style: const TextStyle(color: Colors.black87),
                decoration: const InputDecoration(
                  labelText: "Last Name *",
                  labelStyle: TextStyle(color: Colors.black87),
                  hintStyle: TextStyle(color: Colors.black54),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _addressController,
          style: const TextStyle(color: Colors.black87),
          decoration: const InputDecoration(
            labelText: "Street Address *",
            labelStyle: TextStyle(color: Colors.black87),
            hintStyle: TextStyle(color: Colors.black54),
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _cityController,
                style: const TextStyle(color: Colors.black87),
                decoration: const InputDecoration(
                  labelText: "City *",
                  labelStyle: TextStyle(color: Colors.black87),
                  hintStyle: TextStyle(color: Colors.black54),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _zipCodeController,
                style: const TextStyle(color: Colors.black87),
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "ZIP Code *",
                  labelStyle: TextStyle(color: Colors.black87),
                  hintStyle: TextStyle(color: Colors.black54),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _phoneNumberController,
          style: const TextStyle(color: Colors.black87),
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: "Phone Number *",
            labelStyle: TextStyle(color: Colors.black87),
            hintStyle: TextStyle(color: Colors.black54),
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            prefixIcon: Icon(Icons.phone, color: Colors.black87, size: 20),
            isDense: true,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _additionalInfoController,
          style: const TextStyle(color: Colors.black87),
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: "Additional Delivery Info (Optional)",
            labelStyle: TextStyle(color: Colors.black87),
            hintStyle: TextStyle(color: Colors.black54),
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            alignLabelWithHint: true,
            isDense: true,
          ),
        ),
      ],
    );
  }

  Widget _buildRadio(String label) {
    return RadioListTile<String>(
      value: label,
      groupValue: _selectedMethod,
      activeColor: const Color(0xFF2E2E2E),
      title: Text(
        label,
        style: const TextStyle(color: Colors.black87, fontSize: 14),
      ),
      contentPadding: EdgeInsets.zero,
      dense: true,
      onChanged: (value) {
        setState(() {
          _selectedMethod = value!;
        });
        if (value == "JazzCash") {
          _showJazzCashDialog();
        }
      },
    );
  }

  Widget _buildJazzCashInfo() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "Number: $_jazzCashNumber",
              style: const TextStyle(color: Colors.black87, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardFields() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          TextField(
            controller: _cardNumberController,
            style: const TextStyle(color: Colors.black87),
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: "Card Number",
              labelStyle: TextStyle(color: Colors.black87, fontSize: 12),
              hintStyle: TextStyle(color: Colors.black54),
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _expiryController,
                  style: const TextStyle(color: Colors.black87),
                  decoration: const InputDecoration(
                    labelText: "MM/YY",
                    labelStyle: TextStyle(color: Colors.black87, fontSize: 12),
                    hintStyle: TextStyle(color: Colors.black54),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _cvvController,
                  style: const TextStyle(color: Colors.black87),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "CVV",
                    labelStyle: TextStyle(color: Colors.black87, fontSize: 12),
                    hintStyle: TextStyle(color: Colors.black54),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRow(
    String label,
    double amount, {
    bool isBold = false,
    Color textColor = Colors.black87,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 18 : 16,
            ),
          ),
          Text(
            "Rs ${amount.toStringAsFixed(2)}",
            style: TextStyle(
              color: textColor,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              fontSize: isBold ? 18 : 16,
            ),
          ),
        ],
      ),
    );
  }

  void _showJazzCashDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[300],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "JazzCash Payment",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: _phoneController,
          style: const TextStyle(color: Colors.black87),
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: "Enter JazzCash phone number",
            labelStyle: TextStyle(color: Colors.black87),
            hintStyle: TextStyle(color: Colors.black54),
            prefixIcon: Icon(Icons.phone_android, color: Colors.black87),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black87),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black54),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.black87),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (_phoneController.text.isNotEmpty) {
                setState(() {
                  _jazzCashNumber = _phoneController.text;
                });
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E2E2E),
            ),
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _createOrder() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final ordersRef = FirebaseFirestore.instance.collection('orders');
    final userOrdersRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('orders');

    // Delivery information
    final deliveryInfo = {
      'firstName': _firstNameController.text,
      'lastName': _lastNameController.text,
      'address': _addressController.text,
      'city': _cityController.text,
      'zipCode': _zipCodeController.text,
      'phoneNumber': _phoneNumberController.text,
      'additionalInfo': _additionalInfoController.text,
    };

    // Create main order document
    final orderDoc = await ordersRef.add({
      'userId': user.uid,
      'userEmail': user.email,
      'items': widget.selectedItems
          .map(
            (item) => {
              'name': item['name'],
              'price': _parsePrice(item['price']),
              'category': item['category'],
              'color': item['color'],
              'image': item['image'],
              'quantity': item['quantity'] ?? 1,
              'itemTotal': _calculateItemTotal(item),
            },
          )
          .toList(),
      'totalAmount': _calculatedSubtotal + deliveryCharge,
      'subtotal': _calculatedSubtotal,
      'deliveryCharge': deliveryCharge,
      'paymentMethod': _selectedMethod,
      'deliveryInfo': deliveryInfo,
      'status': 'To be delivered',
      'jazzCashNumber': _jazzCashNumber,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Also store in user's orders collection for their history
    await userOrdersRef.add({
      'orderId': orderDoc.id,
      'items': widget.selectedItems
          .map(
            (item) => {
              'name': item['name'],
              'price': _parsePrice(item['price']),
              'category': item['category'],
              'color': item['color'],
              'image': item['image'],
              'quantity': item['quantity'] ?? 1,
              'itemTotal': _calculateItemTotal(item),
            },
          )
          .toList(),
      'totalAmount': _calculatedSubtotal + deliveryCharge,
      'subtotal': _calculatedSubtotal,
      'deliveryCharge': deliveryCharge,
      'paymentMethod': _selectedMethod,
      'deliveryInfo': deliveryInfo,
      'status': 'To be delivered',
      'jazzCashNumber': _jazzCashNumber,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return;
  }

  Future<void> _confirmPayment() async {
    // Validate delivery information
    if (_firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _addressController.text.isEmpty ||
        _cityController.text.isEmpty ||
        _zipCodeController.text.isEmpty ||
        _phoneNumberController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill in all required delivery information."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate payment method specific fields
    if (_selectedMethod == "JazzCash" &&
        (_jazzCashNumber == null || _jazzCashNumber!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter your JazzCash number first."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_selectedMethod == "Debit/Credit Card") {
      if (_cardNumberController.text.isEmpty ||
          _expiryController.text.isEmpty ||
          _cvvController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please fill in all card details."),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Create order in Firestore
      await _createOrder();

      // Show success dialog
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.grey[300],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            "Order Placed Successfully!",
            style: TextStyle(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 60),
              const SizedBox(height: 16),
              Text(
                "Your order has been placed successfully using $_selectedMethod.",
                style: const TextStyle(color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Total: Rs ${(_calculatedSubtotal + deliveryCharge).toStringAsFixed(2)}",
                style: const TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "We will deliver to your address soon!",
                style: TextStyle(color: Colors.black87, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
                widget.onPaymentDone(widget.selectedItems);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E2E2E),
              ),
              child: const Text(
                "Continue Shopping",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Error creating order: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error processing payment. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _zipCodeController.dispose();
    _phoneNumberController.dispose();
    _additionalInfoController.dispose();
    super.dispose();
  }
}
