import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import 'package:zulucne/app_constants.dart';
import 'package:zulucne/models/user_model.dart';
import 'package:zulucne/models/message_model.dart';
import 'package:zulucne/models/country_model.dart';
import 'package:zulucne/viewmodels/chat_viewmodel.dart';
import 'package:zulucne/services/localization_service.dart';

class AddUnsavedContactScreen extends ConsumerStatefulWidget {
  final String currentUserPhoneNumber;

  AddUnsavedContactScreen({
    Key? key,
    required this.currentUserPhoneNumber,
  }) : super(key: key);

  @override
  ConsumerState<AddUnsavedContactScreen> createState() =>
      _AddUnsavedContactScreenState();
}

class _AddUnsavedContactScreenState
    extends ConsumerState<AddUnsavedContactScreen> {
  final _phoneController = TextEditingController();
  String? _phoneCode = '+1';
  CountryModel? _selectedCountry;
  bool _isLoading = false;
  bool? _isUserFound;

  @override
  void initState() {
    super.initState();
    _initializeCountryCode();
  }

  Future<void> _initializeCountryCode() async {
    final detectedCode = await _detectCountryCode();
    if (mounted && detectedCode != null) {
      setState(() {
        _selectedCountry = detectedCode;
        _phoneCode = detectedCode.dialCode;
      });
    }
  }

  Future<CountryModel?> _detectCountryCode() async {
    try {
      // 1. Try GPS Location based detection first
      try {
        final isServiceEnabled = await Geolocator.isLocationServiceEnabled();
        LocationPermission permission = await Geolocator.checkPermission();

        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (isServiceEnabled &&
            (permission == LocationPermission.whileInUse ||
                permission == LocationPermission.always)) {
          Position? position = await Geolocator.getLastKnownPosition();

          if (position == null) {
            try {
              position = await Geolocator.getCurrentPosition(
                locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.low,
                  timeLimit: Duration(seconds: 8),
                ),
              );
            } catch (_) {
              position = null;
            }
          }

          if (position != null) {
            final response = await Dio().get(
              'https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${position.latitude}&longitude=${position.longitude}&localityLanguage=en',
            ).timeout(const Duration(seconds: 5));

            if (response.statusCode == 200 && response.data != null) {
              final countryCode = response.data['countryCode'] as String?;
              if (countryCode != null && countryCode.isNotEmpty) {
                return CountryModel.allCountries.firstWhere(
                  (c) => c.isoCode.toUpperCase() == countryCode.toUpperCase(),
                  orElse: () => CountryModel.allCountries.first,
                );
              }
            }
          }
        }
      } catch (e) {
        print('GPS detection skipped/failed: $e');
      }

      // 2. Fallback to IP-based lookup
      final ipServices = [
        {'url': 'https://ipapi.co/json/', 'key': 'country_code'},
        {'url': 'https://ipinfo.io/json', 'key': 'country'},
        {'url': 'http://ip-api.com/json', 'key': 'countryCode'},
      ];

      final results = await Future.wait(
        ipServices.map((service) async {
          try {
            final response = await Dio()
                .get(service['url']!)
                .timeout(const Duration(seconds: 8));
            if (response.statusCode == 200 && response.data != null) {
              final code = response.data[service['key']] as String?;
              if (code != null && code.isNotEmpty) return code;
            }
          } catch (_) {}
          return null;
        }),
      );

      final detectedCode =
          results.firstWhere((element) => element != null, orElse: () => null);
      if (detectedCode != null) {
        return CountryModel.allCountries.firstWhere(
          (c) => c.isoCode.toUpperCase() == detectedCode.toUpperCase(),
          orElse: () => CountryModel.allCountries.first,
        );
      }
    } catch (e) {
      print('Country detection failed: $e');
    }
    return null;
  }

  Future<void> _searchUser(String fullPhoneNumber) async {
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Try searching by 'phoneNumber' (Zulu_new format)
      var snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('phoneNumber', isEqualTo: fullPhoneNumber)
          .limit(1)
          .get();

      // 2. If not found, try searching by 'phone' (Zulu_old format)
      if (snapshot.docs.isEmpty) {
        snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('phone', isEqualTo: fullPhoneNumber)
            .limit(1)
            .get();
      }

      // 3. If still not found, try searching in 'phonenumbervariants' (Zulu_old array format)
      if (snapshot.docs.isEmpty) {
        snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('phonenumbervariants', arrayContains: fullPhoneNumber)
            .limit(1)
            .get();
      }
      
      // 4. Last resort: Try fetching by document ID (if ID is the phone number)
      if (snapshot.docs.isEmpty) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(fullPhoneNumber)
            .get();
        if (doc.exists) {
          // Create a mock snapshot list for the logic below
          // (Note: This is a bit hacky but keeps the structure consistent)
          _handleFoundUser(doc.id, doc.data()!, fullPhoneNumber);
          return;
        }
      }

      if (mounted) {
        if (snapshot.docs.isNotEmpty) {
          final userData = snapshot.docs[0].data();
          _handleFoundUser(snapshot.docs[0].id, userData, fullPhoneNumber);
        } else {
          setState(() {
            _isLoading = false;
            _isUserFound = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error searching user: $e')),
        );
      }
    }
  }

  void _handleFoundUser(String docId, Map<String, dynamic> userData, String searchedPhone) {
    // Handle different field names between Zulu_new and Zulu_old
    final name = userData['name'] ?? userData['displayName'] ?? userData['nickname'] ?? 'User';
    final phone = userData['phoneNumber'] ?? userData['phone'] ?? searchedPhone;
    
    final foundUser = UserModel(
      id: docId,
      name: name,
      username: userData['username'] ?? name.toLowerCase().replaceAll(' ', '_'),
      about: userData['about'] ?? userData['aboutMe'] ?? '',
      phoneNumber: phone,
      avatarUrl: userData['photoURL'] ?? userData['avatarUrl'] ?? userData['photoUrl'],
      isOnline: userData['isOnline'] ?? false,
      lastSeen: userData['lastSeen'] is int 
          ? DateTime.fromMillisecondsSinceEpoch(userData['lastSeen'])
          : (userData['lastSeen'] is Timestamp 
              ? (userData['lastSeen'] as Timestamp).toDate()
              : null),
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      _startChat(foundUser);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _startChat(UserModel user) {
    final chatState = ref.read(chatProvider);
    
    // Find existing 1:1 chat with this user
    var existing;
    for (var chat in chatState.chats) {
      if (!chat.isGroup && !chat.isBroadcast && chat.members.any((m) => m.id == user.id)) {
        existing = chat;
        break;
      }
    }

    if (existing != null) {
      context.pop();
      context.push('/chat/${existing.id}');
    } else {
      // Generate correct chat ID using phone numbers (sorted)
      final currentPhone = widget.currentUserPhoneNumber;
      final peerPhone = user.phoneNumber;
      
      // Sort phone numbers to create consistent chat ID (like Zulu_old)
      final currentNum = int.tryParse(currentPhone.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final peerNum = int.tryParse(peerPhone.replaceAll(RegExp(r'\D'), '')) ?? 0;
      final newChatId = currentNum >= peerNum 
          ? '$currentPhone-$peerPhone' 
          : '$peerPhone-$currentPhone';
      
      ref.read(chatProvider.notifier).sendMessage(
            chatId: newChatId,
            text: 'Say Hi! 👋',
            type: MessageType.text,
          );
      context.pop();
      context.push('/chat/$newChatId');
    }
  }

  void _inviteUser() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Invite link copied to clipboard',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localization = ref.watch(localizationProvider);

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: Text(
          'Search User',
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        elevation: 0.4,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back, size: 24),
        ),
      ),
      body: Stack(
        children: [
          Container(
            color: isDark
                ? zuluappBACKGROUNDcolorDarkMode
                : zuluappBACKGROUNDcolorLightMode,
            child: _isUserFound == false
                ? _buildUserNotFoundWidget(isDark, localization)
                : _buildSearchForm(isDark, localization),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    zuluappSECONDARYolor,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSearchForm(bool isDark, LocalizationService localization) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 52, 17, 8),
            child: Container(
              height: 63,
              decoration: BoxDecoration(
                border: Border.all(
                  color: zuluappGrey.withOpacity(0.2),
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  // Country Code Selector with Flag
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: GestureDetector(
                      onTap: () => _showCountryPicker(),
                      child: Row(
                        children: [
                          if (_selectedCountry != null)
                            Image.asset(
                              _selectedCountry!.flagAsset,
                              width: 32,
                              height: 24,
                            )
                          else
                            const SizedBox(width: 32),
                          const SizedBox(width: 8),
                          Text(
                            _phoneCode ?? '+1',
                            style: TextStyle(
                              color: isDark ? zuluappWhite : zuluappBlack,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down,
                            color: zuluappGrey,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Divider
                  Container(
                    width: 1,
                    color: zuluappGrey.withOpacity(0.2),
                  ),
                  // Phone Input Field
                  Expanded(
                    child: TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      style: TextStyle(
                        color: isDark ? zuluappWhite : zuluappBlack,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Phone number',
                        hintStyle: TextStyle(color: zuluappGrey),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 22, 13, 8),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        final phone = _phoneController.text.trim();
                        if (phone.isNotEmpty) {
                          final fullNumber = '$_phoneCode$phone';
                          if (fullNumber != widget.currentUserPhoneNumber) {
                            _searchUser(fullNumber);
                            // _startChat(user);
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Cannot search yourself',
                                ),
                              ),
                            );
                          }
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please enter a phone number',
                              ),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: zuluappPRIMARYcolor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Search User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCountryPicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final countries = CountryModel.allCountries;
    final searchController = TextEditingController();
    List<CountryModel> filteredCountries = countries;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: isDark ? zuluappDIALOGColorDarkMode : zuluappDIALOGColorLightMode,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: zuluappGrey.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 15),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Text(
                  'Select Country',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? zuluappWhite : zuluappBlack,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: TextField(
                  controller: searchController,
                  onChanged: (query) {
                    setState(() {
                      filteredCountries = countries
                          .where((c) =>
                              c.name.toLowerCase().contains(query.toLowerCase()) ||
                              c.dialCode.contains(query) ||
                              c.isoCode.toLowerCase().contains(query.toLowerCase()))
                          .toList();
                    });
                  },
                  style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    hintStyle: TextStyle(color: zuluappGrey),
                    prefixIcon: Icon(Icons.search, color: zuluappGrey),
                    filled: true,
                    fillColor: isDark
                        ? zuluappBACKGROUNDcolorDarkMode
                        : zuluappBACKGROUNDcolorLightMode,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: filteredCountries.length,
                  itemBuilder: (context, index) {
                    final country = filteredCountries[index];
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.asset(
                          country.flagAsset,
                          width: 32,
                          height: 24,
                          fit: BoxFit.cover,
                        ),
                      ),
                      title: Text(
                        country.name,
                        style: TextStyle(
                          color: isDark ? zuluappWhite : zuluappBlack,
                        ),
                      ),
                      trailing: Text(
                        country.dialCode,
                        style: TextStyle(color: zuluappGrey),
                      ),
                      onTap: () {
                        this.setState(() {
                          _selectedCountry = country;
                          _phoneCode = country.dialCode;
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserNotFoundWidget(bool isDark, LocalizationService localization) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.person_off,
          size: 80,
          color: zuluappGrey.withOpacity(0.5),
        ),
        const SizedBox(height: 24),
        Text(
          'User not found',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? zuluappWhite : zuluappBlack,
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            '${_phoneCode}${_phoneController.text.trim()} is not on ZuluApp yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: zuluappGrey,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: 32),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _inviteUser,
              icon: const Icon(Icons.share),
              label: const Text('Invite User'),
              style: ElevatedButton.styleFrom(
                backgroundColor: zuluappSECONDARYolor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  _isUserFound = null;
                  _phoneController.clear();
                });
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                side: BorderSide(
                  color: zuluappGrey.withOpacity(0.3),
                ),
              ),
              child: Text(
                'Search Another Number',
                style: TextStyle(
                  color: isDark ? zuluappWhite : zuluappBlack,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
