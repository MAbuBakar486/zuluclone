import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app_constants.dart';
import '../../models/user_model.dart';
import '../../services/mock_data_service.dart';
import '../../viewmodels/chat_viewmodel.dart';
import '../../widgets/contact_avatar.dart';

class NewGroupScreen extends ConsumerStatefulWidget {
  final bool isBroadcast;

  const NewGroupScreen({super.key, this.isBroadcast = false});

  @override
  ConsumerState<NewGroupScreen> createState() => _NewGroupScreenState();
}

class _NewGroupScreenState extends ConsumerState<NewGroupScreen> {
  final List<UserModel> _selectedContacts = [];
  bool _isStepTwo = false;
  final _nameController = TextEditingController();
  String? _groupIconUrl;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _toggleContact(UserModel contact) {
    setState(() {
      if (_selectedContacts.contains(contact)) {
        _selectedContacts.remove(contact);
      } else {
        _selectedContacts.add(contact);
      }
    });
  }

  void _nextStep() {
    if (_selectedContacts.isEmpty) return;
    setState(() {
      _isStepTwo = true;
    });
  }

  void _create() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    if (widget.isBroadcast) {
      ref.read(chatProvider.notifier).createBroadcast(name, _selectedContacts);
    } else {
      ref.read(chatProvider.notifier).createGroup(name, _selectedContacts);
    }

    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = widget.isBroadcast ? 'New Broadcast' : 'New Group';

    if (_isStepTwo) {
      return _buildStepTwo(isDark, title);
    }

    return _buildStepOne(isDark, title);
  }

  Widget _buildStepOne(bool isDark, String title) {
    final contacts = MockDataService.contacts;

    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(
              '${_selectedContacts.length} of ${contacts.length} selected',
              style: const TextStyle(fontSize: 13, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          if (_selectedContacts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: _nextStep,
            )
        ],
      ),
      body: Column(
        children: [
          // Selected chips row
          if (_selectedContacts.isNotEmpty)
            Container(
              height: 90,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: isDark ? Colors.white10 : Colors.black12)),
              ),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _selectedContacts.length,
                itemBuilder: (context, index) {
                  final contact = _selectedContacts[index];
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            ContactAvatar(user: contact, radius: 20),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: 50,
                              child: Text(
                                contact.name.split(' ')[0],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontSize: 11),
                              ),
                            )
                          ],
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => _toggleContact(contact),
                            child: CircleAvatar(
                              radius: 8,
                              backgroundColor: zuluappGrey,
                              child: const Icon(Icons.close, size: 10, color: Colors.white),
                            ),
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
            ),

          // Search details placeholder
          Expanded(
            child: ListView.builder(
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                final isSelected = _selectedContacts.contains(contact);

                return ListTile(
                  leading: Stack(
                    children: [
                      ContactAvatar(user: contact, radius: 22),
                      if (isSelected)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 8,
                            backgroundColor: zuluappPRIMARYcolor,
                            child: const Icon(Icons.check, size: 10, color: Colors.white),
                          ),
                        )
                    ],
                  ),
                  title: Text(
                    contact.name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isDark ? zuluappWhite : zuluappBlack,
                    ),
                  ),
                  subtitle: Text(
                    contact.about,
                    style: TextStyle(color: zuluappGrey, fontSize: 13),
                  ),
                  trailing: Checkbox(
                    value: isSelected,
                    activeColor: zuluappPRIMARYcolor,
                    onChanged: (_) => _toggleContact(contact),
                  ),
                  onTap: () => _toggleContact(contact),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStepTwo(bool isDark, String title) {
    return Scaffold(
      backgroundColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
      appBar: AppBar(
        backgroundColor: isDark ? zuluappAPPBARcolorDarkMode : zuluappAPPBARcolorLightMode,
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            setState(() {
              _isStepTwo = false;
            });
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (!widget.isBroadcast) ...[
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _groupIconUrl = 'https://images.unsplash.com/photo-1581579438747-1dc8d17bbce4?w=150';
                      });
                    },
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: zuluappSECONDARYolor.withOpacity(0.2),
                      backgroundImage: _groupIconUrl != null ? NetworkImage(_groupIconUrl!) : null,
                      child: _groupIconUrl == null ? Icon(Icons.camera_alt, color: zuluappPRIMARYcolor) : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: TextField(
                    controller: _nameController,
                    style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                    decoration: InputDecoration(
                      hintText: widget.isBroadcast ? 'Provide broadcast name...' : 'Provide group subject...',
                      hintStyle: TextStyle(color: zuluappGrey.withOpacity(0.5)),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappGrey)),
                      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: zuluappPRIMARYcolor)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Provide a name and optional icon.',
              style: TextStyle(color: zuluappGrey, fontSize: 13),
            ),
            const SizedBox(height: 40),
            Text(
              'Recipients (${_selectedContacts.length})',
              style: TextStyle(fontWeight: FontWeight.bold, color: zuluappPRIMARYcolor, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _selectedContacts.length,
                itemBuilder: (context, index) {
                  final contact = _selectedContacts[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ContactAvatar(user: contact, radius: 18),
                    title: Text(
                      contact.name,
                      style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack, fontSize: 14),
                    ),
                  );
                },
              ),
            ),
            ElevatedButton(
              onPressed: _create,
              style: ElevatedButton.styleFrom(
                backgroundColor: zuluappPRIMARYcolor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Create', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            )
          ],
        ),
      ),
    );
  }
}
