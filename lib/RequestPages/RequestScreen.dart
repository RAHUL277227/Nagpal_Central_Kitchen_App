import 'package:flutter/material.dart';
import 'package:nagpal_centralkitchen/newPage/AllMarketing.dart';
import 'package:nagpal_centralkitchen/newPage/ManpowerReqPage.dart';
import 'package:nagpal_centralkitchen/newPage/ServicesReqPage.dart';

/// Main Tabs Screen
class RequestTabsScreen extends StatefulWidget {
  const RequestTabsScreen({super.key});

  @override
  State<RequestTabsScreen> createState() => _RequestTabsScreenState();
}

class _RequestTabsScreenState extends State<RequestTabsScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // 3 tabs
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 249, 236, 121),
          centerTitle: true,
          title: const Text(
            "Requests",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          bottom: const TabBar(
            dividerColor: Colors.transparent,
            labelColor: Colors.black,
            unselectedLabelColor: Colors.black45,
            indicatorColor: Colors.black,
            tabs: [
              Tab(text: "ManPower"),
              Tab(text: "Services"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ManpowerReqPage(),
            ServicesReqPage(),
          ],
        ),
      ),
    );
  }
}