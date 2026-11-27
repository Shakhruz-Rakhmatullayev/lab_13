import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/product.dart';

part 'cart_event.dart';
part 'cart_state.dart';

/// Event-driven shopping cart shared by the Catalog, Details and Cart screens.
///
/// Each handler builds a new list and emits a new [CartState]; the old state
/// is never changed in place.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(CartState()) {
    on<AddProductEvent>(_onAdd);
    on<RemoveProductEvent>(_onRemove);
    on<DecreaseQuantityEvent>(_onDecrease);
    on<ClearCartEvent>(_onClear);
  }

  void _onAdd(AddProductEvent event, Emitter<CartState> emit) {
    final items = [...state.items];
    final index = items.indexWhere((i) => i.product.id == event.product.id);
    if (index == -1) {
      items.add(CartItem(product: event.product));
    } else {
      items[index] = items[index].copyWith(quantity: items[index].quantity + 1);
    }
    emit(CartState(items: items));
  }

  void _onRemove(RemoveProductEvent event, Emitter<CartState> emit) {
    emit(
      CartState(
        items: [
          for (final i in state.items)
            if (i.product.id != event.productId) i,
        ],
      ),
    );
  }

  void _onDecrease(DecreaseQuantityEvent event, Emitter<CartState> emit) {
    emit(
      CartState(
        items: [
          for (final i in state.items)
            if (i.product.id == event.productId && i.quantity > 1)
              i.copyWith(quantity: i.quantity - 1)
            else
              i,
        ],
      ),
    );
  }

  void _onClear(ClearCartEvent event, Emitter<CartState> emit) {
    emit(CartState());
  }
}
