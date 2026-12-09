import 'package:equatable/equatable.dart';
import 'package:trading_app/feed/stock_catalog.dart';

/// Immutable named list of unique NSE stock symbols in user-defined order.
class Watchlist extends Equatable {
  /// Creates a [Watchlist] with an unmodifiable, deduplicated [symbols] list.
  Watchlist({
    required this.id,
    required this.name,
    List<String> symbols = const [],
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  bool contains(String symbol) => symbols.contains(symbol);

  Watchlist copyWith({
    String? name,
    List<String>? symbols,
  }) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'symbols': symbols,
      };

  /// Deserializes a [Watchlist], filtering unknown or duplicate symbols cleanly.
  factory Watchlist.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final rawSymbols = json['symbols'];

    if (id is! String || id.isEmpty) {
      throw const FormatException('Invalid watchlist id');
    }
    if (name is! String || name.trim().isEmpty || name.trim().length > 24) {
      throw const FormatException('Invalid watchlist name');
    }
    if (rawSymbols is! List) {
      throw const FormatException('Invalid watchlist symbols');
    }

    final seen = <String>{};
    final validSymbols = <String>[];
    for (final entry in rawSymbols) {
      if (entry is! String) {
        throw const FormatException('Invalid watchlist symbol entry');
      }
      if (StockCatalog.bySymbol(entry) != null && seen.add(entry)) {
        validSymbols.add(entry);
      }
    }

    return Watchlist(
      id: id,
      name: name.trim(),
      symbols: validSymbols,
    );
  }

  @override
  List<Object?> get props => [id, name, symbols];
}
