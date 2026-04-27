import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String adminEmail = "";
  List<SalesData> _salesData = [];
  int _totalOrders = 0;
  double _totalRevenue = 0.0;
  int _totalProducts = 0;
  int _totalUsers = 0;
  int _currentIndex = 0; // 0 for Dashboard, 1 for Orders

  @override
  void initState() {
    super.initState();
    _getAdminData();
    _loadSalesData();
    _loadStatistics();
  }

  Future<void> _getAdminData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      setState(() {
        adminEmail = doc['email'] ?? '';
      });
    }
  }

  Future<void> _loadStatistics() async {
    try {
      // Get total orders
      final ordersSnapshot = await _firestore.collection('orders').get();
      final productsSnapshot = await _firestore.collection('products').get();
      final usersSnapshot = await _firestore.collection('users').get();

      double revenue = 0;
      for (var order in ordersSnapshot.docs) {
        final data = order.data();
        final amount = data['totalAmount'];
        if (amount != null) {
          revenue += (amount is int ? amount.toDouble() : (amount as double));
        }
      }

      setState(() {
        _totalOrders = ordersSnapshot.docs.length;
        _totalRevenue = revenue;
        _totalProducts = productsSnapshot.docs.length;
        _totalUsers = usersSnapshot.docs.length;
      });
    } catch (e) {
      print('Error loading statistics: $e');
    }
  }

  Future<void> _loadSalesData() async {
    try {
      final ordersSnapshot = await _firestore
          .collection('orders')
          .orderBy('createdAt', descending: false)
          .get();

      // Group orders by date
      final Map<String, double> dailySales = {};

      for (var order in ordersSnapshot.docs) {
        final data = order.data();
        final timestamp = data['createdAt'] as Timestamp?;
        if (timestamp != null) {
          final date = timestamp.toDate();
          final dateKey = '${date.month}/${date.day}';
          final amount = data['totalAmount'];

          if (amount != null) {
            final amountValue = amount is int
                ? amount.toDouble()
                : (amount as double);
            dailySales.update(
              dateKey,
              (value) => value + amountValue,
              ifAbsent: () => amountValue,
            );
          }
        }
      }

      // Convert to SalesData list
      final List<SalesData> sales = [];
      dailySales.forEach((date, amount) {
        sales.add(SalesData(date, amount));
      });

      setState(() {
        _salesData = sales;
      });
    } catch (e) {
      print('Error loading sales data: $e');
    }
  }

  Future<void> _addItem(
    String name,
    double price,
    String category,
    String color,
    String image,
  ) async {
    await _firestore.collection('products').add({
      'name': name,
      'price': price,
      'category': category,
      'color': color,
      'image': image,
      'createdAt': FieldValue.serverTimestamp(),
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Item added successfully')));
    _loadStatistics();
  }

  Future<void> _removeItem(String productId) async {
    await _firestore.collection('products').doc(productId).delete();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Item removed successfully')));
    _loadStatistics();
  }

  Future<void> _removeUser(String userId) async {
    await _firestore.collection('users').doc(userId).delete();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('User removed successfully')));
    _loadStatistics();
  }

  void _showAddItemDialog() {
    String itemName = "";
    String itemPrice = "";
    String itemCategory = "";
    String itemColor = "";
    String itemImage = "assets/images/default_product.png";

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[300],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "Add New Item",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                decoration: const InputDecoration(
                  labelText: "Item Name",
                  labelStyle: TextStyle(color: Colors.black87),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.black87),
                  ),
                ),
                onChanged: (value) => itemName = value,
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: "Item Price",
                  labelStyle: TextStyle(color: Colors.black87),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.black87),
                  ),
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) => itemPrice = value,
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: "Category",
                  labelStyle: TextStyle(color: Colors.black87),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.black87),
                  ),
                ),
                onChanged: (value) => itemCategory = value,
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: "Color",
                  labelStyle: TextStyle(color: Colors.black87),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.black87),
                  ),
                ),
                onChanged: (value) => itemColor = value,
              ),
              TextField(
                decoration: const InputDecoration(
                  labelText: "Image Path",
                  labelStyle: TextStyle(color: Colors.black87),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.black87),
                  ),
                ),
                onChanged: (value) => itemImage = value,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.black87),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E2E2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Add", style: TextStyle(color: Colors.white)),
            onPressed: () {
              if (itemName.isNotEmpty &&
                  itemPrice.isNotEmpty &&
                  double.tryParse(itemPrice) != null &&
                  itemCategory.isNotEmpty &&
                  itemColor.isNotEmpty) {
                _addItem(
                  itemName,
                  double.parse(itemPrice),
                  itemCategory,
                  itemColor,
                  itemImage,
                );
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill all fields with valid data'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  void _showRemoveItemDialog() {
    String productId = "";
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[300],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "Remove Item",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          decoration: const InputDecoration(
            labelText: "Enter Product ID",
            labelStyle: TextStyle(color: Colors.black87),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black87),
            ),
          ),
          onChanged: (value) => productId = value,
        ),
        actions: [
          TextButton(
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.black87),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E2E2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
            onPressed: () {
              if (productId.isNotEmpty) {
                _removeItem(productId);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  void _showRemoveUserDialog() {
    String userId = "";
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[300],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          "Remove User",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        content: TextField(
          decoration: const InputDecoration(
            labelText: "Enter User ID",
            labelStyle: TextStyle(color: Colors.black87),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black87),
            ),
          ),
          onChanged: (value) => userId = value,
        ),
        actions: [
          TextButton(
            child: const Text(
              "Cancel",
              style: TextStyle(color: Colors.black87),
            ),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E2E2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
            onPressed: () {
              if (userId.isNotEmpty) {
                _removeUser(userId);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSalesChart() {
    if (_salesData.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bar_chart, size: 50, color: Colors.black54),
              SizedBox(height: 8),
              Text(
                "No sales data available",
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    final maxAmount = _salesData
        .map((e) => e.amount)
        .reduce((a, b) => a > b ? a : b);
    final minAmount = 0.0;

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Colors.black26, offset: Offset(0, 2), blurRadius: 4),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "Sales Overview",
            style: TextStyle(
              color: Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _salesData.map((data) {
                final heightFactor =
                    (data.amount - minAmount) / (maxAmount - minAmount);
                return Column(
                  children: [
                    Text(
                      "Rs${data.amount.toInt()}",
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Container(
                        width: 30,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        child: CustomPaint(
                          painter: BarChartPainter(
                            heightFactor: heightFactor,
                            color: const Color(0xFF2E2E2E),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.date,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black26, offset: Offset(0, 2), blurRadius: 4),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardView() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Admin email display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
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
            child: Text(
              "Logged in as: $adminEmail",
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),

          // Statistics Cards
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                const SizedBox(width: 8),
                _buildStatCard(
                  "Total Orders",
                  _totalOrders.toString(),
                  Icons.shopping_cart,
                  Colors.blue,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  "Total Revenue",
                  "Rs. ${_totalRevenue.toStringAsFixed(0)}",
                  Icons.attach_money,
                  Colors.green,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  "Products",
                  _totalProducts.toString(),
                  Icons.inventory,
                  Colors.orange,
                ),
                const SizedBox(width: 12),
                _buildStatCard(
                  "Users",
                  _totalUsers.toString(),
                  Icons.people,
                  Colors.purple,
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Sales Chart
          _buildSalesChart(),
        ],
      ),
    );
  }

  Widget _buildOrdersView() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading orders: ${snapshot.error}',
              style: const TextStyle(color: Colors.black87),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final orders = snapshot.data!.docs;

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                const Text(
                  "No orders yet",
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final orderData = order.data() as Map<String, dynamic>;
            final items = orderData['items'] as List<dynamic>? ?? [];
            final deliveryInfo =
                orderData['deliveryInfo'] as Map<String, dynamic>? ?? {};
            final userEmail = orderData['userEmail'] ?? 'Unknown User';
            final totalAmount = (orderData['totalAmount'] ?? 0.0) is int
                ? (orderData['totalAmount'] as int).toDouble()
                : (orderData['totalAmount'] as double? ?? 0.0);
            final status = orderData['status'] ?? 'Pending';
            final paymentMethod = orderData['paymentMethod'] ?? 'Unknown';
            final timestamp = orderData['createdAt'] as Timestamp?;
            final orderDate = timestamp != null
                ? '${timestamp.toDate().day}/${timestamp.toDate().month}/${timestamp.toDate().year}'
                : 'Unknown date';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    offset: Offset(0, 2),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: ExpansionTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getStatusIcon(status),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                title: Text(
                  'Order #${order.id.substring(0, 8)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'User: $userEmail',
                      style: const TextStyle(color: Colors.black87),
                    ),
                    Text(
                      'Amount: Rs ${totalAmount.toStringAsFixed(2)}',
                      style: const TextStyle(color: Colors.black87),
                    ),
                    Text(
                      'Date: $orderDate',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                trailing: Chip(
                  label: Text(
                    status,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: _getStatusColor(status),
                ),
                children: [
                  // Order Items
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Order Items:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...items.map((item) {
                          final itemMap = item as Map<String, dynamic>;
                          final itemPrice = (itemMap['price'] ?? 0.0) is int
                              ? (itemMap['price'] as int).toDouble()
                              : (itemMap['price'] as double? ?? 0.0);
                          final quantity = (itemMap['quantity'] ?? 1) as int;

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: Colors.grey[200],
                              child: const Icon(
                                Icons.shopping_bag,
                                color: Colors.black54,
                              ),
                            ),
                            title: Text(
                              itemMap['name'] ?? 'Unknown Item',
                              style: const TextStyle(color: Colors.black87),
                            ),
                            subtitle: Text(
                              'Rs ${itemPrice.toStringAsFixed(2)} × $quantity = Rs ${(itemPrice * quantity).toStringAsFixed(2)}',
                              style: const TextStyle(color: Colors.black54),
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),

                  // Delivery Information
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Delivery Information:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                          'Name',
                          '${deliveryInfo['firstName'] ?? ''} ${deliveryInfo['lastName'] ?? ''}'
                              .trim(),
                        ),
                        _buildInfoRow('Address', deliveryInfo['address'] ?? ''),
                        _buildInfoRow('City', deliveryInfo['city'] ?? ''),
                        _buildInfoRow(
                          'ZIP Code',
                          deliveryInfo['zipCode'] ?? '',
                        ),
                        _buildInfoRow(
                          'Phone',
                          deliveryInfo['phoneNumber'] ?? '',
                        ),
                        _buildInfoRow('Payment Method', paymentMethod),
                        if (deliveryInfo['additionalInfo'] != null &&
                            (deliveryInfo['additionalInfo'] as String)
                                .isNotEmpty)
                          _buildInfoRow(
                            'Additional Info',
                            deliveryInfo['additionalInfo'] as String,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              fontSize: 14,
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : 'Not provided',
              style: const TextStyle(color: Colors.black87, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'processing':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'delivered':
        return Icons.check_circle;
      case 'pending':
        return Icons.pending;
      case 'cancelled':
        return Icons.cancel;
      case 'processing':
        return Icons.autorenew;
      default:
        return Icons.shopping_cart;
    }
  }

  @override
  Widget build(BuildContext context) {
    const headerColor = Color(0xFF2E2E2E);
    final backgroundColor = const Color.fromARGB(255, 156, 156, 156);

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
            title: Text(
              _currentIndex == 0 ? "Admin Dashboard" : "Order Management",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: headerColor,
            elevation: 5,
            centerTitle: true,
            actions: [
              if (_currentIndex == 0)
                IconButton(
                  icon: const Icon(Icons.refresh, color: Colors.white),
                  onPressed: () {
                    _loadSalesData();
                    _loadStatistics();
                  },
                ),
            ],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main Content Area
            Expanded(
              flex: 4,
              child: _currentIndex == 0
                  ? _buildDashboardView()
                  : _buildOrdersView(),
            ),

            const SizedBox(width: 16),

            // Admin Actions Panel - Made scrollable
            Expanded(
              flex: 1,
              child: Container(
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
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Navigation Buttons
                      _buildVerticalAdminButton(
                        icon: Icons.dashboard,
                        label: "Dashboard",
                        isActive: _currentIndex == 0,
                        onTap: () => setState(() => _currentIndex = 0),
                      ),
                      const SizedBox(height: 12),
                      _buildVerticalAdminButton(
                        icon: Icons.shopping_cart,
                        label: "Orders",
                        isActive: _currentIndex == 1,
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.black54),
                      const SizedBox(height: 20),

                      // Management Buttons
                      _buildVerticalAdminButton(
                        icon: Icons.add_box,
                        label: "Add Item",
                        onTap: _showAddItemDialog,
                      ),
                      const SizedBox(height: 12),
                      _buildVerticalAdminButton(
                        icon: Icons.delete_outline,
                        label: "Remove Item",
                        onTap: _showRemoveItemDialog,
                      ),
                      const SizedBox(height: 12),
                      _buildVerticalAdminButton(
                        icon: Icons.person_remove,
                        label: "Remove User",
                        onTap: _showRemoveUserDialog,
                      ),
                      // Add some extra padding at the bottom for better scrolling
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerticalAdminButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: isActive
              ? const Color(0xFF2E2E2E)
              : Colors.grey[400],
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive ? Colors.white : Colors.black87,
              size: 30,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isActive ? Colors.white : Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SalesData {
  final String date;
  final double amount;

  SalesData(this.date, this.amount);
}

class BarChartPainter extends CustomPainter {
  final double heightFactor;
  final Color color;

  BarChartPainter({required this.heightFactor, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final barHeight = size.height * heightFactor;
    final barWidth = size.width * 0.8;

    final rect = Rect.fromLTWH(
      (size.width - barWidth) / 2,
      size.height - barHeight,
      barWidth,
      barHeight,
    );

    final roundedRect = RRect.fromRectAndRadius(rect, const Radius.circular(4));
    canvas.drawRRect(roundedRect, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
