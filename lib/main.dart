import 'dart:convert';
import 'dart:ui_web' as ui_web;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kakao_map_plugin/kakao_map_plugin.dart';
import 'package:web/web.dart' as web;

const String kKakaoJsKey = String.fromEnvironment('KAKAO_JS_KEY');
const String kTourApiKey = String.fromEnvironment('TOUR_API_KEY');

const FirebaseOptions kWebFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyCgd89SJDxdpTsbMdljLWyN1e5iBjDpQ2k',
  appId: '1:229908409720:web:f713745a8a607aef9eac8d',
  messagingSenderId: '229908409720',
  projectId: 'travel-hackathon-63456',
  authDomain: 'travel-hackathon-63456.firebaseapp.com',
  storageBucket: 'travel-hackathon-63456.firebasestorage.app',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: kIsWeb ? kWebFirebaseOptions : null,
  );

  AuthRepository.initialize(
    appKey: kKakaoJsKey,
    baseUrl: 'http://localhost',
  );

  runApp(const WishTravelApp());
}

class WishTravelApp extends StatelessWidget {
  const WishTravelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '가고 싶은 여행지 보관함',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1D4ED8),
        useMaterial3: true,
      ),
      home: const AuthGatePage(),
    );
  }
}

class AuthGatePage extends StatelessWidget {
  const AuthGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) {
          return TravelVaultHomePage(user: snapshot.data!);
        }
        return const AuthScreen();
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _loading = false;
  String? _errorMessage;

  final _emailController = TextEditingController();
  final _pwController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _pwController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final pw = _pwController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || pw.length < 6 || (!_isLogin && name.isEmpty)) {
      setState(() {
        _errorMessage = _isLogin
            ? '이메일과 비밀번호(6자 이상)를 입력해 주세요.'
            : '이메일, 비밀번호(6자 이상), 이름을 모두 입력해 주세요.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: pw,
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: pw,
        );
        await cred.user?.updateDisplayName(name);
        await cred.user?.reload();
        if (cred.user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(cred.user!.uid)
              .set({
            'email': email,
            'name': name,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = e.message ?? '인증 중 오류가 발생했습니다.';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('가고 싶은 여행지 보관함 · 로그인')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            margin: const EdgeInsets.all(20),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _isLogin ? '로그인' : '회원가입',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  if (!_isLogin) ...[
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: '이름',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: '이메일 ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pwController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'PW (6자 이상)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(_isLogin ? '로그인하기' : '가입하고 시작하기'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isLogin = !_isLogin;
                        _errorMessage = null;
                      });
                    },
                    child: Text(
                      _isLogin
                          ? '계정이 없나요? 회원가입 (이메일 ID · PW · 이름)'
                          : '이미 계정이 있나요? 로그인',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TourPlace {
  final String contentId;
  final String title;
  final String addr1;
  final String imageUrl;
  final double lat;
  final double lng;

  TourPlace({
    required this.contentId,
    required this.title,
    required this.addr1,
    required this.imageUrl,
    required this.lat,
    required this.lng,
  });

  factory TourPlace.fromApiJson(dynamic json) {
    final map = (json as Map).cast<String, dynamic>();
    final firstImage = (map['firstimage'] ?? '').toString().trim();
    final secondImage = (map['firstimage2'] ?? '').toString().trim();
    final rawImg = firstImage.isNotEmpty ? firstImage : secondImage;
    final httpsImg = rawImg.startsWith('http://')
        ? rawImg.replaceFirst('http://', 'https://')
        : rawImg;

    return TourPlace(
      contentId: (map['contentid'] ?? '').toString(),
      title: (map['title'] ?? '이름 없음').toString(),
      addr1: (map['addr1'] ?? '주소 정보 없음').toString(),
      imageUrl: httpsImg,
      lat: double.tryParse((map['mapy'] ?? '').toString()) ?? 37.5665,
      lng: double.tryParse((map['mapx'] ?? '').toString()) ?? 126.9780,
    );
  }

  Map<String, dynamic> toMap() => {
        'contentId': contentId,
        'title': title,
        'addr1': addr1,
        'imageUrl': imageUrl,
        'lat': lat,
        'lng': lng,
        'savedAt': FieldValue.serverTimestamp(),
      };

  factory TourPlace.fromMap(dynamic raw) {
    final map = (raw as Map).cast<String, dynamic>();
    return TourPlace(
      contentId: (map['contentId'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      addr1: (map['addr1'] ?? '').toString(),
      imageUrl: (map['imageUrl'] ?? '').toString(),
      lat: (map['lat'] as num?)?.toDouble() ?? 37.5665,
      lng: (map['lng'] as num?)?.toDouble() ?? 126.9780,
    );
  }
}

class TravelVaultHomePage extends StatefulWidget {
  final User user;
  const TravelVaultHomePage({super.key, required this.user});

  @override
  State<TravelVaultHomePage> createState() => _TravelVaultHomePageState();
}

class _TravelVaultHomePageState extends State<TravelVaultHomePage> {
  int _selectedTabIndex = 0;
  String _selectedAreaCode = '1';
  bool _isLoadingPlaces = false;
  String? _apiError;
  List<TourPlace> _places = [];
  TourPlace? _focusedPlace;

  KakaoMapController? _mapController;
  List<Marker> _markers = [];

  static const Map<String, String> _areaOptions = {
    '1': '서울',
    '6': '부산',
    '31': '경기도',
    '32': '강원특별자치도',
    '37': '전북특별자치도',
    '39': '제주도',
  };

  String? _profileName;
  final Set<String> _registeredViewIds = {};

  dynamic get _bookmarkCol => FirebaseFirestore.instance
      .collection('users')
      .doc(widget.user.uid)
      .collection('bookmarks');

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _fetchAreaPlaces(_selectedAreaCode);
  }

  Future<void> _loadUserName() async {
    if (widget.user.displayName != null &&
        widget.user.displayName!.trim().isNotEmpty) {
      setState(() => _profileName = widget.user.displayName!.trim());
    }
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid)
        .get();
    final data = doc.data();
    final firestoreName = (data?['name'] ?? '').toString().trim();
    if (firestoreName.isNotEmpty && mounted) {
      setState(() => _profileName = firestoreName);
    }
  }

  Future<void> _fetchAreaPlaces(String areaCode) async {
    if (kTourApiKey.isEmpty) {
      setState(() {
        _apiError = 'TOUR_API_KEY가 전달되지 않았습니다. --dart-define 옵션을 확인해 주세요.';
      });
      return;
    }

    setState(() {
      _isLoadingPlaces = true;
      _apiError = null;
    });

    try {
      final uri = Uri.https(
        'apis.data.go.kr',
        '/B551011/KorService2/areaBasedList2',
        {
          'serviceKey': kTourApiKey,
          'MobileOS': 'WEB',
          'MobileApp': 'WishTravelVault',
          '_type': 'json',
          'areaCode': areaCode,
          'contentTypeId': '12',
          'numOfRows': '50',
          'pageNo': '1',
        },
      );

      final res = await http.get(uri);
      if (res.statusCode != 200) {
        throw Exception('API 응답 코드: ${res.statusCode}');
      }

      final decoded = jsonDecode(res.body);
      final rawItems = decoded['response']?['body']?['items']?['item'];

      final List<dynamic> itemList = rawItems is List
          ? rawItems
          : rawItems != null
              ? [rawItems]
              : [];

      final allParsed = itemList
          .map(TourPlace.fromApiJson)
          .where((p) => p.contentId.isNotEmpty)
          .toList();

      allParsed.sort((a, b) {
        final aHasImg = a.imageUrl.isNotEmpty ? 0 : 1;
        final bHasImg = b.imageUrl.isNotEmpty ? 0 : 1;
        return aHasImg.compareTo(bHasImg);
      });

      if (kIsWeb) {
        for (final p in allParsed) {
          if (p.imageUrl.isNotEmpty) {
            _ensureWebImageRegistered(p.contentId, p.imageUrl);
          }
        }
      }

      setState(() {
        _places = allParsed;
        _focusedPlace = allParsed.isNotEmpty ? allParsed.first : null;
        _markers = allParsed
            .map(
              (p) => Marker(
                markerId: p.contentId,
                latLng: LatLng(p.lat, p.lng),
              ),
            )
            .toList();
      });

      if (_focusedPlace != null && _mapController != null) {
        await _mapController!.setCenter(
          LatLng(_focusedPlace!.lat, _focusedPlace!.lng),
        );
      }
    } catch (e) {
      setState(() {
        _apiError = '관광정보를 불러오지 못했습니다: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingPlaces = false);
      }
    }
  }

  void _ensureWebImageRegistered(String contentId, String imageUrl) {
    if (!kIsWeb) return;
    final viewType = 'tour-img-$contentId';
    if (_registeredViewIds.contains(viewType)) return;
    _registeredViewIds.add(viewType);

    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final img = web.document.createElement('img') as web.HTMLImageElement;
      img.src = imageUrl;
      img.style.width = '100%';
      img.style.height = '100%';
      img.style.objectFit = 'cover';
      img.style.borderRadius = '8px';
      return img;
    });
  }

  Widget _buildPlaceThumbnail(TourPlace place) {
    if (place.imageUrl.isEmpty) {
      return _placeholderBox(label: '사진없음');
    }

    if (kIsWeb) {
      _ensureWebImageRegistered(place.contentId, place.imageUrl);
      return SizedBox(
        width: 88,
        height: 64,
        child: HtmlElementView(viewType: 'tour-img-${place.contentId}'),
      );
    }

    return Image.network(
      place.imageUrl,
      width: 88,
      height: 64,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _placeholderBox(label: '로드실패'),
    );
  }

  Future<void> _toggleBookmark(TourPlace place, bool isAlreadySaved) async {
    final docRef = _bookmarkCol.doc(place.contentId);
    if (isAlreadySaved) {
      await docRef.delete();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('보관함에서 "${place.title}" 찜을 취소했습니다.')),
        );
      }
    } else {
      await docRef.set(place.toMap());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${place.title}"을(를) 내 보관함에 찜했습니다!')),
        );
      }
    }
  }

  Future<void> _focusPlace(TourPlace place) async {
    setState(() => _focusedPlace = place);
    if (_mapController != null) {
      await _mapController!.setCenter(LatLng(place.lat, place.lng));
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = (_profileName != null && _profileName!.isNotEmpty)
        ? _profileName!
        : (widget.user.email ?? '여행자');

    return StreamBuilder<dynamic>(
      stream: _bookmarkCol.snapshots(),
      builder: (context, bookmarkSnap) {
        final List<dynamic> savedDocs = bookmarkSnap.data?.docs ?? [];
        final savedIds = savedDocs.map((d) => d.id.toString()).toSet();
        final savedPlaces =
            savedDocs.map((d) => TourPlace.fromMap(d.data())).toList();

        return Scaffold(
          appBar: AppBar(
            title: Text('$displayName님의 여행지 보관함'),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    '$displayName 님',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              IconButton(
                tooltip: '로그아웃',
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: _selectedTabIndex == 0
              ? _buildExploreTab(savedIds)
              : _buildBookmarksTab(displayName, savedPlaces),
          bottomNavigationBar: KakaoMapPointerInterceptor(
            child: NavigationBar(
              selectedIndex: _selectedTabIndex,
              onDestinationSelected: (idx) {
                setState(() => _selectedTabIndex = idx);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.explore),
                  label: '지역별 관광조회',
                ),
                NavigationDestination(
                  icon: Icon(Icons.bookmark),
                  label: '내 보관함 (${savedIds.length})',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildExploreTab(Set<String> savedIds) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                const Icon(Icons.location_city),
                const SizedBox(width: 8),
                const Text(
                  '지역 선택:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 10),
                ..._areaOptions.entries.map((entry) {
                  final selected = entry.key == _selectedAreaCode;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedAreaCode = entry.key);
                        _fetchAreaPlaces(entry.key);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 240,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: KakaoMap(
                center: LatLng(
                  _focusedPlace?.lat ?? 37.5665,
                  _focusedPlace?.lng ?? 126.9780,
                ),
                currentLevel: 7,
                markers: _markers,
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                onMarkerTap: (markerId, latLng, zoomLevel) {
                  for (final p in _places) {
                    if (p.contentId == markerId) {
                      setState(() => _focusedPlace = p);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('선택된 마커: ${p.title}')),
                      );
                      break;
                    }
                  }
                },
              ),
            ),
          ),
        ),
        if (_focusedPlace != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(
              children: [
                const Icon(Icons.place, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '지도 포커스: ${_focusedPlace!.title} (${_focusedPlace!.addr1})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _isLoadingPlaces
              ? const Center(child: CircularProgressIndicator())
              : _apiError != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          _apiError!,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : _places.isEmpty
                      ? const Center(child: Text('조회된 관광지가 없습니다.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _places.length,
                          itemBuilder: (context, index) {
                            final place = _places[index];
                            final isSaved = savedIds.contains(place.contentId);
                            final isFocused =
                                _focusedPlace?.contentId == place.contentId;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              color: isFocused
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                      .withValues(alpha: 0.35)
                                  : null,
                              child: ListTile(
                                onTap: () => _focusPlace(place),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: _buildPlaceThumbnail(place),
                                ),
                                title: Text(
                                  place.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  place.addr1,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: IconButton(
                                  tooltip: isSaved ? '찜 취소하기' : '찜하기',
                                  onPressed: () =>
                                      _toggleBookmark(place, isSaved),
                                  icon: Icon(
                                    isSaved
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isSaved ? Colors.red : null,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }

  Widget _placeholderBox({String label = '사진없음'}) {
    return Container(
      width: 88,
      height: 64,
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.photo, color: Colors.grey, size: 20),
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildBookmarksTab(String displayName, List<TourPlace> savedPlaces) {
    if (kIsWeb) {
      for (final item in savedPlaces) {
        if (item.imageUrl.isNotEmpty) {
          _ensureWebImageRegistered(item.contentId, item.imageUrl);
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '$displayName 님의 개인 찜 보관함 (${savedPlaces.length}곳)',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: savedPlaces.isEmpty
              ? const Center(
                  child: Text('아직 찜한 여행지가 없습니다. 목록에서 하트를 눌러 추가해 보세요!'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: savedPlaces.length,
                  itemBuilder: (context, index) {
                    final item = savedPlaces[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _buildPlaceThumbnail(item),
                        ),
                        title: Text(item.title),
                        subtitle: Text(item.addr1),
                        trailing: TextButton.icon(
                          onPressed: () => _toggleBookmark(item, true),
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          label: const Text('취소'),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}