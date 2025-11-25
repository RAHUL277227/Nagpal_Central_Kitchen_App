import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class ManpowerReqPage extends StatefulWidget {
  const ManpowerReqPage({super.key});

  @override
  State<ManpowerReqPage> createState() => _ManpowerReqPageState();
}

class _ManpowerReqPageState extends State<ManpowerReqPage>
    with SingleTickerProviderStateMixin {
  bool isLoading = true;
  bool hasError = false;

  // lists separated by status
  List<dynamic> pendingList = [];
  List<dynamic> otherList = [];

  // processing IDs to disable buttons while request in-progress
  final Set<int> _processingIds = {};

  // center kitchen id — change if needed
  final int centerKitchenId = 5;

  // APIs
  static const String _fetchUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/manpowerservices/marketing_service_apply/show_by_center_kitchen_id/show_by_center_kitchen_id.php";
  static const String _updateStatusUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/manpowerservices/marketing_service_apply/update_status/update_status.php";

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchManpowerData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchManpowerData() async {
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
        final data = jsonDecode(resp.body);
        if (data['status'] == 'success' && data['data'] is List) {
          final list = List<dynamic>.from(data['data']);
          // partition lists
          final pending = <dynamic>[];
          final others = <dynamic>[];
          for (var item in list) {
            final st = (item['status'] ?? '').toString().toLowerCase();
            if (st == 'pending') {
              pending.add(item);
            } else {
              others.add(item);
            }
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
      debugPrint('Error fetching manpower data: $e');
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

  String formatDateFromApplied(dynamic appliedAt) {
    try {
      final dateStr = appliedAt?['date']?.toString();
      if (dateStr == null) return 'Unknown';
      final dt = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(dt);
    } catch (_) {
      return 'Unknown';
    }
  }

  Future<void> _updateStatus(int applyId, String newStatus) async {
    // confirm
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$newStatus Confirmation'),
        content: Text(
            'Are you sure you want to mark application #$applyId as "$newStatus"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(newStatus)),
        ],
      ),
    );

    if (ok != true) return;

    setState(() {
      _processingIds.add(applyId);
    });

    try {
      final payload = {'apply_id': applyId, 'status': newStatus};
      final resp = await http
          .post(Uri.parse(_updateStatusUrl),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(payload))
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode == 200) {
        // try parse success
        bool success = false;
        try {
          final body = jsonDecode(resp.body);
          if (body is Map && (body['status'] == 'success' || body['message'] == 'success')) {
            success = true;
          } else {
            // sometimes API returns some other structure; treat 200 as success
            success = true;
          }
        } catch (_) {
          success = true;
        }

        if (success) {
          // move item from pendingList to otherList (update status)
          setState(() {
            final idx = pendingList.indexWhere((e) {
              final idVal = e['apply_id'] ?? e['id'];
              return idVal != null && idVal.toString() == applyId.toString();
            });
            if (idx != -1) {
              final item = pendingList.removeAt(idx);
              item['status'] = newStatus;
              otherList.insert(0, item);
            } else {
              // if not found in pending, maybe update in other list
              final idx2 = otherList.indexWhere((e) {
                final idVal = e['apply_id'] ?? e['id'];
                return idVal != null && idVal.toString() == applyId.toString();
              });
              if (idx2 != -1) {
                otherList[idx2]['status'] = newStatus;
              }
            }
          });

          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Application #$applyId marked as $newStatus'),
            backgroundColor: Colors.green,
          ));
        } else {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Failed to update status (server response)'),
            backgroundColor: Colors.red,
          ));
        }
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed to update status (${resp.statusCode})'),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      debugPrint('Update status error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Network error while updating status'),
        backgroundColor: Colors.red,
      ));
    } finally {
      setState(() {
        _processingIds.remove(applyId);
      });
    }
  }

  Widget _buildCard(dynamic item, {required bool showActions}) {
    final serviceName = item['service_name'] ?? 'Unknown Service';
    final formattedDate = formatDateFromApplied(item['applied_at']);
    final status = item['status'] ?? 'N/A';
    final color = getStatusColor(status);
    final price = item['service_price'] ?? '0.00';
    final fullName = item['full_name'] ?? '-';
    final phone = item['phone'] ?? '-';
    final place = item['franchise_place'] ?? '-';
    final applyId = item['apply_id'] ?? item['applyId'] ?? item['id'];

    final int? applyIdInt = applyId is int ? applyId : (applyId != null ? int.tryParse(applyId.toString()) : null);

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
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // header row
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                const Icon(Icons.work_outline, color: Colors.deepOrange, size: 22),
                const SizedBox(width: 6),
                Text(serviceName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ]),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ]),
            const SizedBox(height: 8),

            // Price + Date
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('₹$price', style: const TextStyle(fontSize: 16, color: Colors.deepOrange, fontWeight: FontWeight.bold)),
              Text(formattedDate, style: const TextStyle(fontSize: 13, color: Colors.grey)),
            ]),
            const Divider(height: 20),

            // user info
            Row(children: [
              const Icon(Icons.person_outline, color: Colors.grey, size: 20),
              const SizedBox(width: 6),
              Text('$fullName | $phone', style: const TextStyle(fontSize: 14, color: Colors.black87)),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
              const SizedBox(width: 6),
              Expanded(child: Text('$place', style: const TextStyle(fontSize: 14, color: Colors.black54))),
            ]),

            // actions
            if (showActions) const SizedBox(height: 12),
            if (showActions)
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: (applyIdInt == null || _processingIds.contains(applyIdInt))
                        ? null
                        : () => _updateStatus(applyIdInt, 'Approved'),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.orange.shade300)),
                    child: _processingIds.contains(applyIdInt)
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Approve'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (applyIdInt == null || _processingIds.contains(applyIdInt))
                        ? null
                        : () => _updateStatus(applyIdInt, 'Rejected'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: _processingIds.contains(applyIdInt)
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Reject'),
                  ),
                ),
              ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 249, 236, 121),
        elevation: 0,
        centerTitle: true,
        title: TabBar(
          controller: _tabController,
          indicatorColor: Colors.deepOrange,
          labelColor: Colors.black87,
          unselectedLabelColor: Colors.black54,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            const Color.fromARGB(255, 249, 236, 121),
            Colors.grey.shade200,
          ], begin: Alignment.topLeft, end: Alignment.bottomRight),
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
                    ElevatedButton.icon(
                      onPressed: fetchManpowerData,
                      icon: const Icon(Icons.refresh),
                      label: const Text("Retry"),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrangeAccent, foregroundColor: Colors.white),
                    )
                  ]))
                : TabBarView(controller: _tabController, children: [
                    // Pending Tab
                    RefreshIndicator(
                      onRefresh: fetchManpowerData,
                      color: Colors.deepOrangeAccent,
                      child: pendingList.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                Icon(Icons.work_off_outlined, color: Colors.grey.shade500, size: 60),
                                const SizedBox(height: 12),
                                const Center(child: Text("No pending requests")),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              itemCount: pendingList.length,
                              itemBuilder: (context, index) => _buildCard(pendingList[index], showActions: true),
                            ),
                    ),

                    // Rejected tab (shows everything that's not pending)
                    RefreshIndicator(
                      onRefresh: fetchManpowerData,
                      color: Colors.deepOrangeAccent,
                      child: otherList.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: [
                                SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                                Icon(Icons.check_circle_outline, color: Colors.grey.shade500, size: 60),
                                const SizedBox(height: 12),
                                const Center(child: Text("No approved/rejected requests")),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(12),
                              itemCount: otherList.length,
                              itemBuilder: (context, index) => _buildCard(otherList[index], showActions: false),
                            ),
                    ),
                  ]),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepOrangeAccent,
        onPressed: fetchManpowerData,
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}
