import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/region_provider.dart';
import '../providers/story_provider.dart';
import '../models/region.dart';

class RegionSelectionScreen extends StatefulWidget {
  const RegionSelectionScreen({super.key});

  @override
  State<RegionSelectionScreen> createState() => _RegionSelectionScreenState();
}

class _RegionSelectionScreenState extends State<RegionSelectionScreen> {
  bool _isMapView = true;
  String _searchQuery = '';
  
  @override
  void initState() {
    super.initState();
    // 지도 데이터 로드
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RegionProvider>().loadMapData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('지역 선택'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 토글 버튼
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('지도'),
                      icon: Icon(Icons.map),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('리스트'),
                      icon: Icon(Icons.list),
                    ),
                  ],
                  selected: {_isMapView},
                  onSelectionChanged: (Set<bool> selection) {
                    setState(() {
                      _isMapView = selection.first;
                    });
                  },
                ),
              ],
            ),
          ),
          
          // 검색바 (리스트 모드에서만)
          if (!_isMapView) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: InputDecoration(
                  hintText: '지역 검색',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          // 컨텐츠
          Expanded(
            child: _isMapView ? _buildMapView() : _buildListView(),
          ),
        ],
      ),
    );
  }
  
  Widget _buildMapView() {
    return Consumer<RegionProvider>(
      builder: (context, regionProvider, child) {
        if (regionProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        // TODO: 실제 지도 구현 (카카오맵 API)
        // 임시로 그리드 뷰로 표시
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.5,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: regionProvider.mapData.length,
          itemBuilder: (context, index) {
            final mapData = regionProvider.mapData[index];
            return InkWell(
              onTap: () => _selectRegion(context, mapData.id),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).primaryColor.withOpacity(0.8),
                      Theme.of(context).primaryColor,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${mapData.city} ${mapData.district ?? ''}'.trim(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${mapData.storyCount}개 스토리',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
  
  Widget _buildListView() {
    return Consumer<RegionProvider>(
      builder: (context, regionProvider, child) {
        if (regionProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final regions = regionProvider.searchRegions(_searchQuery);
        
        return ListView.builder(
          itemCount: regions.length,
          itemBuilder: (context, index) {
            final region = regions[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor,
                child: Text(
                  region.storyCount.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(region.regionName),
              subtitle: Text('${region.storyCount}개의 스토리'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => _selectRegion(context, region.id),
            );
          },
        );
      },
    );
  }
  
  void _selectRegion(BuildContext context, String regionId) {
    final regionProvider = context.read<RegionProvider>();
    final region = regionProvider.regions.firstWhere((r) => r.id == regionId);
    
    regionProvider.selectRegion(region);
    context.read<StoryProvider>().setSelectedRegion(regionId);
    
    Navigator.pop(context, region);
  }
}
