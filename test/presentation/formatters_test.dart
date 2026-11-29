import 'package:flutter_test/flutter_test.dart';
import 'package:tui_challenge/presentation/formatters.dart';

void main() {
  test('formats prices in INR with Indian digit grouping', () {
    expect(Formatters.price(0), '₹0');
    expect(Formatters.price(220), '₹220');
    expect(Formatters.price(999), '₹999');
    expect(Formatters.price(19.5), '₹19.50');
    expect(Formatters.price(1250), '₹1,250');
    expect(Formatters.price(125000), '₹1,25,000');
    expect(Formatters.price(1234567.891), '₹12,34,567.89');
    expect(Formatters.price(123456789), '₹12,34,56,789');
  });

  test('formats distances', () {
    expect(Formatters.distance(9560.4), '9,560 km');
    expect(Formatters.distance(42), '42 km');
  });

  test('formats stops', () {
    expect(Formatters.stops(0), 'Direct');
    expect(Formatters.stops(1), '1 stop');
    expect(Formatters.stops(3), '3 stops');
  });
}
