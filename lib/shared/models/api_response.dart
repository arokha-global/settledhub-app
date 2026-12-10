/// Generic API response wrapper (data, message, success).
class ApiResponse<T> {
  const ApiResponse({
    required this.data,
    this.message,
    this.success = true,
  });

  final T? data;
  final String? message;
  final bool success;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic)? fromJsonT,
  ) {
    return ApiResponse<T>(
      data: json['data'] != null && fromJsonT != null
          ? fromJsonT(json['data'])
          : json['data'] as T?,
      message: json['message'] as String?,
      success: json['success'] as bool? ?? true,
    );
  }
}
