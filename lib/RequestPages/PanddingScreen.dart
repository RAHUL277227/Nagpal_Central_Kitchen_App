import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key});

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  List<dynamic> requests = [];
  bool isLoading = true;
  String? centerKitchenId;
  String? franchiseUserId;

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
    franchiseUserId = data["FranchiseUserId"].toString();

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
          requests = all.where((item) => item["status"] == "Pending").toList();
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
      debugPrint("Error fetching data: $e");
    }
  }

  Future<void> updateStatus(dynamic req, String status) async {
    try {
      String serviceType = req["service_type"] ?? "";
      var url = "";
      Map<String, dynamic> body = {};

      if (serviceType == "ServiceRequest") {
        url =
            "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/update_status/update_status.php";
        body = {
          "services_request_id": req["application_id"].toString(),
          "status": status,
        };
      } else if (serviceType == "Marketing" || serviceType == "Manpower") {
        url =
            "https://nagpalcholebhature.in/nagpals/franchise/services/manpower_and_marketing_services_apply/update_status/update_status.php";
        body = {"apply_id": req["application_id"].toString(), "status": status};
      }

      final response = await http.post(Uri.parse(url), body: body);
      final decoded = jsonDecode(response.body);

      if (decoded["status"] == "success") {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Request $status successfully")));
        fetchRequests(); // refresh list
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed: ${decoded["message"] ?? "Error"}")),
        );
      }
    } catch (e) {
      debugPrint("Error updateStatus: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Something went wrong")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : requests.isEmpty
            ? const Center(
                child: Text(
                  "No Pending Requests",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: requests.length,
                itemBuilder: (context, index) {
  final req = requests[index];
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.amber.shade100,
      borderRadius: BorderRadius.circular(12),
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
        /// Top row (avatar + details)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: const Color.fromARGB(255, 249, 236, 121),
              radius: 28,
              child: (req["service_media"] != null &&
                      req["service_media"].toString().isNotEmpty)
                  ? ClipOval(
                      child: Image.network(
                        "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/apply/${req["service_media"]}",
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.miscellaneous_services,
                                color: Colors.black, size: 28),
                      ),
                    )
                  : const Icon(
                      Icons.miscellaneous_services,
                      color: Colors.black,
                      size: 28,
                    ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// Service Name
                  Text(
                    req["service_name"] ?? "Unknown Service",
                    style: const TextStyle(
                      fontFamily: "Cera",
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),

                  /// Details
                  Text(
                    req["details"] ?? "No details",
                    style: TextStyle(
                      fontFamily: "Cera",
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 10),

                  /// Name, Price, Place
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _infoTag(
                        Icons.person,
                        req["full_name"] ?? "No Name",
                        Colors.blue.shade200,
                      ),
                      _infoTag(
                        Icons.attach_money,
                        req["service_price"] ?? "No Price",
                        Colors.green.shade200,
                      ),
                      _infoTag(
                        Icons.location_on,
                        req["franchise_place"] ?? "No Place",
                        Colors.orange.shade200,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        onPressed: () {
                          updateStatus(req, "Approved");
                        },
                        child: const Text(
                          "Approve",
                          style: TextStyle(color: Colors.black),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: () {
                          updateStatus(req, "Rejected");
                        },
                        child: const Text(
                          "Reject",
                          style: TextStyle(color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),

        /// 🔹 Bottom big image (only if ServiceRequest + has media)
        if (req["service_type"] == "ServiceRequest" &&
            req["service_media"] != null &&
            req["service_media"].toString().isNotEmpty) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/apply/${req["service_media"]}",
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 180,
                color: Colors.grey.shade300,
                child: const Icon(Icons.broken_image,
                    size: 40, color: Colors.black54),
              ),
            ),
          ),
        ],
      ],
    ),
  );
},
              ),
      ),
    );
  }
}

Widget _infoTag(IconData icon, String text, Color bg) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: bg,
      border: Border.all(color: Colors.black38),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.black87),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontFamily: "Cera",
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}
