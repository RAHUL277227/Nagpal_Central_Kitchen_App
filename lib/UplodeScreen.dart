import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final TextEditingController priceController = TextEditingController();

  File? selectedImage;
  List categories = [];
  int? selectedCategoryId;

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  Future<void> fetchCategories() async {
    try {
      var response = await http.get(Uri.parse(
          "https://nagpalcholebhature.in/nagpals/franchise/Product/category/categories_show/categories_show.php"));
      if (response.statusCode == 200) {
        setState(() {
          categories = json.decode(response.body);
        });
      }
    } catch (e) {
      print("Error loading categories: $e");
    }
  }

  Future<void> pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        selectedImage = File(pickedFile.path);
      });
    }
  }

Future<void> uploadProduct() async {
  if (selectedCategoryId == null ||
      nameController.text.isEmpty ||
      descController.text.isEmpty ||
      priceController.text.isEmpty ||
      selectedImage == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Please fill all fields and select image"),
        backgroundColor: Colors.red,
      ),
    );
    return;
  }

  try {
    var uri = Uri.parse(
        "https://nagpalcholebhature.in/nagpals/franchise/Product/product/product_insert_and_update/product_insert.php");

    var request = http.MultipartRequest("POST", uri);
    request.fields['category_id'] = selectedCategoryId.toString();
    request.fields['product_name'] = nameController.text;
    request.fields['product_subtitle'] = descController.text;
    request.fields['product_price'] = priceController.text;

    request.files.add(await http.MultipartFile.fromPath(
      'product_image',
      selectedImage!.path,
    ));

    var response = await request.send();
    var responseBody = await http.Response.fromStream(response);

    if (response.statusCode == 200) {
      var data = json.decode(responseBody.body);

      // ✅ clear all fields
      nameController.clear();
      descController.clear();
      priceController.clear();
      setState(() {
        selectedCategoryId = null;
        selectedImage = null;
      });

      // ✅ success snackbar (green)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data["message"] ?? "Product uploaded successfully!"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      // ❌ failure snackbar (red)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to upload product"),
          backgroundColor: Colors.red,
        ),
      );
    }
  } catch (e) {
    // ❌ error snackbar (red)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Error: $e"),
        backgroundColor: Colors.red,
      ),
    );
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              
              const SizedBox(height: 12),
              const Text(
                "Add New Product",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Upload photo section
              GestureDetector(
                onTap: pickImage,
                child: Container(
                  height: 160,
                  width: double.infinity,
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
                  child: Center(
                    child: selectedImage == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.arrow_upward,
                                  size: 40, color: Colors.black),
                              SizedBox(height: 8),
                              Text(
                                "Upload Product Photos",
                                style: TextStyle(fontWeight: FontWeight.w500),
                              ),
                            ],
                          )
                        : Image.file(selectedImage!, fit: BoxFit.cover),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // Name field
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: "Name",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Description field (one line)
              TextField(
                controller: descController,
                maxLines: 1,
                decoration: InputDecoration(
                  labelText: "Description",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Price field
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Price",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Category Dropdown
              DropdownButtonFormField<int>(
                value: selectedCategoryId,
                items: categories
                    .map<DropdownMenuItem<int>>((cat) => DropdownMenuItem<int>(
                          value: cat["category_id"],
                          child: Text(cat["category_name"]),
                        ))
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    selectedCategoryId = value;
                  });
                },
                decoration: InputDecoration(
                  labelText: "Select Category",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // Upload button
              Center(
                child: Container(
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
                  child: TextButton(
                    onPressed: uploadProduct,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 12,
                      ),
                      child: Text(
                        "Upload Product",
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
