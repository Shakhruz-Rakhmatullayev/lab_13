import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/cart/cart_bloc.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/glass.dart';
import '../widgets/product_image.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  void _order(BuildContext context, CartState cart) {
    final message =
        'Order placed: ${cart.count} items for ${formatPrice(cart.totalPrice)}';
    context.read<CartBloc>().add(const ClearCartEvent());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: const TextStyle(color: Colors.white)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole cart view on every new CartState.
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, cart) => _build(context, cart),
    );
  }

  Widget _build(BuildContext context, CartState cart) {
    return Scaffold(
      backgroundColor: Palette.of(context).bgBottom,
      body: Stack(
        children: [
          const Positioned.fill(child: AppBackground()),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: ScreenHeader(
                    title: 'Cart',
                    onBack: () => Navigator.of(context).pop(),
                    trailing: const CartBadgeButton(),
                  ),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SectionHeader(
                    title: 'Selected items',
                    action: cart.isEmpty ? null : 'Clear All',
                    onAction: cart.isEmpty
                        ? null
                        : () => context.read<CartBloc>().add(
                            const ClearCartEvent(),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: cart.isEmpty
                      ? const _EmptyCart()
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                          itemCount: cart.items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => _CartRow(item: cart.items[i]),
                        ),
                ),
                if (!cart.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Glass(
                      opacity: 0.55,
                      borderOpacity: 0.6,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Total (${cart.count} items)',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                              ),
                              Text(
                                formatPrice(cart.totalPrice),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: PrimaryButton(
                              label: 'Order',
                              icon: Icons.shopping_bag_rounded,
                              onTap: () => _order(context, cart),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cart icon with a live item-count badge; opens the cart unless already there.
class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Only rebuilds when the number of pieces changes.
    return BlocBuilder<CartBloc, CartState>(
      buildWhen: (prev, next) => prev.count != next.count,
      builder: (context, cart) => Badge.count(
        count: cart.count,
        isLabelVisible: cart.count > 0,
        backgroundColor: AppColors.orange,
        offset: const Offset(-2, 2),
        child: GlassCircleButton(
          icon: Icons.shopping_bag_outlined,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final cart = context.read<CartBloc>();
    final product = item.product;
    return Glass(
      radius: 22,
      opacity: 0.16,
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: ProductImage(url: product.imageUrl, radius: 14, padding: 6),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product.category} · ${formatPrice(product.price)} each',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _StepButton(
                      icon: Icons.remove_rounded,
                      tooltip: 'Decrease ${product.title}',
                      onTap: item.quantity > 1
                          ? () => cart.add(DecreaseQuantityEvent(product.id))
                          : null,
                    ),
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${item.quantity}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StepButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Increase ${product.title}',
                      onTap: () => cart.add(AddProductEvent(product)),
                    ),
                    const Spacer(),
                    Text(
                      formatPrice(item.subtotal),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove ${product.title}',
            onPressed: () => cart.add(RemoveProductEvent(product.id)),
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// Small round − / + button for changing how many pieces are in the cart.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        child: AnimatedOpacity(
          opacity: onTap == null ? 0.4 : 1,
          duration: const Duration(milliseconds: 200),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
            ),
            child: Icon(icon, size: 18, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
      children: [
        Glass(
          opacity: 0.12,
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 48,
                color: Colors.white.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 12),
              const Text('Your cart is empty', style: AppText.section),
              const SizedBox(height: 6),
              Text(
                'Add items from the catalog and they will show up here.',
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(height: 1.35, fontSize: 13),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: PrimaryButton(
                  label: 'Back to catalog',
                  icon: Icons.storefront_rounded,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
