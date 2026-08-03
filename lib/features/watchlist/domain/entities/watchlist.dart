import 'package:equatable/equatable.dart';

class Watchlist extends Equatable {
  const Watchlist({
    required this.id,
    required this.name,
    required this.orderedSymbols,
  });

  final String id;
  final String name;
  final List<String> orderedSymbols;

  Watchlist copyWith({String? name, List<String>? orderedSymbols}) {
    return Watchlist(
      id: id,
      name: name ?? this.name,
      orderedSymbols: orderedSymbols ?? this.orderedSymbols,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'orderedSymbols': orderedSymbols,
      };

  factory Watchlist.fromJson(Map<String, dynamic> json) {
    return Watchlist(
      id: json['id'] as String,
      name: json['name'] as String,
      orderedSymbols: List<String>.from(json['orderedSymbols'] as List),
    );
  }

  @override
  List<Object?> get props => [id, name, orderedSymbols];
}
