import 'package:equatable/equatable.dart';

class UkAirport {
  const UkAirport(this.code, this.name, this.city);
  final String code;
  final String name;
  final String city;

  /// Website label: "London Heathrow Airport - LHR".
  String get label => '$name - $code';
}

/// Same list and order as the website (data/uk_airports.json sorted by name); the backend rejects other codes.
const List<UkAirport> kUkAirports = [
  UkAirport('ABZ', 'Aberdeen International Airport', 'Aberdeen'),
  UkAirport('BFS', 'Belfast International Airport', 'Belfast'),
  UkAirport('BHX', 'Birmingham Airport', 'Birmingham'),
  UkAirport('BOH', 'Bournemouth Airport', 'Bournemouth'),
  UkAirport('BRS', 'Bristol Airport', 'Bristol'),
  UkAirport('CWL', 'Cardiff Airport', 'Cardiff'),
  UkAirport('EMA', 'East Midlands Airport', 'East Midlands'),
  UkAirport('EDI', 'Edinburgh Airport', 'Edinburgh'),
  UkAirport('EXT', 'Exeter Airport', 'Exeter'),
  UkAirport('BHD', 'George Best Belfast City Airport', 'Belfast'),
  UkAirport('GLA', 'Glasgow Airport', 'Glasgow'),
  UkAirport('PIK', 'Glasgow Prestwick Airport', 'Glasgow'),
  UkAirport('INV', 'Inverness Airport', 'Inverness'),
  UkAirport('LBA', 'Leeds Bradford Airport', 'Leeds'),
  UkAirport('LPL', 'Liverpool John Lennon Airport', 'Liverpool'),
  UkAirport('LCY', 'London City Airport', 'London'),
  UkAirport('LGW', 'London Gatwick Airport', 'London'),
  UkAirport('LHR', 'London Heathrow Airport', 'London'),
  UkAirport('LTN', 'London Luton Airport', 'London'),
  UkAirport('SEN', 'London Southend Airport', 'London'),
  UkAirport('STN', 'London Stansted Airport', 'London'),
  UkAirport('MAN', 'Manchester Airport', 'Manchester'),
  UkAirport('NCL', 'Newcastle International Airport', 'Newcastle'),
  UkAirport('NWI', 'Norwich Airport', 'Norwich'),
  UkAirport('SOU', 'Southampton Airport', 'Southampton'),
  UkAirport('MME', 'Teesside International Airport', 'Teesside'),
];

/// Website VEHICLE_TYPES; "Any" is sent as no preference.
const List<String> kVehicleTypes = ['Any', 'Saloon', 'MPV', 'Minibus', 'Executive'];

const int kSpecialRequirementsMax = 300;

/// Validation rules copied from the website's request form (airport-pickup/request/page.tsx).
class PickupRules {
  PickupRules._();

  static final RegExp _postcode = RegExp(r'^[A-Z]{1,2}[0-9][0-9A-Z]?\s*[0-9][A-Z]{2}$', caseSensitive: false);
  static final RegExp _flight = RegExp(r'^[A-Za-z]{2}[0-9]{1,4}$');

  static bool isValidUkPostcode(String v) => _postcode.hasMatch(v.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' '));

  static bool isValidFlightNumber(String v) => _flight.hasMatch(v.trim());

  /// "sw1a   1aa" -> "SW1A 1AA" (what the website sends).
  static String normalisePostcode(String v) => v.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
}

/// The airport pickup request form (POST /v1/airport-pickup/requests).
class PickupRequest extends Equatable {
  const PickupRequest({
    this.airport,
    this.arrivalDate,
    this.arrivalTime,
    this.passengers = 1,
    this.largeBags = 0,
    this.vehicleType = 'Any',
    this.maxBudget = '',
    this.passengerName = '',
    this.passengerPhone = '',
    this.passengerWhatsapp = '',
    this.airlineName = '',
    this.flightNumber = '',
    this.dropOffAddress = '',
    this.dropoffCity = '',
    this.dropoffPostcode = '',
    this.specialRequirements = '',
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
  });

  final String? airport;
  final DateTime? arrivalDate;

  /// "HH:mm", as the website's time picker produces.
  final String? arrivalTime;
  final int passengers;
  final int largeBags;
  final String vehicleType;
  final String maxBudget;
  final String passengerName;
  final String passengerPhone;
  final String passengerWhatsapp;
  final String airlineName;
  final String flightNumber;
  final String dropOffAddress;
  final String dropoffCity;
  final String dropoffPostcode;
  final String specialRequirements;
  final String emergencyContactName;
  final String emergencyContactPhone;

