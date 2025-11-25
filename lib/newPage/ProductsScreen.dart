import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class ProductsCategoryScreen extends StatefulWidget {
  const ProductsCategoryScreen({super.key});

  @override
  State<ProductsCategoryScreen> createState() => _ProductsCategoryScreenState();
}

class _ProductsCategoryScreenState extends State<ProductsCategoryScreen> {
  final String categoryUrl =
      "https://nagpalcholebhature.in/nagpals/franchise/Product/category/categories_show/categories_show.php";

  List categories = [];
  List products = [];
  bool isLoading = false;
  bool isProductLoading = false;
  int selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    fetchCategories();
  }

  String safeCategoryUrl(String? path) {
    if (path == null || path.isEmpty) {
      return "https://via.placeholder.com/150";
    }
    return "https://nagpalcholebhature.in/nagpals/franchise/Product/category/category_insert/$path";
  }

  String safeProductUrl(String? path) {
    if (path == null || path.isEmpty) {
      return "https://via.placeholder.com/150";
    }
    return "https://nagpalcholebhature.in/nagpals/franchise/Product/product/product_insert_and_update/$path";
  }

  Future<void> fetchCategories() async {
    try {
      setState(() => isLoading = true);
      final response = await http.get(Uri.parse(categoryUrl));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          categories = data;
        });

        if (categories.isNotEmpty) {
          selectedIndex = 0;
          fetchProducts(categories[0]['category_id']);
        }
      }
    } catch (e) {
      debugPrint("Error fetching categories: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchProducts(int categoryId) async {
    try {
      setState(() {
        isProductLoading = true;
        products = [];
      });

      final url =
          "https://nagpalcholebhature.in/nagpals/franchise/Product/product/products_show/product_show.php?category_id=$categoryId";

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          products = data;
        });
      }
    } catch (e) {
      debugPrint("Error fetching products: $e");
    } finally {
      setState(() => isProductLoading = false);
    }
  }

  Future<void> _openEditDialog(Map product) async {
    final nameController = TextEditingController(text: product['product_name']);
    final subtitleController = TextEditingController(
      text: product['product_subtitle'],
    );
    final priceController = TextEditingController(
      text: product['product_price'],
    );
    File? imageFile;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Edit Product"),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                        );
                        if (picked != null) {
                          setStateDialog(() {
                            imageFile = File(picked.path);
                          });
                        }
                      },
                      child: CircleAvatar(
                        radius: 50,
                        backgroundImage: imageFile != null
                            ? FileImage(imageFile!)
                            : NetworkImage(
                                    safeProductUrl(product['product_image']),
                                  )
                                  as ImageProvider,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Product Name",
                      ),
                    ),
                    TextField(
                      controller: subtitleController,
                      decoration: const InputDecoration(
                        labelText: "Product Subtitle",
                      ),
                    ),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(
                        labelText: "Product Price",
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _updateProduct(
                      productId: product['product_id'].toString(),
                      categoryId: product['category_id'].toString(),
                      name: nameController.text,
                      subtitle: subtitleController.text,
                      price: priceController.text,
                      imageFile: imageFile,
                      oldImage: product['product_image'],
                    );
                    Navigator.pop(context);
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _updateProduct({
    required String productId,
    required String categoryId,
    required String name,
    required String subtitle,
    required String price,
    File? imageFile,
    required String oldImage,
  }) async {
    final uri = Uri.parse(
      "https://nagpalcholebhature.in/nagpals/franchise/Product/product/product_insert_and_update/product_update.php",
    );
    final request = http.MultipartRequest("POST", uri);

    request.fields['product_id'] = productId;
    request.fields['category_id'] = categoryId;
    request.fields['product_name'] = name;
    request.fields['product_subtitle'] = subtitle;
    request.fields['product_price'] = price;

    // If user selects new image
    if (imageFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath('product_image', imageFile.path),
      );
    } else {
      // send old image if not updating
      request.fields['product_image'] = oldImage;
    }

    try {
      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      debugPrint("Update response: $respStr");

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Product updated successfully")),
        );
        fetchProducts(int.parse(categoryId));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Failed: $respStr")));
      }
    } catch (e) {
      debugPrint("Error updating product: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 249, 236, 121),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Product Edit",
          style: TextStyle(fontFamily: "Cera", fontWeight: FontWeight.bold),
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
            : Row(
                children: [
                  // Category Sidebar
                  Container(
                    width: 90,
                    color: Colors.transparent,
                    child: ListView.builder(
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final cat = categories[index];
                        final isSelected = selectedIndex == index;
                        return InkWell(
                          onTap: () {
                            setState(() => selectedIndex = index);
                            fetchProducts(cat['category_id']);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.deepOrange.withOpacity(0.1)
                                  : Colors.transparent,
                              border: Border(
                                left: BorderSide(
                                  color: isSelected
                                      ? Colors.deepOrange
                                      : Colors.transparent,
                                  width: 4,
                                ),
                              ),
                            ),
                            child: Column(
                              children: [
                                CircleAvatar(
                                  backgroundColor: Colors.white54,
                                  radius: 25,
                                  backgroundImage: NetworkImage(
                                    safeCategoryUrl(cat['category_image']),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat['category_name'] ?? "",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.deepOrange
                                        : Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Products Grid
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.transparent,
                      child: isProductLoading
                          ? const Center(child: CircularProgressIndicator())
                          : GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 0.5,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                  ),
                              itemCount: products.length,
                              itemBuilder: (context, index) {
                                final product = products[index];
                                return InkWell(
                                  onTap: () => _openEditDialog(product),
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
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              const BorderRadius.vertical(
                                                top: Radius.circular(10),
                                              ),
                                          child: Image.network(
                                            safeProductUrl(
                                              product['product_image'],
                                            ),
                                            height: 120,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                product['product_name'] ?? '',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                product['product_subtitle'] ??
                                                    '',
                                                style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                "₹${product['product_price'] ?? '0.00'}",
                                                style: const TextStyle(
                                                  color: Colors.deepOrange,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
