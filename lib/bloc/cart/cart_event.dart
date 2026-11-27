part of 'cart_bloc.dart';

/// Everything the UI can ask the cart to do. Widgets only `add` events;
/// they never change the cart directly.
sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

/// Adds [product], or one more piece of it if it is already in the cart.
final class AddProductEvent extends CartEvent {
  const AddProductEvent(this.product);

  final Product product;

  @override
  List<Object?> get props => [product];
}

/// Removes the product with [productId] from the cart completely.
final class RemoveProductEvent extends CartEvent {
  const RemoveProductEvent(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

/// Takes away one piece; never goes below one (use [RemoveProductEvent]).
final class DecreaseQuantityEvent extends CartEvent {
  const DecreaseQuantityEvent(this.productId);

  final int productId;

  @override
  List<Object?> get props => [productId];
}

/// Empties the cart.
final class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}
