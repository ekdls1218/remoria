import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/region_provider.dart';
import '../providers/story_provider.dart';

class KoreaMapWidget extends StatefulWidget {
  const KoreaMapWidget({super.key});

  @override
  State<KoreaMapWidget> createState() => _KoreaMapWidgetState();
}

class _KoreaMapWidgetState extends State<KoreaMapWidget> with SingleTickerProviderStateMixin {
  String? _selectedProvince;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.map_outlined,
                  color: Colors.grey[600],
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  _selectedProvince != null 
                      ? '$_selectedProvince 지역 보기'
                      : '지도에서 지역을 선택하세요',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _selectedProvince != null 
                        ? Theme.of(context).primaryColor
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _scaleAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return CustomPaint(
                        size: Size(constraints.maxWidth, constraints.maxHeight),
                        painter: KoreaMapPainter(
                          selectedProvince: _selectedProvince,
                          primaryColor: Theme.of(context).primaryColor,
                        ),
                        child: _buildInteractiveMap(constraints.maxWidth, constraints.maxHeight),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveMap(double width, double height) {
    final provinces = _getProvinceButtons(width, height);
    
    return Stack(
      children: provinces.map((province) {
        return Positioned(
          left: province.position.dx,
          top: province.position.dy,
          child: GestureDetector(
            onTapDown: (_) {
              _animationController.forward();
            },
            onTapUp: (_) {
              _animationController.reverse();
              _selectProvince(province.name);
            },
            onTapCancel: () {
              _animationController.reverse();
            },
            child: Container(
              width: province.size.width,
              height: province.size.height,
              color: Colors.transparent,
            ),
          ),
        );
      }).toList(),
    );
  }

  List<ProvinceButton> _getProvinceButtons(double width, double height) {
    final scale = width / 300;
    
    return [
      ProvinceButton(
        name: '서울',
        position: Offset(width * 0.4, height * 0.25) - Offset(15 * scale, 15 * scale),
        size: Size(30 * scale, 30 * scale),
      ),
      ProvinceButton(
        name: '경기도',
        position: Offset(width * 0.33, height * 0.2) - Offset(30 * scale, 30 * scale),
        size: Size(60 * scale, 60 * scale),
      ),
      ProvinceButton(
        name: '강원도',
        position: Offset(width * 0.53, height * 0.15) - Offset(30 * scale, 40 * scale),
        size: Size(60 * scale, 80 * scale),
      ),
      ProvinceButton(
        name: '충청북도',
        position: Offset(width * 0.4, height * 0.4) - Offset(30 * scale, 20 * scale),
        size: Size(60 * scale, 40 * scale),
      ),
      ProvinceButton(
        name: '충청남도',
        position: Offset(width * 0.2, height * 0.4) - Offset(30 * scale, 30 * scale),
        size: Size(60 * scale, 60 * scale),
      ),
      ProvinceButton(
        name: '전라북도',
        position: Offset(width * 0.2, height * 0.6) - Offset(30 * scale, 20 * scale),
        size: Size(60 * scale, 40 * scale),
      ),
      ProvinceButton(
        name: '전라남도',
        position: Offset(width * 0.13, height * 0.73) - Offset(30 * scale, 30 * scale),
        size: Size(60 * scale, 60 * scale),
      ),
      ProvinceButton(
        name: '경상북도',
        position: Offset(width * 0.6, height * 0.4) - Offset(30 * scale, 40 * scale),
        size: Size(60 * scale, 80 * scale),
      ),
      ProvinceButton(
        name: '경상남도',
        position: Offset(width * 0.47, height * 0.67) - Offset(30 * scale, 30 * scale),
        size: Size(60 * scale, 60 * scale),
      ),
    ];
  }

  void _selectProvince(String province) {
    setState(() {
      _selectedProvince = province;
    });
    
    _filterStoriesByProvince(province);
  }
  
  void _filterStoriesByProvince(String province) {
    final regionProvider = context.read<RegionProvider>();
    final storyProvider = context.read<StoryProvider>();
    
    // 지역 검색
    final region = regionProvider.regions.firstWhere(
      (r) => r.city.contains(province.replaceAll('도', '')) || 
             r.regionName.contains(province),
      orElse: () => regionProvider.regions.first,
    );
    
    // 지역 선택 및 스토리 필터링
    regionProvider.selectRegion(region);
    storyProvider.setSelectedRegion(region.id);
  }
}

class ProvinceButton {
  final String name;
  final Offset position;
  final Size size;

