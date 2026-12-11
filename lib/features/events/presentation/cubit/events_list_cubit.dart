import '../../../../core/network/json.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../data/models/event_model.dart';
import '../../data/repositories/events_repository.dart';

typedef EventsListState = PagedListState<EventItem, EventFilters>;

class EventsListCubit extends PagedListCubit<EventItem, EventFilters> {
  EventsListCubit([EventsRepository? repository])
    : _repository = repository ?? EventsRepository(),
      super(const EventFilters());

  final EventsRepository _repository;

  @override
  Future<Paged<EventItem>> fetch(EventFilters filters, int page) => _repository.list(filters: filters, page: page);

  @override
  String idOf(EventItem item) => item.id;

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void setCategory(String? category) => load(
    filters: category == null
        ? state.filters.copyWith(clearCategory: true)
        : state.filters.copyWith(category: category),
  );
}
