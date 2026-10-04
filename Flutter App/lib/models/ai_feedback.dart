class AiFeedback {
  final int deliveryId;
  final String coachingTip;
  final String drillRecommendation;
  final String? flawDetected;
  final List<String> ruleFindings;

  const AiFeedback({
    required this.deliveryId,
    required this.coachingTip,
    required this.drillRecommendation,
    this.flawDetected,
    this.ruleFindings = const [],
  });

  factory AiFeedback.fromJson(Map<String, dynamic> json) {
    return AiFeedback(
      deliveryId: json['delivery_id'] ?? 0,
      coachingTip: json['coaching_tip'] ?? '',
      drillRecommendation: json['drill_recommendation'] ?? '',
      flawDetected: json['flaw_detected'],
      ruleFindings: (json['rule_findings'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'delivery_id': deliveryId,
    'coaching_tip': coachingTip,
    'drill_recommendation': drillRecommendation,
    'flaw_detected': flawDetected,
    'rule_findings': ruleFindings,
  };
}
