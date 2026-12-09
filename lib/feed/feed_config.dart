import 'package:equatable/equatable.dart';

/// Immutable configuration controlling mock market feed tick rate and pause state.
class FeedConfig extends Equatable {
  /// Creates a [FeedConfig] with [ticksPerSecondPerStock] and [paused] state.
  const FeedConfig({
    this.ticksPerSecondPerStock = defaultTicksPerSecondPerStock,
    this.paused = false,
  }) : assert(ticksPerSecondPerStock > 0);

  /// Default per-symbol tick frequency.
  static const int defaultTicksPerSecondPerStock = 2;

  /// Supported debug sheet tick-rate presets per stock.
  static const List<int> presets = [1, 2, 5, 10, 50];

  final int ticksPerSecondPerStock;
  final bool paused;

  /// Returns a copy with updated tick rate or pause state.
  FeedConfig copyWith({
    int? ticksPerSecondPerStock,
    bool? paused,
  }) {
    return FeedConfig(
      ticksPerSecondPerStock:
          ticksPerSecondPerStock ?? this.ticksPerSecondPerStock,
      paused: paused ?? this.paused,
    );
  }

  @override
  List<Object?> get props => [ticksPerSecondPerStock, paused];
}
