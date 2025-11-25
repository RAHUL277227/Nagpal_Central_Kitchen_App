import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class RejectScreen extends StatefulWidget {
  const RejectScreen({super.key});

  @override
  State<RejectScreen> createState() => _RejectScreenState();
}

class _RejectScreenState extends State<RejectScreen> {
  List<dynamic> requests = [];
  bool isLoading = true;
  String? centerKitchenId;

  @override
  void initState() {
    super.initState();
    loadUserAndFetch();
  }

  Future<void> loadUserAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString("user");
    final data = jsonDecode(name!);
    centerKitchenId = data["CenterKitchenId"].toString();

    await fetchRequests();
  }

  Future<void> fetchRequests() async {
    final url =
        "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/show_by_center_kitchen/show_by_center_kitchen.php?center_kitchen_id=${centerKitchenId}";

    try {
      final response = await http.get(Uri.parse(url));
      final decoded = jsonDecode(response.body);

      if (decoded["status"] == "success") {
        final all = decoded["data"] as List<dynamic>;
        setState(() {
          // सिर्फ rejected requests लाओ
          requests = all.where((item) => item["status"] == "Rejected").toList();
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      debugPrint("Error fetching rejected data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.red.shade200,
              Colors.grey.shade200,
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : requests.isEmpty
                ? const Center(
                    child: Text(
                      "No Rejected Requests",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: requests.length,
                    itemBuilder: (context, index) {
                      final req = requests[index];
                      final imageUrl = req["product_image"];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // product image / fallback icon
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: imageUrl != null && imageUrl.isNotEmpty
                                  ? Image.network(
                                      "https://nagpalcholebhature.in/nagpal/services/$imageUrl",
                                      height: 70,
                                      width: 70,
                                      fit: BoxFit.cover,
                                    )
                                  : CircleAvatar(
                                      backgroundColor: Colors.red.shade300,
                                      radius: 28,
                                      child: const Icon(
                                        Icons.cancel,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 16),

                            // details part
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Service Name
                                  Text(
                                    req["service_name"] ?? "Unknown Service",
                                    style: const TextStyle(
                                      fontFamily: "Cera",
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  // Details
                                  Text(
                                    req["details"] ?? "No details",
                                    style: TextStyle(
                                      fontFamily: "Cera",
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Full Name
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade200,
                                      border: Border.all(color: Colors.black38),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      req["full_name"] ?? "No Name",
                                      style: const TextStyle(
                                        fontFamily: "Cera",
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Franchise Place
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.shade200,
                                      border: Border.all(color: Colors.black38),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      req["franchise_place"] ?? "No Place",
                                      style: const TextStyle(
                                        fontFamily: "Cera",
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
