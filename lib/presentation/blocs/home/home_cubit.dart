import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../domain/entities/temperature_record_entity.dart';
import '../../../domain/entities/user_entity.dart';
import '../../../domain/repositories/temperature_repository.dart';

// ============================================================
// ThermoWatch - Home Cubit
// ============================================================

abstract class HomeState extends Equatable {
  const HomeState();
  @override
  List<Object?> get props => [];
}

class HomeInitial extends HomeState {}
class HomeLoading extends HomeState {}

class HomeLoaded extends HomeState {
  final UserEntity user;
  final TemperatureRecordEntity? latestRecord;
  const HomeLoaded({required this.user, this.latestRecord});
  @override
  List<Object?> get props => [user, latestRecord];
}

class HomeError extends HomeState {
  final String message;
  const HomeError(this.message);
  @override
  List<Object?> get props => [message];
}

class HomeCubit extends Cubit<HomeState> {
  final TemperatureRepository _tempRepository;
  StreamSubscription<dynamic>? _tempSubscription;

  HomeCubit({required TemperatureRepository temperatureRepository})
      : _tempRepository = temperatureRepository,
        super(HomeInitial());

  void initialize(UserEntity user) {
    emit(HomeLoading());
    _tempSubscription?.cancel();
    _tempSubscription = _tempRepository
        .watchLatestTemperature(user.uid)
        .listen(
      (record) => emit(HomeLoaded(user: user, latestRecord: record)),
      onError: (e) => emit(HomeError(e.toString())),
    );
  }

  @override
  Future<void> close() {
    _tempSubscription?.cancel();
    return super.close();
  }
}
