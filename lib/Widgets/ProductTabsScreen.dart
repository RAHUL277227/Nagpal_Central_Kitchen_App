import 'package:flutter/material.dart';
import 'package:nagpal_centralkitchen/ServicesUplode.dart';
import 'package:nagpal_centralkitchen/UplodeScreen.dart';
import 'package:nagpal_centralkitchen/newPage/AddCategorys.dart';

class ProductTabsScreen extends StatelessWidget {
  const ProductTabsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3, // number of tabs
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 249, 236, 121),
          centerTitle: true,
          title: Image.asset(
            "assets/images/logo.png",
            fit: BoxFit.cover,
            scale: 6,
          ),
          bottom: const TabBar(
            dividerColor: Colors.transparent,
            labelColor: Colors.black,
            indicatorColor: Colors.black,
            tabs: [
              Tab(text: "Product"),
              Tab(text: "Category"),
              Tab(text: "ManPower"),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AddProductScreen(),
            Addcategorys(),
            AddServicesScreen(),
          ],
        ),
      ),
    );
  }
}
