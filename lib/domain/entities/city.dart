/// A city that can be chosen as departure or destination.
class City {
  const City({required this.name, this.imageUrl});

  final String name;

  /// Absolute URL of the carousel illustration, if one is available.
  final Uri? imageUrl;

  @override
  bool operator ==(Object other) =>
      other is City && other.name == name && other.imageUrl == imageUrl;

  @override
  int get hashCode => Object.hash(name, imageUrl);

  @override
  String toString() => 'City($name)';
}
