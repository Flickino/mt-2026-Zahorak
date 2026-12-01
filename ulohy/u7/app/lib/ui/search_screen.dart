import 'dart:async';

import 'package:flutter/material.dart';

import '../api/open_meteo_api.dart';
import '../model/city.dart';

/// Vyhľadanie mesta. Výber vráti mesto cez `Navigator.pop`.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.api, required this.addedIds});

  final OpenMeteoApi api;

  /// Mestá, ktoré už používateľ má – v zozname sú označené a nedajú sa
  /// pridať druhýkrát.
  final Set<int> addedIds;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  Timer? _debounce;

  List<City> _results = const [];
  bool _loading = false;
  String? _error;

  /// Každé hľadanie dostane číslo; odpoveď na staršie hľadanie (pomalšia než
  /// novšia) sa zahodí, aby neprepísala aktuálne výsledky.
  int _generation = 0;

  static const _minLength = 2;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _search);
    setState(() {}); // tlačidlo na vymazanie a nápoveda
  }

  Future<void> _search() async {
    _debounce?.cancel();
    final query = _query.text.trim();
    final generation = ++_generation;

    if (query.length < _minLength) {
      setState(() {
        _results = const [];
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await widget.api.searchCities(query);
      if (!mounted || generation != _generation) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  void _clear() {
    _query.clear();
    _search();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _query,
          autofocus: true,
          textInputAction: TextInputAction.search,
          decoration: const InputDecoration(
            hintText: 'Hľadať mesto…',
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
          onSubmitted: (_) => _search(),
        ),
        actions: [
          if (_query.text.isNotEmpty)
            IconButton(
              tooltip: 'Vymazať',
              icon: const Icon(Icons.close),
              onPressed: _clear,
            ),
        ],
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final query = _query.text.trim();

    if (_error != null) {
      return _Message(
        icon: Icons.cloud_off,
        text: _error!,
        action: FilledButton.tonal(
          onPressed: _search,
          child: const Text('Skúsiť znova'),
        ),
      );
    }
    if (query.length < _minLength) {
      return const _Message(
        icon: Icons.search,
        text: 'Napíš aspoň 2 písmená názvu mesta.',
      );
    }
    if (_results.isEmpty) {
      return _loading
          ? const SizedBox.shrink()
          : _Message(
              icon: Icons.location_off,
              text: 'Mesto „$query“ sa nenašlo.',
            );
    }

    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final city = _results[index];
        final added = widget.addedIds.contains(city.id);
        return ListTile(
          leading: const Icon(Icons.location_on_outlined),
          title: Text(city.name),
          subtitle: city.subtitle.isEmpty ? null : Text(city.subtitle),
          trailing: added
              ? const Chip(
                  avatar: Icon(Icons.check, size: 16),
                  label: Text('Pridané'),
                )
              : const Icon(Icons.add),
          enabled: !added,
          onTap: () => Navigator.pop(context, city),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});

  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: color),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
