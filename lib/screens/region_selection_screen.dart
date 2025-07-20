import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/region_provider.dart';
import '../models/simple_region.dart';

class RegionSelectionScreen extends StatefulWidget {
  const RegionSelectionScreen({Key? key}) : super(key: key);

  @override
  State<RegionSelectionScreen> createState() => _RegionSelectionScreenState();
}

class _RegionSelectionScreenState extends State<RegionSelectionScreen> {
  String? selectedMainRegion;
  
  // 지역 데이터 구조
  final Map<String, List<String>> regionData = {
    '전체': ['전체 지역'],
    '수도권': [
      '서울', '인천', '수원', '성남', '의정부', '안양', '부천', '광명', '평택', '동두천',
      '안산', '고양', '과천', '구리', '남양주', '오산', '시흥', '군포', '의왕', '하남',
      '용인', '파주', '이천', '안성', '김포', '화성', '광주', '양주', '포천', '여주',
      '연천', '가평', '양평'
    ],
    '강원': [
      '춘천', '원주', '강릉', '동해', '태백', '속초', '삼척', '홍천', '횡성', '영월',
      '평창', '정선', '철원', '화천', '양구', '인제', '고성', '양양'
    ],
    '충청': [
      '대전', '세종', '청주', '충주', '제천', '보은', '옥천', '영동', '증평', '진천',
      '괴산', '음성', '단양', '천안', '공주', '보령', '아산', '서산', '논산', '계룡',
      '당진', '금산', '부여', '서천', '청양', '홍성', '예산', '태안'
    ],
    '전라': [
      '광주', '제주', '전주', '익산', '군산', '정읍', '남원', '김제', '무주', '완주',
      '부안', '고창', '임실', '순창', '진안', '장수', '목포', '여수', '순천', '나주',
      '광양', '담양', '곡성', '구례', '고흥', '보성', '화순', '장흥', '강진', '해남',
      '영암', '무안', '함평', '영광', '장성', '완도', '진도', '신안'
    ],
    '경상': [
      '부산', '울산', '대구', '포항', '경주', '김천', '안동', '구미', '영주', '영천',
      '상주', '문경', '경산', '의성', '청송', '영양', '영덕', '청도', '고령', '성주',
      '칠곡', '예천', '봉화', '울진', '울릉', '창원', '진주', '통영', '사천', '김해',
      '밀양', '거제', '양산', '의령', '함안', '창녕', '고성', '남해', '하동', '산청',
      '함양', '거창', '합천'
    ]
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          '지역 선택',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
      ),
      body: Row(
        children: [
          // 왼쪽: 상위 지역 목록
          Container(
            width: 120,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(
                right: BorderSide(
                  color: Colors.grey[300]!,
                  width: 1,
                ),
              ),
            ),
            child: ListView(
              children: regionData.keys.map((mainRegion) {
                final isSelected = selectedMainRegion == mainRegion;
                return InkWell(
                  onTap: () {
                    setState(() {
                      selectedMainRegion = mainRegion;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.transparent,
                      border: isSelected
                          ? Border(
                              left: BorderSide(
                                color: Theme.of(context).primaryColor,
                                width: 3,
                              ),
                            )
                          : null,
                    ),
                    child: Text(
                      mainRegion,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Theme.of(context).primaryColor : Colors.black87,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // 오른쪽: 하위 지역 목록
          Expanded(
            child: selectedMainRegion == null
                ? const Center(
                    child: Text(
                      '지역을 선택해주세요',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: regionData[selectedMainRegion]!.length,
                    itemBuilder: (context, index) {
                      final subRegion = regionData[selectedMainRegion]![index];
                      final regionProvider = context.watch<RegionProvider>();
                      final isSelected = subRegion == '전체 지역' 
                          ? regionProvider.selectedSimpleRegion == null
                          : regionProvider.selectedSimpleRegion?.name == subRegion;
                      
                      return InkWell(
                        onTap: () async {
                          // 선택한 지역 정보를 Provider에 저장
                          SimpleRegion? region;
                          
                          if (subRegion == '전체 지역') {
                            // 전체 지역 선택 시 null로 설정
                            region = null;
                          } else {
                            region = SimpleRegion(
                              id: '${selectedMainRegion}_$subRegion',
                              name: subRegion,
                              parentName: selectedMainRegion,
                            );
                          }
                          
                          await regionProvider.setSelectedRegion(region);
                          
                          // 화면 닫기
                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.grey[200]!,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                subRegion,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isSelected ? Theme.of(context).primaryColor : Colors.black87,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check,
                                  color: Theme.of(context).primaryColor,
                                  size: 20,
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
