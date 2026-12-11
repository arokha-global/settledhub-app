import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/listing_drafts.dart';
import '../../data/repositories/post_listing_repository.dart';

class FormStatus extends Equatable {
  const FormStatus({
    this.loading = false,
    this.loadError,
    this.submitting = false,
    this.uploaded = 0,
    this.uploadTotal = 0,
    this.submitError,
    this.done = false,
  });

  /// Loading the listing being edited.
  final bool loading;
  final String? loadError;
  final bool submitting;
  final int uploaded;
  final int uploadTotal;
  final String? submitError;
  final bool done;

  String get submitLabel => !submitting
      ? ''
      : uploadTotal > 0 && uploaded < uploadTotal
      ? 'Uploading photos ($uploaded/$uploadTotal)…'
      : 'Submitting...';

  @override
  List<Object?> get props => [loading, loadError, submitting, uploaded, uploadTotal, submitError, done];
}

String _message(Object e, String fallback) => e is ApiException ? e.message : fallback;

// ----- Accommodation

class AccommodationFormState extends Equatable {
  const AccommodationFormState({
    this.draft = const AccommodationDraft(),
    this.step = 0,
    this.errors = const {},
    this.lookingUpPostcode = false,
    this.postcodeError,
    this.status = const FormStatus(),
  });

  final AccommodationDraft draft;
  final int step;
  final Map<String, String> errors;
  final bool lookingUpPostcode;

  /// Website messages: "Invalid Pin" or "Error looking up postcode".
  final String? postcodeError;
  final FormStatus status;

  bool get isLastStep => step == kAccommodationSteps.length - 1;

  AccommodationFormState copyWith({
    AccommodationDraft? draft,
    int? step,
    Map<String, String>? errors,
    bool? lookingUpPostcode,
    String? postcodeError,
    bool clearPostcodeError = false,
    FormStatus? status,
  }) => AccommodationFormState(
    draft: draft ?? this.draft,
    step: step ?? this.step,
    errors: errors ?? this.errors,
    lookingUpPostcode: lookingUpPostcode ?? this.lookingUpPostcode,
    postcodeError: clearPostcodeError ? null : (postcodeError ?? this.postcodeError),
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [draft, step, errors, lookingUpPostcode, postcodeError, status];
}

class AccommodationFormCubit extends Cubit<AccommodationFormState> {
  AccommodationFormCubit({PostListingRepository? repository, this.editId, String? email})
    : _repo = repository ?? PostListingRepository(),
      super(
        AccommodationFormState(
          draft: AccommodationDraft(contactEmail: email ?? ''),
          status: FormStatus(loading: editId != null),
        ),
      );

  final PostListingRepository _repo;

  /// Set when editing an existing listing.
  final String? editId;
  int _lookup = 0;

  Future<void> loadForEdit() async {
    if (editId == null) return;
    emit(state.copyWith(status: const FormStatus(loading: true)));
    try {
      final d = await _repo.loadAccommodation(editId!);
      if (!isClosed) emit(state.copyWith(draft: d, status: const FormStatus()));
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(status: FormStatus(loadError: _message(e, 'Could not load the listing.'))));
      }
    }
  }

  void update(AccommodationDraft Function(AccommodationDraft d) change, [String? field]) {
    final errors = field == null ? state.errors : (Map.of(state.errors)..remove(field));
    emit(state.copyWith(draft: change(state.draft), errors: errors));
  }

  /// Website handlePostcodeChange: upper-case, validate, then fill city, district and region.
  Future<void> setPostcode(String raw) async {
    final upper = raw.toUpperCase();
    update((d) => d.copyWith(postcode: upper), 'postcode');
    final id = ++_lookup;
    if (upper.isEmpty) {
      emit(state.copyWith(clearPostcodeError: true, lookingUpPostcode: false));
      return;
    }
    if (!kUkPostcode.hasMatch(upper)) {
      emit(state.copyWith(postcodeError: 'Invalid Pin', lookingUpPostcode: false));
      return;
    }
    emit(state.copyWith(clearPostcodeError: true, lookingUpPostcode: true));
    try {
      final place = await _repo.lookupPostcode(upper);
      if (isClosed || id != _lookup) return;
      if (place == null) {
        emit(state.copyWith(lookingUpPostcode: false, postcodeError: 'Invalid Pin'));
        return;
      }
      final d = state.draft.copyWith(region: place.region ?? '', city: place.city, district: place.district);
      final errors = Map.of(state.errors)..remove('city');
      emit(state.copyWith(lookingUpPostcode: false, draft: d, errors: errors));
    } catch (_) {
      if (!isClosed && id == _lookup) {
        emit(state.copyWith(lookingUpPostcode: false, postcodeError: 'Error looking up postcode'));
      }
    }
  }

  void addPhotos(List<DraftPhoto> photos) {
    final all = [...state.draft.photos, ...photos].take(kMaxAccommodationPhotos).toList();
    update((d) => d.copyWith(photos: all), 'photos');
  }

  void removePhoto(int i) => update((d) => d.copyWith(photos: [...d.photos]..removeAt(i)));

  /// Website "Next": only when the step is valid.
  bool next() {
    final errors = state.draft.stepErrors(state.step);
    if (state.step == 2 && state.postcodeError == 'Invalid Pin') errors['postcode'] = 'Invalid Pin';
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      return false;
    }
    if (!state.isLastStep) emit(state.copyWith(step: state.step + 1, errors: const {}));
    return true;
  }

  void back() {
    if (state.step > 0) emit(state.copyWith(step: state.step - 1, errors: const {}));
  }

  void goTo(int step) {
    if (step < state.step) emit(state.copyWith(step: step, errors: const {}));
  }

  Future<void> submit() async {
    if (state.status.submitting) return;
    for (var s = 0; s < kAccommodationSteps.length; s++) {
      final errors = state.draft.stepErrors(s);
      if (errors.isNotEmpty) {
        emit(state.copyWith(step: s, errors: errors));
        return;
      }
    }
    final photos = state.draft.photos;
    final toUpload = photos.where((p) => !p.isUploaded).length;
    emit(state.copyWith(status: FormStatus(submitting: true, uploadTotal: toUpload)));
    try {
      var done = 0;
      final urls = <String>[];
      for (final p in photos) {
        urls.add(await _repo.upload(p));
        if (!p.isUploaded && !isClosed) {
          emit(
            state.copyWith(
              status: FormStatus(submitting: true, uploaded: ++done, uploadTotal: toUpload),
            ),
          );
        }
      }
      await _repo.saveAccommodation(
        state.draft.toJson(imageUrls: urls, forCreate: editId == null),
        id: editId,
      );
      if (!isClosed) emit(state.copyWith(status: const FormStatus(done: true)));
    } catch (e) {
      if (!isClosed) {
        final fallback = editId == null ? 'Failed to create listing.' : 'Failed to update listing.';
        emit(state.copyWith(status: FormStatus(submitError: _message(e, fallback))));
      }
    }
  }
}

