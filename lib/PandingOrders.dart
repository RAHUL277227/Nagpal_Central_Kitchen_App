import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:nagpal_centralkitchen/OrderDetails.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingOrdersScreen extends StatefulWidget {
  @override
  State<PendingOrdersScreen> createState() => _PendingOrdersScreenState();
}

class _PendingOrdersScreenState extends State<PendingOrdersScreen> {
  List<dynamic> allOrders = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString("user");
    final data = jsonDecode(name!);
    final centerKitchenId = data["CenterKitchenId"].toString();
    final url =
        "https://nagpalcholebhature.in/nagpals/franchise/add_to_cart_and_checkout/order_details/show_all_orders_by_center_kitchen/show_all_orders_by_center_kitchen.php";

    try {
      final response = await http.post(
        Uri.parse(url),
        body: {"center_kitchen_id": centerKitchenId.toString()},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data["status"] == "success") {
          setState(() {
            allOrders = data["data"];
            isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Error fetching orders: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color.fromARGB(255, 249, 236, 121),
                Colors.grey.shade200,
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🔹 AppBar
                AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  centerTitle: true,
                  title: Image.asset(
                    "assets/images/logo.png",
                    fit: BoxFit.cover,
                    scale: 6,
                  ),
                ),

                TabBar(
                  indicatorColor: Colors.amber.shade900,
                  dividerColor: Colors.transparent,
                  unselectedLabelColor: Colors.black87,
                  labelStyle: TextStyle(
                    color: Colors.black,
                    fontFamily: "Cera",
                  ),
                  tabs: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Tab(text: "New"),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Tab(text: "Pending"),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Tab(text: "Completed"),
                    ),
                  ],
                ),

                Expanded(
                  child: isLoading
                      ? Center(child: CircularProgressIndicator())
                      : TabBarView(
                          children: [
                            
                            newOrdersPart(getOrdersForTab("New")),

                            
                            newOrdersPart(getOrdersForTab("Pending")),

                            
                            newOrdersPart(getOrdersForTab("Completed")),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<dynamic> getOrdersForTab(String tab) {
    return allOrders.where((order) {
      final status =
          (order["order_header"]["current_status"] ?? "").toString();

      if (tab == "New") {
        return status == "Pending";
      } else if (tab == "Pending") {
        return status == "Order Confirmed" ||
            status == "Order Ready" ||
            status == "Order Packed" ||
            status == "Order Shipped";
      } else if (tab == "Completed") {
        return status == "Order Delivered";
      }
      return false;
    }).toList();
  }
}

Widget newOrdersPart(List<dynamic> orders) {
  return Column(
    children: [
      SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              "Orders",
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
                fontFamily: 'Cera',
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),

      Expanded(
        child: orders.isEmpty
            ? Center(
                child: Text(
                  "No Orders Found",
                  style: TextStyle(fontSize: 16, fontFamily: "Cera"),
                ),
              )
            : ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index]["order_header"];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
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
                      child: Row(
                        children: [
                          Container(
                            height: 60,
                            width: 60,
                            decoration: BoxDecoration(
                              color: Colors.yellow.shade200,
                              border:
                                  Border.all(color: Colors.grey.shade800, width: 1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Icon(
                              Icons.shopping_bag,
                              color: Colors.brown,
                              size: 38,
                            ),
                          ),
                          const SizedBox(width: 16),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "#${order["checkout_id"]}",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                    fontFamily: "Cera",
                                  ),
                                ),
                                Text(
                                  "${order["franchise_owner"]} • ${order["franchise_place"]}",
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.grey.shade800,
                                    fontFamily: "Cera",
                                  ),
                                ),
                                Text(
                                  "Placed at ${order["order_date"]}",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade800,
                                    fontFamily: "Cera",
                                  ),
                                ),
                              ],
                            ),
                          ),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                "₹${order["total_amount"]}",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade700,
                                  fontFamily: "Cera",
                                ),
                              ),
                              const SizedBox(height: 6),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.push(context,
                                      MaterialPageRoute(builder: (context) {
                                    return OrderDetailsPage(checkoutId: order["checkout_id"].toString(),);
                                  }));
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.black87,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                                child: Text(
                                  "View",
                                  style: TextStyle(fontFamily: "Cera"),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    ],
  );
}
