import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LocationSearchPicker extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onAreaSelected;
  final String labelText;

  const LocationSearchPicker({
    super.key,
    this.initialValue = 'Koramangala',
    required this.onAreaSelected,
    this.labelText = 'Assigned Coverage Location',
  });

  @override
  State<LocationSearchPicker> createState() => _LocationSearchPickerState();
}

class _LocationSearchPickerState extends State<LocationSearchPicker> {
  late TextEditingController _searchController;
  final FocusNode _focusNode = FocusNode();
  bool _showSuggestions = false;
  List<String> _filteredAreas = [];

  static const List<String> _allAreas = [
    'Koramangala 1st Block',
    'Koramangala 4th Block',
    'Koramangala 5th Block',
    'Koramangala 7th Block',
    'Indiranagar 100ft Road',
    'Indiranagar 12th Main',
    'Jayanagar 4th Block',
    'Jayanagar 9th Block',
    'Whitefield EPIP Zone',
    'Whitefield ITPL Main Road',
    'HSR Layout Sector 1',
    'HSR Layout Sector 3',
    'HSR Layout Sector 6',
    'MG Road Central',
    'Brigade Road Commercial Area',
    'Hebbal Flyover Junction',
    'Manyata Tech Park Area',
    'Yelahanka New Town',
    'Rajajinagar 1st Block',
    'BTM Layout 2nd Stage',
    'Malleshwaram 18th Cross',
    'Electronic City Phase 1',
    'Electronic City Phase 2',
    'Bellandur Outer Ring Road',
    'Marathahalli Bridge Area',
    'Sarjapur Road Wipro Gate',
    'Bannerghatta Road IIM Area',
    'Nagarbhavi 2nd Stage',
    'Vijayanagar TTMC Area',
    'Peenya Industrial Area',
    'Basavanagudi Gandhi Bazaar',
    'Kalyan Nagar HRBR Layout',
    'KR Puram Hanging Bridge',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialValue);
    _filteredAreas = List.from(_allAreas);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _filterAreas(String query) {
    widget.onAreaSelected(query);
    setState(() {
      if (query.trim().isEmpty) {
        _filteredAreas = List.from(_allAreas);
      } else {
        _filteredAreas = _allAreas
            .where((area) => area.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
      _showSuggestions = true;
    });
  }

  void _selectArea(String area) {
    _searchController.text = area;
    widget.onAreaSelected(area);
    setState(() {
      _showSuggestions = false;
    });
    _focusNode.unfocus();
  }

  void _triggerSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      widget.onAreaSelected(query);
      _filterAreas(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _focusNode,
                onChanged: _filterAreas,
                onTap: () => setState(() => _showSuggestions = true),
                style: const TextStyle(color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  labelText: widget.labelText,
                  hintText: 'Type location or address (e.g. Koramangala)...',
                  prefixIcon: const Icon(Icons.location_on, color: Color(0xFF1E3A8A)),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _filterAreas('');
                          },
                        )
                      : null,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF1E3A8A), width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _triggerSearch,
              icon: const Icon(Icons.search, size: 18, color: Colors.white),
              label: const Text('Search', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E3A8A),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        if (_showSuggestions) ...[
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1E3A8A).withValues(alpha: 0.4)),
              boxShadow: const [
                BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: Colors.grey[100],
                  child: Row(
                    children: [
                      const Icon(Icons.search_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        'Google Maps / Search Matching Addresses (${_filteredAreas.length})',
                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: _filteredAreas.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(14.0),
                          child: Text(
                            'No matching standard locations found. Custom location entry will be saved.',
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.zero,
                          itemCount: _filteredAreas.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final area = _filteredAreas[index];
                            final isSelected = area.toLowerCase() == _searchController.text.toLowerCase();

                            return ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.place,
                                color: const Color(0xFF1E3A8A),
                                size: 18,
                              ),
                              title: Text(
                                area,
                                style: GoogleFonts.inter(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF1E3A8A)
                                      : const Color(0xFF0F172A),
                                  fontSize: 13,
                                ),
                              ),
                              subtitle: const Text('Matching Address • Bengaluru', style: TextStyle(fontSize: 10, color: Colors.grey)),
                              onTap: () => _selectArea(area),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
