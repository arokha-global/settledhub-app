import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/onboarding_models.dart';
import '../../data/onboarding_repository.dart';

enum OnboardingStatus { loading, ready, failed, done }

enum SaveMode { finish, skip }

class OnboardingState extends Equatable {
  const OnboardingState({
    this.status = OnboardingStatus.loading,
    this.step = OnboardingStep.university,
    this.values = const OnboardingValues(),
    this.errors = const {},
    this.fromReview = false,
    this.editing = false,
    this.saving,
    this.message,
  });

  final OnboardingStatus status;
  final OnboardingStep step;
  final OnboardingValues values;
  final Map<OnboardingField, String> errors;
  final bool fromReview;

  /// Onboarding was finished before; the wizard edits the saved answers.
  final bool editing;
  final SaveMode? saving;

  /// Load or save error, or the success note once [status] is done.
  final String? message;

  bool get isReview => step == OnboardingStep.review;

  OnboardingState copyWith({
    OnboardingStatus? status,
    OnboardingStep? step,
    OnboardingValues? values,
    Map<OnboardingField, String>? errors,
    bool? fromReview,
    bool? editing,
    SaveMode? saving,
    bool clearSaving = false,
    String? message,
    bool clearMessage = false,
  }) => OnboardingState(
    status: status ?? this.status,
    step: step ?? this.step,
    values: values ?? this.values,
    errors: errors ?? this.errors,
    fromReview: fromReview ?? this.fromReview,
    editing: editing ?? this.editing,
    saving: clearSaving ? null : (saving ?? this.saving),
    message: clearMessage ? null : (message ?? this.message),
  );

  @override
  List<Object?> get props => [status, step, values, errors, fromReview, editing, saving, message];
}

/// The website's onboarding wizard (lib/dashboard/onboarding.ts).
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({OnboardingRepository? repository, DateTime Function()? clock, this.startAt})
    : _repo = repository ?? OnboardingRepository(),
      _clock = clock ?? DateTime.now,
      super(const OnboardingState());

  final OnboardingRepository _repo;
  final DateTime Function() _clock;

  /// Opens this step straight away, returning to the summary after it.
  final OnboardingStep? startAt;

  DateTime get _today => dayOnly(_clock());

  Future<void> load() async {
    emit(state.copyWith(status: OnboardingStatus.loading, clearMessage: true));
    try {
      final profile = await _repo.fetch();
      if (isClosed) return;
      emit(
        OnboardingState(
          status: OnboardingStatus.ready,
          values: OnboardingValues.fromProfile(profile),
          step: startAt ?? OnboardingStep.university,
          fromReview: startAt != null,
          editing: profile.completed,
        ),
      );
    } catch (e) {
      if (!isClosed) emit(state.copyWith(status: OnboardingStatus.failed, message: e.toString()));
    }
  }

  Map<OnboardingField, String> _without(OnboardingField f) => {...state.errors}..remove(f);

  void setUniversity(String v) => emit(
    state.copyWith(
      values: state.values.copyWith(university: v),
      errors: _without(OnboardingField.university),
    ),
  );

  void setCity(String v) => emit(
    state.copyWith(
      values: state.values.copyWith(city: v),
      errors: _without(OnboardingField.city),
    ),
  );

  void setArrival(DateTime d) => emit(
    state.copyWith(
      values: state.values.copyWith(arrivalDate: dayOnly(d)),
      errors: _without(OnboardingField.arrivalDate),
    ),
  );

  void toggleInterest(UserInterest i) {
    final list = [...state.values.interests];
    list.contains(i) ? list.remove(i) : list.add(i);
    emit(
      state.copyWith(
        values: state.values.copyWith(interests: list),
        errors: _without(OnboardingField.interests),
      ),
    );
  }

  void next() {
    final errors = state.values.errorsFor(state.step, _today);
    if (errors.isNotEmpty) return emit(state.copyWith(errors: errors));
    final target = state.fromReview
        ? OnboardingStep.review
        : OnboardingStep.values[(state.step.index + 1).clamp(0, OnboardingStep.review.index)];
    final city = state.values.city.trim().isEmpty ? cityForUniversity(state.values.university) : null;
    emit(
      state.copyWith(
        step: target,
        errors: const {},
        fromReview: false,
        values: target == OnboardingStep.city && city != null ? state.values.copyWith(city: city) : null,
      ),
    );
  }

  void back() => emit(
    state.copyWith(
      step: OnboardingStep.values[(state.step.index - 1).clamp(0, OnboardingStep.review.index)],
      errors: const {},
      fromReview: false,
    ),
  );

  void edit(OnboardingStep step) => emit(state.copyWith(step: step, errors: const {}, fromReview: true));

  /// Finish from the summary; jumps to the first incomplete step instead when needed.
  Future<void> finish() async {
    final invalid = state.values.firstInvalidStep(_today);
    if (invalid != null) {
      return emit(state.copyWith(step: invalid, errors: state.values.errorsFor(invalid, _today), fromReview: true));
    }
    await _save(SaveMode.finish);
  }

  /// Marks onboarding done and keeps any valid answers (website: Skip for now).
  Future<void> skip() => _save(SaveMode.skip);

  Future<void> _save(SaveMode mode) async {
    if (state.saving != null) return;
    emit(state.copyWith(saving: mode, clearMessage: true));
    try {
      await _repo.save(state.values.toPayload(_today, completed: true));
      if (isClosed) return;
      final note = mode == SaveMode.skip
          ? 'No problem. You can finish your profile any time from your overview.'
          : state.editing
          ? 'Your details are saved.'
          : 'You are all set. Welcome to SettledHub!';
      emit(state.copyWith(status: OnboardingStatus.done, clearSaving: true, message: note));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(clearSaving: true, message: e.toString()));
    }
  }
}
