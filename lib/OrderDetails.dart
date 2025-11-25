import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:nagpal_centralkitchen/OrderStatus.dart';

class OrderDetailsPage extends StatefulWidget {
  final String checkoutId;
  const OrderDetailsPage({super.key, required this.checkoutId});

  @override
  State<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {
  Map<String, dynamic>? orderHeader;
  List<dynamic> orderItems = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchOrderDetails();
  }

  Future<void> fetchOrderDetails() async {
    final url = Uri.parse(
      "https://nagpalcholebhature.in/nagpals/franchise/add_to_cart_and_checkout/order_details/order_details_by_checkout/order_details.php",
    );

    try {
      final response = await http.post(
        url,
        body: {"checkout_id": widget.checkoutId},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data["status"] == "success") {
          setState(() {
            orderHeader = data["order_header"];
            orderItems = data["order_items"];
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
        }
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color.fromARGB(255, 249, 236, 121),
                      Colors.grey.shade200,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: const [0.0001, 1.0],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppBar(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      centerTitle: true,
                      title: const Text(
                        "Order Details",
                        style: TextStyle(
                          fontFamily: "Cera",
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 🔹 Order Info
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black,
                              offset: Offset(2.5, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "#${orderHeader?["checkout_id"] ?? ""}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              orderHeader?["created_at"] ?? "",
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            const SizedBox(height: 12),

                            // Status Chips
                            Row(
                              children: [
                                Chip(
                                  label: Text(
                                    orderHeader?["payment_status"] ?? "Unknown",
                                  ),
                                  backgroundColor:
                                      orderHeader?["payment_status"] == "Paid"
                                      ? Colors.green.shade100
                                      : Colors.orange.shade100,
                                  labelStyle: TextStyle(
                                    color:
                                        orderHeader?["payment_status"] == "Paid"
                                        ? Colors.green
                                        : Colors.orange,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  label: Text(
                                    orderHeader?["current_status"] ?? "Pending",
                                  ),
                                  backgroundColor: Colors.orange.shade100,
                                  labelStyle: const TextStyle(
                                    color: Colors.orange,
                                  ),
                                ),
                              ],
                            ),

                            Center(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade400,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.black,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black,
                                      offset: Offset(2.5, 3),
                                      blurRadius: 0,
                                    ),
                                  ],
                                ),
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.push(context, MaterialPageRoute(builder: (context) {
                                      return OrderStatus(trackingId: orderHeader?["tracking_id"].toString() ?? "1",);
                                    },));
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 35,
                                      vertical: 12,
                                    ),
                                    child: Text(
                                      "Update Order Status",
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.black,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // 🔹 Products Section
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black,
                              offset: Offset(2.5, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Products",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),

                            // 🔹 Show dynamic items from API
                            ...orderItems.map((item) {
                              return Column(
                                children: [
                                  _productTile(
                                    item["product_name"],
                                    double.tryParse(
                                          item["product_price"].toString(),
                                        ) ??
                                        0.0,
                                    item["product_description"] ?? "",
                                    int.tryParse(item["quantity"].toString()) ??
                                        1,
                                  ),
                                  const Divider(),
                                ],
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // 🔹 Payment Section
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade100,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black, width: 2),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black,
                              offset: Offset(2.5, 3),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Payment",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 12),
                            _paymentRow(
                              "Subtotal",
                              "₹${orderHeader?["total_amount"] ?? "0.00"}",
                            ),
                            _paymentRow(
                              "Wallet Debit",
                              "₹${orderHeader?["wallet_debit"] ?? "0.00"}",
                            ),
                            const Divider(),
                            _paymentRow(
                              "Total",
                              "₹${orderHeader?["total_amount"] ?? "0.00"}",
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _paymentRow(String title, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _productTile(String name, double price, String description, int qty) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text("Price: ₹${price.toStringAsFixed(2)}"),
              const SizedBox(height: 2),
              Text("Quant: $qty"),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ),
        Text("₹${(price * qty).toStringAsFixed(2)}"),
      ],
    );
  }
}