// ----- Marketplace

class MarketplaceFormState extends Equatable {
  const MarketplaceFormState({
    this.draft = const MarketplaceDraft(),
    this.errors = const {},
    this.status = const FormStatus(),
  });

  final MarketplaceDraft draft;
  final Map<String, String> errors;
  final FormStatus status;

  MarketplaceFormState copyWith({MarketplaceDraft? draft, Map<String, String>? errors, FormStatus? status}) =>
      MarketplaceFormState(draft: draft ?? this.draft, errors: errors ?? this.errors, status: status ?? this.status);

  @override
  List<Object?> get props => [draft, errors, status];
}

class MarketplaceFormCubit extends Cubit<MarketplaceFormState> {
  MarketplaceFormCubit({PostListingRepository? repository, this.editId, String? name})
    : _repo = repository ?? PostListingRepository(),
      super(
        MarketplaceFormState(
          draft: MarketplaceDraft(posterName: name ?? ''),
          status: FormStatus(loading: editId != null),
        ),
      );

  final PostListingRepository _repo;
  final String? editId;

  Future<void> loadForEdit() async {
    if (editId == null) return;
    emit(state.copyWith(status: const FormStatus(loading: true)));
    try {
      final d = await _repo.loadMarketplace(editId!);
      if (!isClosed) emit(state.copyWith(draft: d, status: const FormStatus()));
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(status: FormStatus(loadError: _message(e, 'Could not load the listing.'))));
      }
    }
  }

  void update(MarketplaceDraft Function(MarketplaceDraft d) change, [String? field]) {
    final errors = field == null ? state.errors : (Map.of(state.errors)..remove(field));
    emit(state.copyWith(draft: change(state.draft), errors: errors));
  }

  /// Changing category clears a subcategory that no longer belongs to it.
  void setCategory(String c) => update((d) => d.copyWith(category: c, subcategory: ''), 'category');

  void addPhotos(List<DraftPhoto> photos) {
    final all = [...state.draft.photos, ...photos].take(kMaxMarketplacePhotos).toList();
    update((d) => d.copyWith(photos: all));
  }

  void removePhoto(int i) => update((d) => d.copyWith(photos: [...d.photos]..removeAt(i)));

  Future<void> submit() async {
    if (state.status.submitting) return;
    final errors = state.draft.errors();
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      return;
    }
    final photos = state.draft.photos;
    final toUpload = photos.where((p) => !p.isUploaded).length;
    emit(
      state.copyWith(
        errors: const {},
        status: FormStatus(submitting: true, uploadTotal: toUpload),
      ),
    );
    try {
      var done = 0;
      final urls = <String>[];
      for (final p in photos) {
        urls.add(await _repo.upload(p));
        if (!p.isUploaded && !isClosed) {
          emit(
            state.copyWith(
              status: FormStatus(submitting: true, uploaded: ++done, uploadTotal: toUpload),
            ),
          );
        }
      }
      await _repo.saveMarketplace(
        state.draft.toJson(photoUrls: urls, forCreate: editId == null),
        id: editId,
      );
      if (!isClosed) emit(state.copyWith(status: const FormStatus(done: true)));
    } catch (e) {
      if (!isClosed) {
        final fallback = editId == null ? 'Failed to create listing.' : 'Failed to update listing.';
        emit(state.copyWith(status: FormStatus(submitError: _message(e, fallback))));
      }
    }
  }
}
