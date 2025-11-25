import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AddServicesScreen extends StatefulWidget {
  const AddServicesScreen({super.key});

  @override
  State<AddServicesScreen> createState() => _AddServicesScreenState();
}

class _AddServicesScreenState extends State<AddServicesScreen> {
  // APIs
  static const String getUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/manpowerservices/manpower_services/services_show/services_show.php";

  static const String postUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/services/manpowerservices/manpower_services/service_insert/service_insert.php";

  bool _loading = true;
  String? _error;
  final List<_ManpowerService> _items = [];

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http.get(Uri.parse(getUrl));
      if (res.statusCode == 200) {
        final body = res.body.trim();

        // Some PHP endpoints return either a JSON array or an object with "data".
        final decoded = jsonDecode(body);
        List<dynamic> list;
        if (decoded is List) {
          list = decoded;
        } else if (decoded is Map && decoded['data'] is List) {
          list = decoded['data'];
        } else {
          list = [];
        }

        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(_ManpowerService.fromJsonSafe)
            .toList();

        setState(() {
          _items
            ..clear()
            ..addAll(parsed);
        });
      } else {
        _error = "Server error: ${res.statusCode}";
      }
    } catch (e) {
      _error = "Failed to load: $e";
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openAddBottomSheet() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => const _AddManpowerSheet(),
    );

    if (added == true) {
      await _fetch();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Manpower added")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [const Color.fromARGB(255, 249, 236, 121), Colors.grey.shade200],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              elevation: 0,
              backgroundColor: Colors.transparent,
              centerTitle: true,
              title: const Text(
                "Manpower Services",
                style: TextStyle(fontWeight: FontWeight.w800, color: Colors.black),
              ),
            ),
          ],
          body: RefreshIndicator(
            onRefresh: _fetch,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                // Top Add container (tap to add)
                GestureDetector(
                  onTap: _openAddBottomSheet,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.yellow.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(2.5, 3), blurRadius: 0),
                      ],
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.person_add_alt_1_rounded, color: Colors.black),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Add Manpower",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.black)
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                if (_loading) ...[
                  for (int i = 0; i < 6; i++) _skeletonCard(),
                ] else if (_error != null) ...[
                  const SizedBox(height: 40),
                  Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: FilledButton(
                      onPressed: _fetch,
                      child: const Text("Retry"),
                    ),
                  ),
                ] else if (_items.isEmpty) ...[
                  const SizedBox(height: 40),
                  const Center(
                    child: Text(
                      "No manpower services found.",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else ...[
                  for (final s in _items) _serviceCard(s),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _serviceCard(_ManpowerService s) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x11000000), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: const Icon(Icons.handyman_rounded, color: Colors.black),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.serviceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  s.deliveryTime.isNotEmpty ? s.deliveryTime : '—',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            s.priceDisplay,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  Widget _skeletonCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      height: 78,
      decoration: BoxDecoration(
        color: const Color(0xFFEFEFEF),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _ManpowerService {
  final int id;
  final String serviceName;
  final int price;
  final String deliveryTime;

  _ManpowerService({
    required this.id,
    required this.serviceName,
    required this.price,
    required this.deliveryTime,
  });

  String get priceDisplay => price > 0 ? "₹$price" : "₹0";

  /// Safe parser to handle varied key naming
  factory _ManpowerService.fromJsonSafe(Map<String, dynamic> json) {
    int id = 0;
    if (json['id'] is num) id = (json['id'] as num).toInt();
    if (json['service_id'] is num) id = (json['service_id'] as num).toInt();

    String name = (json['service_name'] ?? json['name'] ?? '').toString();
    int price = 0;
    final rawPrice = json['service_price'] ?? json['price'];
    if (rawPrice is num) price = rawPrice.toInt();
    if (rawPrice is String) price = int.tryParse(rawPrice) ?? 0;

    String dt =
        (json['service_delivery_time'] ?? json['delivery_time'] ?? '').toString();

    return _ManpowerService(id: id, serviceName: name, price: price, deliveryTime: dt);
  }
}

/// Bottom sheet to add manpower (JSON POST)
class _AddManpowerSheet extends StatefulWidget {
  const _AddManpowerSheet();

  @override
  State<_AddManpowerSheet> createState() => _AddManpowerSheetState();
}

class _AddManpowerSheetState extends State<_AddManpowerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _categoryIdCtrl = TextEditingController(text: "1");
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _deliveryCtrl = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _categoryIdCtrl.dispose();
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _deliveryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final url =
        "https://nagpalcholebhature.in/nagpals/franchise/services/manpowerservices/manpower_services/service_insert/service_insert.php";

    final payload = {
      "category_id": int.tryParse(_categoryIdCtrl.text.trim()) ?? 1,
      "service_name": _nameCtrl.text.trim(),
      "service_price": int.tryParse(_priceCtrl.text.trim()) ?? 0,
      "service_delivery_time": _deliveryCtrl.text.trim(),
    };

    setState(() => _submitting = true);
    try {
      final res = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        throw "Server ${res.statusCode}: ${res.body}";
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed: $e")),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _dec(String label, [String? hint]) => InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      );

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.of(context).viewInsets;
    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0x22000000),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              const SizedBox(height: 12),
              const Text("Add Manpower",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _categoryIdCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _dec("Category ID", "e.g. 1"),
                      validator: (v) =>
                          (int.tryParse(v?.trim() ?? "") == null) ? "Enter valid number" : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: _dec("Service Name", "e.g. Electrician Visit"),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? "Required" : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: _dec("Service Price (₹)", "e.g. 499"),
                      validator: (v) =>
                          (int.tryParse(v?.trim() ?? "") == null) ? "Enter amount" : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _deliveryCtrl,
                      decoration: _dec("Delivery Time", "e.g. 2 Hours"),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? "Required" : null,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                                width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text("Add"),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 
