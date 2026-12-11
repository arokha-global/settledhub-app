import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/models/financial_guide.dart';
import '../../data/repositories/financial_resources_repository.dart';

class FinancialHubState extends Equatable {
  const FinancialHubState({this.categories = const [], this.loading = true, this.error});
  final List<FinancialCategory> categories;
  final bool loading;
  final String? error;

  @override
  List<Object?> get props => [categories, loading, error];
}

class FinancialHubCubit extends Cubit<FinancialHubState> {
  FinancialHubCubit({FinancialResourcesRepository? repository})
    : _repo = repository ?? FinancialResourcesRepository(),
      super(const FinancialHubState());

  final FinancialResourcesRepository _repo;
  int _generation = 0;

  Future<void> load() async {
    final gen = ++_generation;
    emit(FinancialHubState(categories: state.categories));
    try {
      final rows = await _repo.categories();
      if (!isClosed && gen == _generation) emit(FinancialHubState(categories: rows, loading: false));
    } catch (e) {
      if (isClosed || gen != _generation) return;
      emit(
        FinancialHubState(
          categories: state.categories,
          loading: false,
          error: e is ApiException ? e.message : 'Could not load financial resources.',
        ),
      );
    }
  }
}

enum GuidanceStatus { editing, sending, sent }

class GuidanceRequestState extends Equatable {
  const GuidanceRequestState({
    this.topic = 'Budgeting',
    this.message = '',
    this.contact = 'email',
    this.status = GuidanceStatus.editing,
    this.error,
  });

  final String topic;
  final String message;
  final String contact;
  final GuidanceStatus status;
  final String? error;

  GuidanceRequestState copyWith({
    String? topic,
    String? message,
    String? contact,
    GuidanceStatus? status,
    String? error,
  }) => GuidanceRequestState(
    topic: topic ?? this.topic,
    message: message ?? this.message,
    contact: contact ?? this.contact,
    status: status ?? this.status,
    error: error,
  );

  @override
  List<Object?> get props => [topic, message, contact, status, error];
}

/// Website AdvisorRequestDialog: POST /v1/financial-resources/advisor-requests.
class GuidanceRequestCubit extends Cubit<GuidanceRequestState> {
  GuidanceRequestCubit({FinancialResourcesRepository? repository, String? topic})
    : _repo = repository ?? FinancialResourcesRepository(),
      super(GuidanceRequestState(topic: kGuidanceTopics.contains(topic) ? topic! : kGuidanceTopics.first));

  final FinancialResourcesRepository _repo;

  void setTopic(String v) => emit(state.copyWith(topic: v));
  void setMessage(String v) => emit(state.copyWith(message: v));
  void setContact(String v) => emit(state.copyWith(contact: v));

  Future<void> submit() async {
    if (state.status == GuidanceStatus.sending) return;
    if (state.message.trim().length < 10) {
      emit(state.copyWith(error: 'Please add a bit more detail (at least 10 characters).'));
      return;
    }
    emit(state.copyWith(status: GuidanceStatus.sending));
    try {
      await _repo.requestGuidance(topic: state.topic, message: state.message, contact: state.contact);
      if (!isClosed) emit(state.copyWith(status: GuidanceStatus.sent));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(status: GuidanceStatus.editing, error: e is ApiException ? e.message : 'Could not send request'),
      );
    }
  }
}
