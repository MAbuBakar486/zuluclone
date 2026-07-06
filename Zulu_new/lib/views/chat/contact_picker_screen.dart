import 'package:flutter/material.dart';
import '../../../app_constants.dart';
import '../../models/user_model.dart';
import '../../services/mock_data_service.dart';
import '../../widgets/contact_avatar.dart';

class ContactPickerScreen extends StatefulWidget {
  const ContactPickerScreen({super.key});

  @override
  State<ContactPickerScreen> createState() => _ContactPickerScreenState();
}

class _ContactPickerScreenState extends State<ContactPickerScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final List<UserModel> _selectedContacts = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelectContact(UserModel contact) {
    setState(() {
      if (_selectedContacts.contains(contact)) {
        _selectedContacts.remove(contact);
      } else {
        _selectedContacts.add(contact);
      }
    });
  }

  void _sendSelectedContacts() {
    if (_selectedContacts.isEmpty) return;
    Navigator.pop(context, _selectedContacts);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? zuluappWhite : zuluappBlack;

    // Filter contacts based on search query
    final filteredContacts = MockDataService.contacts.where((c) {
      return c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.phoneNumber.contains(_searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: TextField(
          controller: _searchController,
          onChanged: (val) {
            setState(() {
              _searchQuery = val;
            });
          },
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Search contacts...',
            hintStyle: TextStyle(color: Colors.white60),
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_selectedContacts.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Text(
                  '${_selectedContacts.length} selected',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Horizontal list of selected contacts
          if (_selectedContacts.isNotEmpty)
            Container(
              height: 90,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: isDark ? Colors.white10 : Colors.black.withOpacity(0.02),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _selectedContacts.length,
                itemBuilder: (context, index) {
                  final contact = _selectedContacts[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            ContactAvatar(user: contact, radius: 22),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 50,
                              child: Text(
                                contact.name.split(' ')[0],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, color: textColor),
                              ),
                            ),
                          ],
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: GestureDetector(
                            onTap: () => _toggleSelectContact(contact),
                            child: const CircleAvatar(
                              radius: 8,
                              backgroundColor: Colors.grey,
                              child: Icon(Icons.close, size: 10, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

          // Main contacts list
          Expanded(
            child: ListView.builder(
              itemCount: filteredContacts.length,
              itemBuilder: (context, index) {
                final contact = filteredContacts[index];
                final isSelected = _selectedContacts.contains(contact);

                return ListTile(
                  leading: Stack(
                    children: [
                      ContactAvatar(user: contact, radius: 20),
                      if (isSelected)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 8,
                            backgroundColor: zuluappPRIMARYcolor,
                            child: const Icon(Icons.check, size: 10, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                  title: Text(
                    contact.name,
                    style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
                  ),
                  subtitle: Text(
                    contact.phoneNumber,
                    style: TextStyle(color: zuluappGrey, fontSize: 13),
                  ),
                  trailing: Checkbox(
                    value: isSelected,
                    onChanged: (_) => _toggleSelectContact(contact),
                    activeColor: zuluappPRIMARYcolor,
                  ),
                  onTap: () => _toggleSelectContact(contact),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: _selectedContacts.isNotEmpty
          ? FloatingActionButton(
              backgroundColor: zuluappPRIMARYcolor,
              foregroundColor: Colors.white,
              onPressed: _sendSelectedContacts,
              child: const Icon(Icons.check),
            )
          : null,
    );
  }
}