  /// Field -> message, with the website's wording. Empty when the form can be sent.
  Map<String, String> validate({DateTime? now}) {
    final err = <String, String>{};
    if (passengerName.trim().isEmpty) err['passengerName'] = 'Full name is required';
    if (passengerPhone.trim().isEmpty) err['passengerPhone'] = 'Contact number is required';
    if (airlineName.trim().isEmpty) err['airlineName'] = 'Airline name is required';
    if (flightNumber.trim().isEmpty) {
      err['flightNumber'] = 'Flight number is required';
    } else if (!PickupRules.isValidFlightNumber(flightNumber)) {
      err['flightNumber'] = 'Use 2 letters + 1–4 digits (e.g. BA123)';
    }
    if (airport == null || airport!.isEmpty) err['airport'] = 'Arrival airport is required';
    if (arrivalDate == null) {
      err['arrivalDate'] = 'Arrival date is required';
    } else {
      final n = now ?? DateTime.now();
      final today = DateTime(n.year, n.month, n.day);
      final day = DateTime(arrivalDate!.year, arrivalDate!.month, arrivalDate!.day);
      if (day.isBefore(today)) err['arrivalDate'] = 'Arrival date must be today or in the future';
    }
    if (arrivalTime == null || arrivalTime!.isEmpty) err['arrivalTime'] = 'Arrival time is required';
    if (dropOffAddress.trim().isEmpty) err['dropOffAddress'] = 'Full address is required';
    if (dropoffCity.trim().isEmpty) err['dropoffCity'] = 'City is required';
    if (dropoffPostcode.trim().isEmpty) {
      err['dropoffPostcode'] = 'Postcode is required';
    } else if (!PickupRules.isValidUkPostcode(dropoffPostcode)) {
      err['dropoffPostcode'] = 'Enter a valid UK postcode';
    }
    if (passengers < 1 || passengers > 8) err['passengers'] = 'Passengers must be 1–8';
    if (largeBags < 0 || largeBags > 10) err['largeBags'] = 'Enter 0–10';
    return err;
  }

  static String? _opt(String v) => v.trim().isEmpty ? null : v.trim();

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Request body, field for field what the website posts. maxBudget is pounds (the backend stores pence).
  Map<String, dynamic> toJson() => {
    'passengerName': passengerName.trim(),
    'passengerPhone': passengerPhone.trim(),
    'passengerWhatsapp': ?_opt(passengerWhatsapp),
    'airlineName': airlineName.trim(),
    'flightNumber': flightNumber.trim().toUpperCase(),
    'airport': airport,
    'arrivalDate': arrivalDate == null ? null : _day(arrivalDate!),
    'arrivalTime': arrivalTime,
    'dropOffAddress': dropOffAddress.trim(),
    'dropoffCity': dropoffCity.trim(),
    'dropoffPostcode': PickupRules.normalisePostcode(dropoffPostcode),
    'passengers': passengers,
    'largeBags': largeBags,
    'vehicleTypePreference': vehicleType == 'Any' ? null : vehicleType,
    'maxBudget': ?_opt(maxBudget),
    'specialRequirements': ?_opt(
      specialRequirements.trim().length > kSpecialRequirementsMax
          ? specialRequirements.trim().substring(0, kSpecialRequirementsMax)
          : specialRequirements,
    ),
    'emergencyContactName': ?_opt(emergencyContactName),
    'emergencyContactPhone': ?_opt(emergencyContactPhone),
  }..removeWhere((_, v) => v == null);

  PickupRequest copyWith({
    String? airport,
    DateTime? arrivalDate,
    String? arrivalTime,
    int? passengers,
    int? largeBags,
    String? vehicleType,
    String? maxBudget,
    String? passengerName,
    String? passengerPhone,
    String? passengerWhatsapp,
    String? airlineName,
    String? flightNumber,
    String? dropOffAddress,
    String? dropoffCity,
    String? dropoffPostcode,
    String? specialRequirements,
    String? emergencyContactName,
    String? emergencyContactPhone,
  }) => PickupRequest(
    airport: airport ?? this.airport,
    arrivalDate: arrivalDate ?? this.arrivalDate,
    arrivalTime: arrivalTime ?? this.arrivalTime,
    passengers: passengers ?? this.passengers,
    largeBags: largeBags ?? this.largeBags,
    vehicleType: vehicleType ?? this.vehicleType,
    maxBudget: maxBudget ?? this.maxBudget,
    passengerName: passengerName ?? this.passengerName,
    passengerPhone: passengerPhone ?? this.passengerPhone,
    passengerWhatsapp: passengerWhatsapp ?? this.passengerWhatsapp,
    airlineName: airlineName ?? this.airlineName,
    flightNumber: flightNumber ?? this.flightNumber,
    dropOffAddress: dropOffAddress ?? this.dropOffAddress,
    dropoffCity: dropoffCity ?? this.dropoffCity,
    dropoffPostcode: dropoffPostcode ?? this.dropoffPostcode,
    specialRequirements: specialRequirements ?? this.specialRequirements,
    emergencyContactName: emergencyContactName ?? this.emergencyContactName,
    emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
  );

  @override
  List<Object?> get props => [toJson(), arrivalDate];
}
