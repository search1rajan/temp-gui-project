import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'package:shopping_cart/models/product.dart';
import 'package:shopping_cart/providers/cart_provider.dart';
import 'package:shopping_cart/screens/product_details_screen.dart';

const Color primaryColor = Color(0xFF0878F9);
const Color darkColor = Color(0xFF102A56);
const Color backgroundColor = Color(0xFFF8FBFF);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String searchQuery = '';
  String selectedCategory = 'All';

  bool matchesCategory(Product product) {
    final name = product.name.toLowerCase();
    switch (selectedCategory) {
      case 'All':
        return true;
      case 'Mobiles':
        return name.contains('phone') ||
            name.contains('mobile') ||
            name.contains('iphone');
      case 'Fashion':
        return name.contains('shirt') ||
            name.contains('fashion') ||
            name.contains('cloth');
      case 'Shoes':
        return name.contains('shoe');
      case 'Bags':
        return name.contains('bag');
      case 'Electronics':
        return name.contains('laptop') ||
            name.contains('computer') ||
            name.contains('phone');
      default:
        return true;
    }
  }

  bool matchesSearch(Product product) {
    final query = searchQuery.trim().toLowerCase();
    final name = product.name.toLowerCase();

    // Search aliases: searching 'mobile' should also find iPhone.
    final matchesName =
        query.isEmpty ||
        name.contains(query) ||
        ((query == 'mobile' ||
                query == 'mobiles' ||
                query == 'phone' ||
                query == 'phones') &&
            (name.contains('iphone') ||
                name.contains('phone') ||
                name.contains('mobile'))) ||
        ((query == 'fashion' || query == 'clothes' || query == 'clothing') &&
            (name.contains('shirt') || name.contains('cloth')));

    return matchesName && matchesCategory(product);
  }

  static final List<Product> products = [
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
  ];

  static final List<_TrendingProduct> trendingProducts = [
    _TrendingProduct(
      product: products[0],
      oldPrice: 69999,
      rating: '4.6',
      reviews: '1.2k',
      badge: '15% OFF',
      badgeColor: Colors.red,
    ),
    _TrendingProduct(
      product: products[2],
      oldPrice: 12499,
      rating: '4.5',
      reviews: '2.1k',
      badge: '20% OFF',
      badgeColor: Colors.red,
    ),
    _TrendingProduct(
      product: products[3],
      oldPrice: 2999,
      rating: '4.7',
      reviews: '3.4k',
      badge: 'BEST SELLER',
      badgeColor: Colors.green,
    ),
    _TrendingProduct(
      product: products[1],
      oldPrice: 999,
      rating: '4.4',
      reviews: '856',
      badge: 'NEW',
      badgeColor: Colors.green,
    ),
  ];

  String formatPrice(num price) {
    return NumberFormat('#,##,##0', 'en_IN').format(price);
  }

  void openProductDetails(BuildContext context, Product product) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: product)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final filteredProducts = products.where(matchesSearch).toList();
    final filteredTrendingProducts = trendingProducts
        .where((item) => matchesSearch(item.product))
        .toList();
    final distinctCartItems = cart.cartItems.length;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // HEADER
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 14, 18),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shopping_cart,
                      color: primaryColor,
                      size: 40,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Shopping Cart',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: darkColor,
                            ),
                          ),
                          Text(
                            'Shop More, Save More',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          onPressed: () {
                            context.read<CartProvider>().changeTab(2);
                          },
                          icon: const Icon(
                            Icons.shopping_cart_outlined,
                            color: darkColor,
                            size: 28,
                          ),
                        ),
                        if (distinctCartItems > 0)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '$distinctCartItems',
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
                  ],
                ),
              ),
            ),

            // SEARCH BAR
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  onChanged: (value) {
                    setState(() => searchQuery = value);
                  },
                  decoration: InputDecoration(
                    hintText: 'Search for products...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.blueGrey,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFDCE8F5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: primaryColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // CATEGORIES
            SliverToBoxAdapter(
              child: SizedBox(
                height: 126,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
                  children: [
                    _CategoryItem(
                      icon: Icons.grid_view_rounded,
                      title: 'All',
                      onTap: () => setState(() => selectedCategory = 'All'),
                    ),
                    _CategoryItem(
                      icon: Icons.phone_android,
                      title: 'Mobiles',
                      onTap: () => setState(() => selectedCategory = 'Mobiles'),
                    ),
                    _CategoryItem(
                      icon: Icons.checkroom,
                      title: 'Fashion',
                      onTap: () => setState(() => selectedCategory = 'Fashion'),
                    ),
                    _CategoryItem(
                      icon: Icons.sports_basketball,
                      title: 'Shoes',
                      onTap: () => setState(() => selectedCategory = 'Shoes'),
                    ),
                    _CategoryItem(
                      icon: Icons.backpack_outlined,
                      title: 'Bags',
                      onTap: () => setState(() => selectedCategory = 'Bags'),
                    ),
                    _CategoryItem(
                      icon: Icons.laptop_mac,
                      title: 'Electronics',
                      onTap: () =>
                          setState(() => selectedCategory = 'Electronics'),
                    ),
                  ],
                ),
              ),
            ),

            // AUTOMATIC IMAGE SLIDER
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 18),
                child: _BannerCarousel(),
              ),
            ),

            // BEST SELLERS HEADING
            SliverToBoxAdapter(
              child: _SectionHeading(
                title: 'Best Sellers',
                onViewAll: () {
                  context.read<CartProvider>().changeTab(1);
                },
              ),
            ),

            // BEST SELLERS
            SliverToBoxAdapter(
              child: SizedBox(
                height: 238,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];

                    return Container(
                      width: 155,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFDCE8F5)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => openProductDetails(context, product),
                              child: Center(
                                child: Image.network(
                                  product.imageUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.broken_image, size: 40),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          GestureDetector(
                            onTap: () => openProductDetails(context, product),
                            child: Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: darkColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '₹ ${formatPrice(product.price)}',
                            style: const TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          _HomeProductCartControl(product: product),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // TRENDING HEADING
            SliverToBoxAdapter(
              child: _SectionHeading(
                title: '🔥 Trending Now',
                onViewAll: () {
                  context.read<CartProvider>().changeTab(1);
                },
              ),
            ),

            // TRENDING PRODUCTS
            SliverToBoxAdapter(
              child: SizedBox(
                height: 275,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filteredTrendingProducts.length,
                  itemBuilder: (context, index) {
                    final item = filteredTrendingProducts[index];
                    final product = item.product;

                    return Container(
                      width: 170,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFDCE8F5)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.badgeColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      item.badge,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.favorite_border,
                                color: Colors.blueGrey,
                                size: 19,
                              ),
                            ],
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => openProductDetails(context, product),
                              child: Center(
                                child: Image.network(
                                  product.imageUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.broken_image, size: 40),
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => openProductDetails(context, product),
                            child: Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: darkColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 15,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${item.rating} (${item.reviews})',
                                style: const TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '₹ ${formatPrice(product.price)}',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 7),
                          _HomeProductCartControl(product: product),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // SHOPPING SERVICES
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Expanded(
                      child: _ServiceItem(
                        icon: Icons.local_shipping_outlined,
                        title: 'Fast Delivery',
                        subtitle: 'Within 3–5 days',
                      ),
                    ),
                    Expanded(
                      child: _ServiceItem(
                        icon: Icons.verified_user_outlined,
                        title: 'Secure Payment',
                        subtitle: '100% Safe',
                      ),
                    ),
                    Expanded(
                      child: _ServiceItem(
                        icon: Icons.sync,
                        title: 'Easy Returns',
                        subtitle: '7 Days Return',
                      ),
                    ),
                    Expanded(
                      child: _ServiceItem(
                        icon: Icons.headset_mic_outlined,
                        title: '24/7 Support',
                        subtitle: 'Help Anytime',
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
  }
}

// Provider-based cart quantity control used in both Home product sections.
class _HomeProductCartControl extends StatelessWidget {
  final Product product;

  const _HomeProductCartControl({required this.product});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final quantity = cart.quantities[product.id] ?? 0;

    if (quantity == 0) {
      return SizedBox(
        width: double.infinity,
        height: 32,
        child: ElevatedButton(
          onPressed: () {
            context.read<CartProvider>().addToCart(product);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${product.name} added to cart'),
                duration: const Duration(seconds: 1),
              ),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Add to Cart', style: TextStyle(fontSize: 11)),
        ),
      );
    }

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: primaryColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _HomeQuantityButton(
            icon: Icons.remove,
            onPressed: () =>
                context.read<CartProvider>().decreaseQuantity(product),
          ),
          Text(
            '$quantity',
            style: const TextStyle(
              color: darkColor,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          _HomeQuantityButton(
            icon: Icons.add,
            onPressed: () =>
                context.read<CartProvider>().increaseQuantity(product),
          ),
        ],
      ),
    );
  }
}

class _HomeQuantityButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _HomeQuantityButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: 30,
        height: 30,
        child: Icon(icon, size: 16, color: primaryColor),
      ),
    );
  }
}

