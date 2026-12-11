import '../../../../core/network/json.dart';
import '../../../../shared/cubit/paged_list_cubit.dart';
import '../../data/models/car_listing.dart';
import '../../data/repositories/car_rentals_repository.dart';

typedef CarRentalsState = PagedListState<CarListing, CarFilters>;

class CarRentalsCubit extends PagedListCubit<CarListing, CarFilters> {
  CarRentalsCubit([CarRentalsRepository? repository])
    : _repository = repository ?? CarRentalsRepository(),
      super(const CarFilters());

  final CarRentalsRepository _repository;

  @override
  Future<Paged<CarListing>> fetch(CarFilters filters, int page) => _repository.list(filters: filters, page: page);

  @override
  String idOf(CarListing item) => item.id;

  void search(String text) => load(filters: state.filters.copyWith(search: text.trim()));

  void setMode(CarMode mode) => load(filters: state.filters.copyWith(mode: mode));
}
