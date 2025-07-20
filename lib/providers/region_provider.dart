import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/region.dart';
import '../models/simple_region.dart';
import '../constants/api_constants.dart';

class RegionProvider extends ChangeNotifier {
  List<Region> _regions = [];
  List<RegionMapData> _mapData = [];
  Region? _selectedRegion;
  SimpleRegion? _selectedSimpleRegion; // 홈 화면용
  SimpleRegion? _selectedCreateRegion; // 생성 화면용
  bool _isLoading = false;

  List<Region> get regions => _regions;
  List<RegionMapData> get mapData => _mapData;
  Region? get selectedRegion => _selectedRegion;
  SimpleRegion? get selectedSimpleRegion => _selectedSimpleRegion;
  SimpleRegion? get selectedCreateRegion => _selectedCreateRegion;
  bool get isLoading => _isLoading;

  /// 지역 목록 로드
  Future<void> loadRegions() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/regions'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _regions = (data['regions'] as List)
            .map((json) => Region.fromJson(json))
            .toList();
      }
    } catch (error) {
      debugPrint('지역 로드 에러: $error');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 지도 데이터 로드
  Future<void> loadMapData() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConstants.baseUrl}/regions/map'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        _mapData = data.map((json) => RegionMapData.fromJson(json)).toList();
        notifyListeners();
      }
    } catch (error) {
      debugPrint('지도 데이터 로드 에러: $error');
    }
  }

  /// 지역 선택
  void selectRegion(Region? region) {
    _selectedRegion = region;
    notifyListeners();
  }

  /// 지역 검색
  List<Region> searchRegions(String query) {
    if (query.isEmpty) return _regions;
    
    final lowercaseQuery = query.toLowerCase();
    return _regions.where((region) {
      return region.regionName.toLowerCase().contains(lowercaseQuery) ||
             region.city.toLowerCase().contains(lowercaseQuery) ||
             (region.district?.toLowerCase().contains(lowercaseQuery) ?? false);
    }).toList();
  }
  
  /// 간단한 지역 선택 (새로운 UI용)
  Future<void> setSelectedRegion(SimpleRegion? region) async {
    _selectedSimpleRegion = region;
    notifyListeners();
  }
  
  /// 생성 화면용 지역 선택
  Future<void> setSelectedCreateRegion(SimpleRegion? region) async {
    _selectedCreateRegion = region;
    notifyListeners();
  }
}
