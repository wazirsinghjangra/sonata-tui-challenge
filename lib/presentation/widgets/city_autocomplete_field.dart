import 'package:material_ui/material_ui.dart';

/// Text field with city autocomplete.
///
/// [value] is the externally owned selection: the text is updated whenever it
/// changes (e.g. after a carousel tap or a swap). Typing an exact city name
/// (case-insensitive) or picking a suggestion selects it; any other text
/// clears the selection.
class CityAutocompleteField extends StatefulWidget {
  const CityAutocompleteField({
    super.key,
    required this.label,
    required this.icon,
    required this.cities,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final List<String> cities;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  State<CityAutocompleteField> createState() => _CityAutocompleteFieldState();
}

class _CityAutocompleteFieldState extends State<CityAutocompleteField> {
  late final TextEditingController _text;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(CityAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != null && widget.value != _matchingCity(_text.text)) {
      _setText(widget.value!);
    } else if (widget.value == null &&
        oldWidget.value != null &&
        _matchingCity(_text.text) != null) {
      _setText('');
    }
  }

  void _setText(String value) {
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  String? _matchingCity(String text) {
    final query = text.trim().toLowerCase();
    if (query.isEmpty) return null;
    for (final city in widget.cities) {
      if (city.toLowerCase() == query) return city;
    }
    return null;
  }

  Iterable<String> _options(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    if (query.isEmpty || _matchingCity(query) != null) return widget.cities;
    final startsWith = widget.cities.where((c) => c.toLowerCase().startsWith(query));
    final contains = widget.cities.where(
      (c) => !c.toLowerCase().startsWith(query) && c.toLowerCase().contains(query),
    );
    return [...startsWith, ...contains];
  }

  @override
  void dispose() {
    _text.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<String>(
      textEditingController: _text,
      focusNode: _focusNode,
      optionsBuilder: _options,
      onSelected: (city) {
        widget.onChanged(city);
        _focusNode.unfocus();
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.next,
            onChanged: (text) => widget.onChanged(_matchingCity(text)),
            onSubmitted: (_) => onSubmitted(),
            decoration: InputDecoration(
              labelText: widget.label,
              hintText: 'Search a city',
              prefixIcon: Icon(widget.icon),
              suffixIcon: value.text.isEmpty
                  ? const Icon(Icons.expand_more_rounded)
                  : IconButton(
                      tooltip: 'Clear ${widget.label.toLowerCase()}',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        controller.clear();
                        widget.onChanged(null);
                      },
                    ),
            ),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260, maxWidth: 420),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 6),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final city = options.elementAt(index);
                  final highlighted =
                      AutocompleteHighlightedOption.of(context) == index;
                  return ListTile(
                    dense: true,
                    selected: highlighted || city == widget.value,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(city),
                    onTap: () => onSelected(city),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
