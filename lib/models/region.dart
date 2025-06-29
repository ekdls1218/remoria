class Region {
  final String id;
  final String regionName;
  final String city;
  final String? district;
  final double? latitude;
  final double? longitude;
  final int storyCount;
  final DateTime createdAt;

  Region({
    required this.id,
    required this.regionName,
    required this.city,
    this.district,
    this.latitude,
    this.longitude,
    required this.storyCount,
    required this.createdAt,
  });

  factory Region.fromJson(Map<String, dynamic> json) {
    return Region(
      id: json['id'],
      regionName: json['region_name'],
      city: json['city'],
      district: json['district'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      storyCount: json['story_count'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class RegionMapData {
  final String id;
  final String city;
  final String? district;
  final double latitude;
  final double longitude;
  final int storyCount;
  final List<String> popularCategories;

  RegionMapData({
    required this.id,
    required this.city,
    this.district,
    required this.latitude,
    required this.longitude,
    required this.storyCount,
    required this.popularCategories,
  });

  factory RegionMapData.fromJson(Map<String, dynamic> json) {
    return RegionMapData(
      id: json['id'],
      city: json['city'],
      district: json['district'],
      latitude: json['latitude'].toDouble(),
      longitude: json['longitude'].toDouble(),
      storyCount: json['story_count'],
      popularCategories: List<String>.from(json['popular_categories']),
    );
  }
}