// BANNER CAROUSEL
class _BannerCarousel extends StatefulWidget {
  const _BannerCarousel();

  @override
  State<_BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<_BannerCarousel> {
  final PageController _pageController = PageController();
  final ValueNotifier<int> _currentPage = ValueNotifier<int>(0);

  final List<String> _banners = const [
    'assets/images/banner1.png',
    'assets/images/banner2.png',
    'assets/images/banner3.png',
  ];

  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!_pageController.hasClients) return;

      final nextPage = (_currentPage.value + 1) % _banners.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _currentPage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 165,
            width: double.infinity,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _banners.length,
              onPageChanged: (index) {
                _currentPage.value = index;
              },
              itemBuilder: (context, index) {
                return Image.asset(
                  _banners[index],
                  fit: BoxFit.cover,
                  width: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: const Color(0xFFD9F0FF),
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.image_not_supported_outlined,
                            size: 40,
                            color: primaryColor,
                          ),
                          SizedBox(height: 8),
                          Text('Banner image not found'),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<int>(
          valueListenable: _currentPage,
          builder: (context, currentPage, child) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _banners.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: currentPage == index ? 12 : 9,
                  height: currentPage == index ? 12 : 9,
                  decoration: BoxDecoration(
                    color: currentPage == index
                        ? primaryColor
                        : const Color(0xFFD4DFEB),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TrendingProduct {
  final Product product;
  final num oldPrice;
  final String rating;
  final String reviews;
  final String badge;
  final Color badgeColor;

  const _TrendingProduct({
    required this.product,
    required this.oldPrice,
    required this.rating,
    required this.reviews,
    required this.badge,
    required this.badgeColor,
  });
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final VoidCallback onViewAll;

  const _SectionHeading({required this.title, required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkColor,
              ),
            ),
          ),
          TextButton(
            onPressed: onViewAll,
            child: const Text(
              'View All →',
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 75,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F3FF),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Icon(icon, color: primaryColor, size: 31),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: darkColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ServiceItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF075BB5), size: 24),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: darkColor,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.blueGrey, fontSize: 8),
        ),
      ],
    );
  }
}
