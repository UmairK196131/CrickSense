/// Small helpers that make JSON parsing safe and readable.
double? asDouble(dynamic v) => v == null ? null : (v as num).toDouble();
int asInt(dynamic v, [int fallback = 0]) => v == null ? fallback : (v as num).toInt();
DateTime asDate(dynamic v) => DateTime.parse(v as String);
DateTime? asDateOrNull(dynamic v) => v == null ? null : DateTime.parse(v as String);
String? asStringOrNull(dynamic v) => v?.toString();
