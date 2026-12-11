import '../../../../core/network/json.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../data/models/local_store.dart';
import '../../data/repositories/local_stores_repository.dart';

typedef LocalStoresState = PagedListState<LocalStore, StoreFilters>;

class LocalStoresCubit extends PagedListCubit<LocalStore, StoreFilters> {
  LocalStoresCubit([LocalStoresRepository? repository])
    : _repository = repository ?? LocalStoresRepository(),
      super(const StoreFilters());

  final LocalStoresRepository _repository;

  @override
  Future<Paged<LocalStore>> fetch(StoreFilters filters, int page) => _repository.list(filters: filters, page: page);

  @override
  String idOf(LocalStore item) => item.id;

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void setCategory(String? category) => load(
    filters: category == null
        ? state.filters.copyWith(clearCategory: true)
        : state.filters.copyWith(category: category),
  );

  void setCity(String? city) => load(filters: state.filters.withCity(city));
}