  ProvinceButton({
    required this.name,
    required this.position,
    required this.size,
  });
}

class KoreaMapPainter extends CustomPainter {
  final String? selectedProvince;
  final Color primaryColor;

  KoreaMapPainter({
    this.selectedProvince,
    required this.primaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..strokeWidth = 2.0;

    final scale = size.width / 300;
    
    // 배경
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.grey[50]!,
    );

    // 각 도 그리기
    _drawProvince(canvas, '서울', 
      Rect.fromCenter(
        center: Offset(size.width * 0.4, size.height * 0.25),
        width: 20 * scale,
        height: 20 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '경기도',
      Rect.fromCenter(
        center: Offset(size.width * 0.33, size.height * 0.2),
        width: 50 * scale,
        height: 50 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '강원도',
      Rect.fromCenter(
        center: Offset(size.width * 0.53, size.height * 0.15),
        width: 50 * scale,
        height: 70 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '충청북도',
      Rect.fromCenter(
        center: Offset(size.width * 0.4, size.height * 0.4),
        width: 50 * scale,
        height: 35 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '충청남도',
      Rect.fromCenter(
        center: Offset(size.width * 0.2, size.height * 0.4),
        width: 50 * scale,
        height: 50 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '전라북도',
      Rect.fromCenter(
        center: Offset(size.width * 0.2, size.height * 0.6),
        width: 50 * scale,
        height: 35 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '전라남도',
      Rect.fromCenter(
        center: Offset(size.width * 0.13, size.height * 0.73),
        width: 50 * scale,
        height: 50 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '경상북도',
      Rect.fromCenter(
        center: Offset(size.width * 0.6, size.height * 0.4),
        width: 50 * scale,
        height: 70 * scale,
      ), paint, scale);
    
    _drawProvince(canvas, '경상남도',
      Rect.fromCenter(
        center: Offset(size.width * 0.47, size.height * 0.67),
        width: 50 * scale,
        height: 50 * scale,
      ), paint, scale);
  }

  void _drawProvince(Canvas canvas, String name, Rect rect, Paint paint, double scale) {
    final isSelected = name == selectedProvince;
    
    // 그림자
    if (isSelected) {
      paint.style = PaintingStyle.fill;
      paint.color = primaryColor.withOpacity(0.2);
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.inflate(2),
          Radius.circular(6 * scale),
        ),
        paint,
      );
      paint.maskFilter = null;
    }
    
    // 배경
    paint.style = PaintingStyle.fill;
    paint.color = isSelected 
        ? primaryColor
        : Colors.white;
    
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(6 * scale)),
      paint,
    );
    
    // 테두리
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 1 * scale;
    paint.color = isSelected 
        ? primaryColor
        : Colors.grey[400]!;
    
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(6 * scale)),
      paint,
    );
    
    // 텍스트
    final textPainter = TextPainter(
      text: TextSpan(
        text: name.length > 3 ? name.substring(0, 2) : name,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.grey[700],
          fontSize: (name == '서울' ? 9 : 10) * scale,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    
    final textOffset = Offset(
      rect.center.dx - textPainter.width / 2,
      rect.center.dy - textPainter.height / 2,
    );
    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(KoreaMapPainter oldDelegate) {
    return oldDelegate.selectedProvince != selectedProvince;
  }
}
