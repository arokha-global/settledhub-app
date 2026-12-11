import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/pickup_request.dart';
import '../../data/repositories/airport_pickup_repository.dart';

class PickupRequestState extends Equatable {
  const PickupRequestState({
    this.request = const PickupRequest(),
    this.errors = const {},
    this.submitting = false,
    this.lookingUpPostcode = false,
    this.submitError,
    this.sent = false,
    this.reference,
  });

  final PickupRequest request;
  final Map<String, String> errors;
  final bool submitting;
  final bool lookingUpPostcode;
  final String? submitError;
  final bool sent;
  final String? reference;

  PickupRequestState copyWith({
    PickupRequest? request,
    Map<String, String>? errors,
    bool? submitting,
    bool? lookingUpPostcode,
    String? submitError,
    bool clearSubmitError = false,
    bool? sent,
    String? reference,
  }) => PickupRequestState(
    request: request ?? this.request,
    errors: errors ?? this.errors,
    submitting: submitting ?? this.submitting,
    lookingUpPostcode: lookingUpPostcode ?? this.lookingUpPostcode,
    submitError: clearSubmitError ? null : (submitError ?? this.submitError),
    sent: sent ?? this.sent,
    reference: reference ?? this.reference,
  );

  @override
  List<Object?> get props => [request, errors, submitting, lookingUpPostcode, submitError, sent, reference];
}

class PickupRequestCubit extends Cubit<PickupRequestState> {
  PickupRequestCubit({AirportPickupRepository? repository, String? name})
    : _repo = repository ?? AirportPickupRepository(),
      super(PickupRequestState(request: PickupRequest(passengerName: name ?? '')));

  final AirportPickupRepository _repo;
  int _lookup = 0;

  /// Applies a field change and clears that field's error.
  void update(PickupRequest Function(PickupRequest r) change, [String? field]) {
    final errors = field == null || !state.errors.containsKey(field)
        ? state.errors
        : (Map.of(state.errors)..remove(field));
    emit(state.copyWith(request: change(state.request), errors: errors));
  }

  /// Website: upper-cases the postcode and, once it looks valid, fills the city from postcodes.io.
  Future<void> setPostcode(String raw) async {
    final upper = raw.toUpperCase();
    update((r) => r.copyWith(dropoffPostcode: upper), 'dropoffPostcode');
    if (upper.trim().isEmpty || !PickupRules.isValidUkPostcode(upper)) return;
    final id = ++_lookup;
    emit(state.copyWith(lookingUpPostcode: true));
    final city = await _repo.cityForPostcode(upper);
    if (isClosed || id != _lookup) return;
    emit(
      state.copyWith(
        lookingUpPostcode: false,
        request: city == null ? null : state.request.copyWith(dropoffCity: city),
        errors: city == null ? null : (Map.of(state.errors)..remove('dropoffCity')),
      ),
    );
  }

  Future<void> submit() async {
    if (state.submitting) return;
    final errors = state.request.validate();
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors, clearSubmitError: true));
      return;
    }
    emit(state.copyWith(submitting: true, errors: const {}, clearSubmitError: true));
    try {
      final ref = await _repo.submit(state.request);
      if (!isClosed) emit(state.copyWith(submitting: false, sent: true, reference: ref));
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(submitting: false, submitError: 'Failed to submit your request. Please try again.'));
      }
    }
  }
}
