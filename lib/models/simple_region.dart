// 간단한 지역 선택을 위한 모델
class SimpleRegion {
  final String id;
  final String name;
  final String? parentName; // 상위 지역명 (수도권, 강원 등)

  SimpleRegion({
    required this.id,
    required this.name,
    this.parentName,
  });

  factory SimpleRegion.fromJson(Map<String, dynamic> json) {
    return SimpleRegion(
      id: json['id'],
      name: json['name'],
      parentName: json['parent_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'parent_name': parentName,
    };
  }
  
  String get displayName => parentName != null ? '$parentName - $name' : name;
}
