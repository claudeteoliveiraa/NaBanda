import 'morada.dart';

class AddressStore {
  AddressStore._();

  static final AddressStore instance = AddressStore._();

  final List<Address> _items = [];

  List<Address> get items => List.unmodifiable(_items);

  void seed(Iterable<Address> addresses) {
    if (_items.isEmpty) {
      _items.addAll(addresses);
    }
  }

  void replaceAll(List<Address> addresses) {
    _items
      ..clear()
      ..addAll(addresses);
  }

  Address? findById(String id) {
    try {
      return _items.firstWhere((item) => item.id == id || item.code == id);
    } catch (_) {
      return null;
    }
  }

  Address add({
    required String name,
    required String references,
    required double latitude,
    required double longitude,
    String? photoPath,
  }) {
    final address = Address(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      latitude: latitude,
      longitude: longitude,
      references: references,
      photoPath: photoPath,
    );

    _items.insert(0, address);
    return address;
  }

  void delete(Address address) {
    _items.removeWhere((item) => item.id == address.id);
  }
}
