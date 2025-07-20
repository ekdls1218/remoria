// 간단한 지역 선택을 위한 모델
class SimpleRegion {
  final String id;
  final String name;
  final String? parentName; // 상위 지역명 (수도권, 강원 등)
  final String? regionId; // 실제 지역 ID (API 조회용)

  SimpleRegion({
    required this.id,
    required this.name,
    this.parentName,
    this.regionId,
  });

  factory SimpleRegion.fromJson(Map<String, dynamic> json) {
    return SimpleRegion(
      id: json['id'],
      name: json['name'],
      parentName: json['parent_name'],
      regionId: json['region_id'] ?? json['id'], // region_id가 없으면 id 사용
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parent_name': parentName,
      'region_id': regionId,
    };
  }
  
  String get displayName => parentName != null ? '$parentName - $name' : name;
}
