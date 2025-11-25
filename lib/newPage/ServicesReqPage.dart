import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ServicesReqPage extends StatefulWidget {
  const ServicesReqPage({super.key});

  @override
  State<ServicesReqPage> createState() => _ServicesReqPageState();
}

class _ServicesReqPageState extends State<ServicesReqPage> with SingleTickerProviderStateMixin {
  bool isLoading = true;
  bool hasError = false;

  // separated lists
  List<dynamic> pendingList = [];
  List<dynamic> otherList = [];

  // processing ids to disable buttons while API call in progress
  final Set<int> _processingIds = {};

  // center kitchen id (change as needed or pass via constructor)
  final int centerKitchenId = 5;

  // APIs
  static const String _fetchUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/show_by_center_kitchen/show_by_center_kitchen.php";
  static const String _updateStatusUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/update_status/update_status.php";

  // image base (same pattern used in your original file)
  static const String _imageBase =
      "https://nagpalcholebhature.in/nagpals/franchise/services/servicesrequest/services_request_form/apply/";

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchServicesData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchServicesData() async {
    try {
      setState(() {
        isLoading = true;
        hasError = false;
      });

      final resp = await http
          .post(Uri.parse(_fetchUrl),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'CenterKitchenId': centerKitchenId}))
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        if (body is Map && body['status'] == 'success' && body['data'] is List) {
          final list = List<dynamic>.from(body['data']);
          final pending = <dynamic>[];
          final others = <dynamic>[];
          for (var item in list) {
            final st = (item['status'] ?? '').toString().toLowerCase();
            if (st == 'pending') pending.add(item);
            else others.add(item);
          }
          setState(() {
            pendingList = pending;
            otherList = others;
            isLoading = false;
          });
        } else {
          setState(() {
            pendingList = [];
            otherList = [];
            isLoading = false;
          });
        }
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    } catch (e) {
      debugPrint('fetchServicesData error: $e');
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String formatDateFromRequest(dynamic requestDate) {
    try {
      final dateStr = requestDate?['date']?.toString();
      if (dateStr == null) return 'Unknown';
      final dt = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<void> _updateStatus(dynamic servicesRequestId, String newStatus) async {
    // parse id as int
    final idInt = servicesRequestId is int ? servicesRequestId : (servicesRequestId != null ? int.tryParse(servicesRequestId.toString()) : null);
    if (idInt == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$newStatus Confirmation'),
        content: Text('Mark request #$idInt as "$newStatus"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(newStatus)),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _processingIds.add(idInt));
    try {
      final payload = {'services_request_id': servicesRequestId.toString(), 'status': newStatus};
      final resp = await http
          .post(Uri.parse(_updateStatusUrl),
              headers: {'Content-Type': 'application/json'}, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode == 200) {
        bool success = false;
        try {
          final body = jsonDecode(resp.body);
          if (body is Map && (body['status'] == 'success' || body['message'] == 'success')) success = true;
          else success = true; // treat 200 as success even if body different
        } catch (_) {
          success = true;
        }

        if (success) {
          // move item from pendingList to otherList and update its status
          setState(() {
            final idx = pendingList.indexWhere((e) {
              final idVal = e['services_request_id'] ?? e['id'];
              return idVal != null && idVal.toString() == servicesRequestId.toString();
            });
            if (idx != -1) {
              final item = pendingList.removeAt(idx);
              item['status'] = newStatus;
              otherList.insert(0, item);
            } else {
              final idx2 = otherList.indexWhere((e) {
                final idVal = e['services_request_id'] ?? e['id'];
                return idVal != null && idVal.toString() == servicesRequestId.toString();
              });
              if (idx2 != -1) otherList[idx2]['status'] = newStatus;
            }
          });

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Request #$idInt marked as $newStatus'), backgroundColor: Colors.green));
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Server failed to update status'), backgroundColor: Colors.red));
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Update failed (${resp.statusCode})'), backgroundColor: Colors.red));
      }
    } catch (e) {
      debugPrint('update status error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Network error while updating status'), backgroundColor: Colors.red));
      }
    } finally {
      setState(() => _processingIds.remove(idInt));
    }
  }

  Widget _buildCard(dynamic item, {required bool showActions}) {
    final imgPath = item['services_media']?.toString() ?? '';
    final imgUrl = imgPath.isEmpty ? null : '$_imageBase$imgPath';

    final serviceCategory = item['service_category'] ?? 'Unknown';
    final message = item['services_message'] ?? '';
    final formattedDate = formatDateFromRequest(item['request_date']);
    final status = item['status'] ?? 'N/A';
    final color = getStatusColor(status);
    final remarks = item['remarks'];
    final franchiseName = item['franchise_name'] ?? '-';
    final placeState = '${item['franchise_place'] ?? '-'}, ${item['franchise_state'] ?? '-'}';
    final servicesRequestId = item['services_request_id'] ?? item['services_requestId'] ?? item['id'];
    final int? idInt = servicesRequestId is int ? servicesRequestId : (servicesRequestId != null ? int.tryParse(servicesRequestId.toString()) : null);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 5,
        shadowColor: Colors.deepOrangeAccent.shade100,
        child: Container(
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
              // Image banner
              if (imgUrl != null)
                ClipRRect(
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                  child: Image.network(
                    imgUrl,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => Container(
                      height: 180,
                      color: Colors.grey.shade200,
                      child: const Center(child: Icon(Icons.image_not_supported, color: Colors.grey)),
                    ),
                  ),
                )
              else
                Container(height: 120, decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16))), child: Center(child: CircleAvatar(radius: 28, backgroundColor: Colors.orange.shade200, child: Text((franchiseName.isNotEmpty ? franchiseName[0].toUpperCase() : '?'), style: const TextStyle(color: Colors.white, fontSize: 20))))),

              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // Title and Status
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      const Icon(Icons.category_outlined, color: Colors.deepOrange, size: 22),
                      const SizedBox(width: 6),
                      Text(serviceCategory, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    ]),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ]),
                  const SizedBox(height: 6),

                  // message
                  Text(message, style: const TextStyle(fontSize: 15, color: Colors.black87)),
                  const SizedBox(height: 10),

                  // Date & remarks
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(formattedDate, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                    if (remarks != null) Text(remarks.toString(), style: const TextStyle(fontSize: 13, color: Colors.orange)),
                  ]),
                  const Divider(height: 20),

                  // franchise info
                  Row(children: [
                    const Icon(Icons.person_outline, color: Colors.grey, size: 20),
                    const SizedBox(width: 6),
                    Text(franchiseName, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
                    const SizedBox(width: 6),
                    Expanded(child: Text(placeState, style: const TextStyle(fontSize: 14, color: Colors.black54))),
                  ]),

                  // actions
                  if (showActions) const SizedBox(height: 12),
                  if (showActions)
                    Row(children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: (idInt == null || _processingIds.contains(idInt)) ? null : () => _updateStatus(idInt, 'Approved'),
                          style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.orange.shade300)),
                          child: _processingIds.contains(idInt) ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Approve'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: (idInt == null || _processingIds.contains(idInt)) ? null : () => _updateStatus(idInt, 'Rejected'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 14)),
                          child: _processingIds.contains(idInt) ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Reject'),
                        ),
                      ),
                    ]),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = const Color(0xFFFF6A00);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Requests'),
        backgroundColor: const Color.fromARGB(255, 249, 236, 121),
        elevation: 0,
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.deepOrange,
          labelColor: Colors.black87,
          unselectedLabelColor: Colors.black54,
          tabs: const [Tab(text: 'Pending'), Tab(text: 'Rejected')],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [const Color.fromARGB(255, 249, 236, 121), Colors.grey.shade200], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.deepOrangeAccent))
            : hasError
                ? Center(
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Icon(Icons.error_outline, color: Colors.redAccent, size: 60),
                      const SizedBox(height: 10),
                      const Text("Failed to load data.\nPlease check your connection.", textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(onPressed: fetchServicesData, icon: const Icon(Icons.refresh), label: const Text("Retry"), style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrangeAccent, foregroundColor: Colors.white)),
                    ]),
                  )
                : TabBarView(controller: _tabController, children: [
                    // Pending tab
                    RefreshIndicator(
                      onRefresh: fetchServicesData,
                      color: Colors.deepOrangeAccent,
                      child: pendingList.isEmpty
                          ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [SizedBox(height: MediaQuery.of(context).size.height * 0.2), Icon(Icons.work_off_outlined, color: Colors.grey.shade500, size: 60), const SizedBox(height: 12), const Center(child: Text("No pending requests"))])
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              itemCount: pendingList.length,
                              itemBuilder: (context, index) => _buildCard(pendingList[index], showActions: true),
                            ),
                    ),

                    // Rejected tab (others)
                    RefreshIndicator(
                      onRefresh: fetchServicesData,
                      color: Colors.deepOrangeAccent,
                      child: otherList.isEmpty
                          ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [SizedBox(height: MediaQuery.of(context).size.height * 0.2), Icon(Icons.check_circle_outline, color: Colors.grey.shade500, size: 60), const SizedBox(height: 12), const Center(child: Text("No approved/rejected requests"))])
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              itemCount: otherList.length,
                              itemBuilder: (context, index) => _buildCard(otherList[index], showActions: false),
                            ),
                    ),
                  ]),
      ),
      floatingActionButton: FloatingActionButton(backgroundColor: Colors.deepOrangeAccent, onPressed: fetchServicesData, child: const Icon(Icons.refresh, color: Colors.white)),
    );
  }
}
