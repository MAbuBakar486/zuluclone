import 'package:flutter/material.dart';
import '../models/country_model.dart';
import '../app_constants.dart';

class CountryPickerSheet extends StatefulWidget {
  final ValueChanged<CountryModel> onSelected;

  const CountryPickerSheet({super.key, required this.onSelected});

  @override
  State<CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<CountryPickerSheet> {
  String _searchQuery = '';
  late List<CountryModel> _filteredCountries;

  @override
  void initState() {
    super.initState();
    _filteredCountries = CountryModel.allCountries;
  }

  void _filterCountries(String query) {
    setState(() {
      _searchQuery = query;
      _filteredCountries = CountryModel.allCountries
          .where((country) =>
              country.name.toLowerCase().contains(query.toLowerCase()) ||
              country.dialCode.contains(query) ||
              country.isoCode.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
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
              onChanged: _filterCountries,
              style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle: TextStyle(color: zuluappGrey),
                prefixIcon: Icon(Icons.search, color: zuluappGrey),
                filled: true,
                fillColor: isDark ? zuluappBACKGROUNDcolorDarkMode : zuluappBACKGROUNDcolorLightMode,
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
              itemCount: _filteredCountries.length,
              itemBuilder: (context, index) {
                final country = _filteredCountries[index];
                return ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.asset(
                      country.flagAsset,
                      width: 32,
                      height: 24,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Icon(Icons.flag, color: zuluappGrey),
                    ),
                  ),
                  title: Text(
                    country.name,
                    style: TextStyle(color: isDark ? zuluappWhite : zuluappBlack),
                  ),
                  trailing: Text(
                    country.dialCode,
                    style: TextStyle(
                      color: zuluappGrey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onTap: () {
                    widget.onSelected(country);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
