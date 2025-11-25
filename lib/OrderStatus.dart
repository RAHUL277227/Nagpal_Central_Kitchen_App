import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:timeline_tile/timeline_tile.dart';
import 'package:image_picker/image_picker.dart';

class OrderStatus extends StatefulWidget {
  final String trackingId;
  const OrderStatus({super.key, required this.trackingId});

  @override
  State<OrderStatus> createState() => _OrderStatusState();
}

class _OrderStatusState extends State<OrderStatus> {
  List<dynamic> steps = [];
  bool isLoading = true;
  File? selectedImage;

  /// Fetch all tracking steps
  Future<void> fetchTrackingSteps() async {
    final url =
        "https://nagpalcholebhature.in/nagpals/franchise/add_to_cart_and_checkout/order_tracking/show_tracking/show_tracking.php?tracking_id=${widget.trackingId}";
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      setState(() {
        steps = data["data"] ?? [];
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  /// Upload / update step
  Future<void> updateStep(
      int stepId, String stepName, String status, File? image) async {
    final url =
        "https://nagpalcholebhature.in/nagpals/franchise/add_to_cart_and_checkout/order_tracking/update_step/update_step.php";

    var request = http.MultipartRequest("POST", Uri.parse(url));
    request.fields['step_id'] = stepId.toString();
    request.fields['step_name'] = stepName;
    request.fields['status'] = status;

    if (image != null) {
      request.files.add(await http.MultipartFile.fromPath("image", image.path));
    }

    var response = await request.send();
    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$stepName updated successfully ✅")),
      );
      fetchTrackingSteps();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update $stepName ❌")),
      );
    }
  }

  /// Pick image
  Future<void> pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      setState(() {
        selectedImage = File(picked.path);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    fetchTrackingSteps();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 249, 236, 121),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "ORDER STATUS",
          style: TextStyle(
              fontSize: 22,
              fontFamily: "Cera",
              color: Colors.black,
              fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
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
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                itemCount: steps.length,
                itemBuilder: (context, index) {
                  final step = steps[index];
                  final isFirst = index == 0;
                  final isLast = index == steps.length - 1;
                  final isDone =
                      step["status"] != null && step["status"] == 1;

                  final title = step["step_name"] ?? "";
                  final imgUrl = step["step_image"];
                  final stepId = step["step_id"];

                  return OrderStepTile(
                    isFirst: isFirst,
                    isLast: isLast,
                    isDone: isDone,
                    title: title,
                    imgUrl: imgUrl,
                    // last step (Order Delivered) user नहीं update करेगा
                    showButton: !isLast,
                    onUploadPressed: () async {
                      if (title == "Order Confirmed") {
                        // Direct update without image
                        await updateStep(stepId, title, "Approved", null);
                        return;
                      }

                      // बाकी steps -> choose image (optional)
                      await pickImage();

                      await updateStep(
                          stepId, title, "Approved", selectedImage);
                    },
                  );
                },
              ),
      ),
    );
  }
}

class OrderStepTile extends StatelessWidget {
  final bool isFirst;
  final bool isLast;
  final bool isDone;
  final String title;
  final String? imgUrl;
  final bool showButton;
  final VoidCallback? onUploadPressed;

  const OrderStepTile({
    super.key,
    required this.isFirst,
    required this.isLast,
    required this.isDone,
    required this.title,
    this.imgUrl,
    this.showButton = false,
    this.onUploadPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TimelineTile(
      alignment: TimelineAlign.start,
      isFirst: isFirst,
      isLast: isLast,
      indicatorStyle: IndicatorStyle(
        width: 40,
        height: 40,
        indicator: Container(
          decoration: BoxDecoration(
            color: isDone ? Colors.amber : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.black26, width: 1),
          ),
          child: isDone
              ? const Icon(Icons.check, color: Colors.black, size: 18)
              : null,
        ),
      ),
      beforeLineStyle: const LineStyle(color: Colors.amber, thickness: 6),
      afterLineStyle: const LineStyle(color: Colors.amber, thickness: 6),
      endChild: Container(
        margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDone ? Colors.yellow.shade100 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontFamily: "Cera",
                color: isDone ? Colors.black45 : Colors.amber.shade500,
              ),
            ),
            const SizedBox(height: 8),

            if (imgUrl != null && imgUrl!.isNotEmpty)
              SizedBox(
                height: 120,
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 1),
                      borderRadius: BorderRadius.circular(12),
                      image: DecorationImage(
                        image: NetworkImage(
                            "https://nagpalcholebhature.in/nagpals/franchise/add_to_cart_and_checkout/order_tracking/update_step/$imgUrl"),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),

            if (showButton)
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onUploadPressed,
                  child: const Text("Update Status"),
                ),
              )
          ],
        ),
      ),
    );
  }
}
