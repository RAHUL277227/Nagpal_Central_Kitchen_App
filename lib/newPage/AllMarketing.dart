import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AllMarketing extends StatefulWidget {
  const AllMarketing({super.key});

  @override
  State<AllMarketing> createState() => _AllMarketingState();
}

class _AllMarketingState extends State<AllMarketing> {
  bool isLoading = true;
  bool hasError = false;
  List<dynamic> payments = [];

  Future<void> fetchAllPayments() async {
    try {
      // API 1 (Normal Plans)
      final Uri url1 = Uri.parse(
        "https://nagpalcholebhature.in/nagpals/franchise/services/marketingservices/marketing_service_payment/marketing_service_payment_get/marketing_service_payment_get.php",
      );

      // API 2 (Other Plans)
      final Uri url2 = Uri.parse(
        "https://nagpalcholebhature.in/nagpals/franchise/services/marketingservices/marketing_service_other_plan_payment/marketing_service_payment_get/marketing_service_payment_get.php",
      );

      // Fetch both APIs
      final responses = await Future.wait([
        http.get(url1),
        http.get(url2),
      ]);

      List<dynamic> combinedData = [];

      // ✅ Parse first API (normal plans)
      if (responses[0].statusCode == 200) {
        final jsonData1 = json.decode(responses[0].body);
        if (jsonData1["status"] == "success") {
          for (var item in jsonData1["data"]) {
            item["image_base_url"] =
                "https://nagpalcholebhature.in/nagpals/franchise/services/marketingservices/marketing_service_payment/marketing_service_payment_insert/";
            combinedData.add(item);
          }
        }
      }

      // ✅ Parse second API (other plans)
      if (responses[1].statusCode == 200) {
        final jsonData2 = json.decode(responses[1].body);
        if (jsonData2["status"] == "success") {
          for (var item in jsonData2["data"]) {
            item["image_base_url"] =
                "https://nagpalcholebhature.in/nagpals/franchise/services/marketingservices/marketing_service_other_plan_payment/marketing_service_payment_insert/";
            combinedData.add(item);
          }
        }
      }

      setState(() {
        payments = combinedData;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        hasError = true;
        isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    fetchAllPayments();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case "approved":
        return Colors.green;
      case "pending":
        return Colors.orange;
      case "rejected":
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case "approved":
        return Icons.check_circle;
      case "pending":
        return Icons.hourglass_bottom;
      case "rejected":
        return Icons.cancel;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color.fromARGB(255, 249, 236, 121),
              Colors.grey.shade200,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : hasError
                ? const Center(
                    child: Text("Failed to load data 😢"),
                  )
                : payments.isEmpty
                    ? const Center(
                        child: Text("No payment data available."),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: payments.length,
                        itemBuilder: (context, index) {
                          final item = payments[index];

                          final serviceName = item["service_name"] ?? "N/A";
                          final status = item["status"] ?? "Pending";
                          final uid = item["uid"] ?? "N/A";
                          final createdAt = item["created_at"] ?? "";
                          final originalPrice =
                              item["original_price"] ?? item["service_price"] ?? "0";
                          final discountPrice =
                              item["discount_price"] ?? item["service_price"] ?? "0";
                          final imageBase = item["image_base_url"] ?? "";
                          final imageUrl = "$imageBase${item["payment_image"] ?? ""}";

                          return Card(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 3,
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.yellow.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.black),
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
                                  // Service name + status
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          serviceName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: "Cera",
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            _statusIcon(status),
                                            color: _statusColor(status),
                                            size: 18,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            status,
                                            style: TextStyle(
                                              color: _statusColor(status),
                                              fontWeight: FontWeight.bold,
                                              fontFamily: "Cera",
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // Payment image
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      imageUrl,
                                      height: 160,
                                      width: double.infinity,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              Container(
                                        height: 160,
                                        color: Colors.grey.shade300,
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.broken_image,
                                          size: 40,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Prices
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "Original: ₹$originalPrice",
                                        style: const TextStyle(
                                          decoration:
                                              TextDecoration.lineThrough,
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        "Paid: ₹$discountPrice",
                                        style: const TextStyle(
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // UID and date
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "UID: $uid",
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontFamily: "Cera",
                                        ),
                                      ),
                                      Text(
                                        createdAt,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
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
    );
  }
}
