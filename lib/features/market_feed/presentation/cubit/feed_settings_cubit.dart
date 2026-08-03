import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stock_trader/core/constants/app_constants.dart';
import 'package:stock_trader/features/market_feed/domain/repositories/market_feed_repository.dart';

class FeedSettingsState extends Equatable {
  const FeedSettingsState({this.stressMode = false});

  final bool stressMode;

  FeedSettingsState copyWith({bool? stressMode}) {
    return FeedSettingsState(stressMode: stressMode ?? this.stressMode);
  }

  @override
  List<Object?> get props => [stressMode];
}

/// Controls mock feed debug settings such as stress tick rate.
///
/// Stress mode increases tick frequency and updates all symbols each tick
/// to verify the live price UI stays responsive under load.
class FeedSettingsCubit extends Cubit<FeedSettingsState> {
  FeedSettingsCubit(this._repository) : super(const FeedSettingsState());

  final MarketFeedRepository _repository;

  static bool get stressModeAvailable => AppConstants.stressModeEnabled;

  void toggleStressMode() {
    if (!AppConstants.stressModeEnabled) return;

    final next = !state.stressMode;
    scheduleMicrotask(() {
      if (isClosed) return;
      _repository.setStressMode(next);
      emit(state.copyWith(stressMode: next));
    });
  }
}
