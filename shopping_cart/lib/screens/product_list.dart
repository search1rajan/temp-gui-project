import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:shopping_cart/models/product.dart';
import 'package:shopping_cart/providers/cart_provider.dart';
import 'package:shopping_cart/screens/product_details_screen.dart';

class ProductList extends StatelessWidget {
  ProductList({super.key});

  static const Color primaryBlue = Color(0xFF087CF0);
  static const Color darkBlue = Color(0xFF102653);
  static const Color lightBlue = Color(0xFFF0F7FE);

  final List<Product> products = [
    Product(
      id: 1,
      name: 'iPhone 18 Pro Max',
      price: 326000,
      imageUrl: 'https://fdn2.gsmarena.com/vv/pics/apple/apple-iphone18-pro-max-2.jpg',
    ),
    Product(
      id: 2,
      name: 'T-Shirt',
      price: 499,
      imageUrl: 'https://warriorworld.in/cdn/shop/files/6640-Grey.jpg?v=1764617155&width=1600',
    ),
    Product(
      id: 3,
      name: 'Shoes',
      price: 10000,
      imageUrl: 'https://file.aiquickdraw.com/imgcompressed/img/compressed_f8769206cd169f1edea6929c085e5cc1.webp',
    ),
    Product(
      id: 4,
      name: 'Bag',
      price: 1499,
      imageUrl: 'https://freepngimg.com/thumb/bag/130644-bag-backpack-free-download-image.png',
    ),
    Product(
      id: 5,
      name: 'Laptop',
      price: 211190,
      imageUrl: 'https://dellstatic.luroconnect.com/media/catalog/product/cache/74ae05ef3745aec30d7f5a287debd7f5/l/a/laptop-alienware-ac16250-gallery-2_3.jpg',
    ),
    Product(
      id: 6,
      name: 'Smart Watch',
      price: 3499,
      imageUrl:
          'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=600',
    ),
  ];

  String formatPrice(num price) {
    return NumberFormat('#,##,##0', 'en_IN').format(price);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkBlue),
          onPressed: () {
            context.read<CartProvider>().changeTab(0);
          },
        ),
        title: const Text(
          'Products',
          style: TextStyle(
            color: darkBlue,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: darkBlue),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              onPressed: () {
                context.read<CartProvider>().changeTab(2);
              },
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.shopping_cart_outlined,
                    color: darkBlue,
                    size: 27,
                  ),
                  if (cart.totalItems > 0)
                    Positioned(
                      right: -9,
                      top: -8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 19,
                          minHeight: 19,
                        ),
                        child: Text(
                          '${cart.totalItems}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _ProductsBody(
          products: products,
          cart: cart,
          formatPrice: formatPrice,
        ),
      ),
    );
  }
}

class _ProductsBody extends StatefulWidget {
  final List<Product> products;
  final CartProvider cart;
  final String Function(num) formatPrice;

  const _ProductsBody({
    required this.products,
    required this.cart,
    required this.formatPrice,
  });

  @override
  State<_ProductsBody> createState() => _ProductsBodyState();
}

class _ProductsBodyState extends State<_ProductsBody> {
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';
  String selectedCategory = 'All';
  String sortBy = 'Default';

  final Set<int> wishlist = {};

  final List<Map<String, dynamic>> categories = [
    {'name': 'All', 'icon': Icons.grid_view_rounded},
    {'name': 'Mobiles', 'icon': Icons.phone_android},
    {'name': 'Fashion', 'icon': Icons.checkroom},
    {'name': 'Shoes', 'icon': Icons.directions_run},
    {'name': 'Bags', 'icon': Icons.backpack_outlined},
    {'name': 'Electronics', 'icon': Icons.laptop_mac},
    {'name': 'More', 'icon': Icons.apps},
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  List<Product> get filteredProducts {
    List<Product> result = widget.products.where((product) {
      final name = product.name.toLowerCase();
      final matchesSearch = name.contains(searchQuery.toLowerCase());

      bool matchesCategory = true;

      switch (selectedCategory) {
        case 'Mobiles':
          matchesCategory =
              name.contains('iphone') ||
              name.contains('mobile') ||
              name.contains('phone');
          break;
        case 'Fashion':
          matchesCategory = name.contains('shirt');
          break;
        case 'Shoes':
          matchesCategory = name.contains('shoes');
          break;
        case 'Bags':
          matchesCategory = name.contains('bag');
          break;
        case 'Electronics':
          matchesCategory =
              name.contains('laptop') ||
              name.contains('watch') ||
              name.contains('iphone');
          break;
        case 'More':
          matchesCategory = name.contains('watch') || name.contains('laptop');
          break;
      }

      return matchesSearch && matchesCategory;
    }).toList();

    if (sortBy == 'Price: Low to High') {
      result.sort((a, b) => a.price.compareTo(b.price));
    } else if (sortBy == 'Price: High to Low') {
      result.sort((a, b) => b.price.compareTo(a.price));
    } else if (sortBy == 'Name') {
      result.sort((a, b) => a.name.compareTo(b.name));
    }

    return result;
  }

  void showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'Sort Products',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              ...[
                'Default',
                'Price: Low to High',
                'Price: High to Low',
                'Name',
              ].map(
                (option) => ListTile(
                  title: Text(option),
                  trailing: sortBy == option
                      ? const Icon(
                          Icons.check_circle,
                          color: ProductList.primaryBlue,
                        )
                      : null,
                  onTap: () {
                    setState(() {
                      sortBy = option;
                    });
                    Navigator.pop(sheetContext);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = filteredProducts;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search for products...',
              hintStyle: const TextStyle(color: Colors.blueGrey),
              prefixIcon: const Icon(Icons.search, color: Colors.blueGrey),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          searchQuery = '';
                        });
                      },
                      icon: const Icon(Icons.close),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFDCE7F2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFDCE7F2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: ProductList.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),

        SizedBox(
          height: 96,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final category = categories[index];
              final name = category['name'] as String;
              final icon = category['icon'] as IconData;
              final selected = selectedCategory == name;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedCategory = name;
                  });
                },
                child: SizedBox(
                  width: 76,
                  child: Column(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: selected
                              ? ProductList.primaryBlue
                              : ProductList.lightBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          icon,
                          color: selected
                              ? Colors.white
                              : ProductList.primaryBlue,
                          size: 27,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: selected
                              ? ProductList.primaryBlue
                              : ProductList.darkBlue,
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'All Products',
                      style: TextStyle(
                        color: ProductList.darkBlue,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${visibleProducts.length} products available',
                      style: const TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: showSortOptions,
                icon: const Icon(Icons.swap_vert, size: 18),
                label: const Text('Sort'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ProductList.primaryBlue,
                  side: const BorderSide(color: Color(0xFFDCE7F2)),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: visibleProducts.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off, size: 60, color: Colors.blueGrey),
                      SizedBox(height: 12),
                      Text(
                        'No products found',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  itemCount: visibleProducts.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    mainAxisExtent: 310,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final product = visibleProducts[index];
                    final quantity = widget.cart.quantities[product.id] ?? 0;
                    final isWishlisted = wishlist.contains(product.id);

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE0EAF4)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: Material(
                                      color: ProductList.lightBlue,
                                      borderRadius: BorderRadius.circular(12),
                                      child: InkWell(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ProductDetailsScreen(
                                                    product: product,
                                                  ),
                                            ),
                                          );
                                        },
                                        child: Image.network(
                                          product.imageUrl,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 5,
                                    top: 5,
                                    child: Material(
                                      color: Colors.white,
                                      shape: const CircleBorder(),
                                      child: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        constraints: const BoxConstraints(
                                          minWidth: 36,
                                          minHeight: 36,
                                        ),
                                        onPressed: () {
                                          setState(() {
                                            if (isWishlisted) {
                                              wishlist.remove(product.id);
                                            } else {
                                              wishlist.add(product.id);
                                            }
                                          });
                                        },
                                        icon: Icon(
                                          isWishlisted
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          size: 20,
                                          color: isWishlisted
                                              ? Colors.red
                                              : Colors.blueGrey,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 9),

                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: ProductList.darkBlue,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 5),

                            const Row(
                              children: [
                                Icon(
                                  Icons.star,
                                  color: Color(0xFFFFB627),
                                  size: 16,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  '4.5',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  '(1.2k)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.blueGrey,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 6),

                            Text(
                              '₹ ${widget.formatPrice(product.price)}',
                              maxLines: 1,
                              style: const TextStyle(
                                color: ProductList.darkBlue,
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 8),

                            SizedBox(
                              height: 38,
                              width: double.infinity,
                              child: quantity == 0
                                  ? ElevatedButton(
                                      onPressed: () {
                                        widget.cart.addToCart(product);
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            ProductList.primaryBlue,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            9,
                                          ),
                                        ),
                                      ),
                                      child: const FittedBox(
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.shopping_cart_outlined,
                                              size: 17,
                                            ),
                                            SizedBox(width: 6),
                                            Text('Add to Cart'),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: ProductList.lightBlue,
                                        borderRadius: BorderRadius.circular(9),
                                        border: Border.all(
                                          color: ProductList.primaryBlue,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceAround,
                                        children: [
                                          IconButton(
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 35,
                                              minHeight: 35,
                                            ),
                                            onPressed: () {
                                              widget.cart.decreaseQuantity(
                                                product,
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.remove,
                                              color: ProductList.primaryBlue,
                                              size: 19,
                                            ),
                                          ),
                                          Flexible(
                                            child: Text(
                                              '$quantity',
                                              style: const TextStyle(
                                                color: ProductList.darkBlue,
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 35,
                                              minHeight: 35,
                                            ),
                                            onPressed: () {
                                              widget.cart.increaseQuantity(
                                                product,
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.add,
                                              color: ProductList.primaryBlue,
                                              size: 19,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
