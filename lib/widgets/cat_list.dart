import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import '../interceptors/logging_interceptor.dart';

import '../services/cat_service.dart';
import 'cat_photo.dart';

class CatList extends StatefulWidget {
  const CatList({super.key});
  @override
  State<CatList> createState() => _CatListState();
}

class _CatListState extends State<CatList> {
  final _catService = GetIt.instance<CatService>();
  final _search = TextEditingController(text: 'Siberian');
  List<Map<String, dynamic>> _cats = [];
  final Map<String, Map<String, dynamic>> _favorites = {};
  bool _isLoading = false;
  bool _playfulOnly = false;
  String? _error;
  String _loadedQuery = '';

  @override
  void initState() {
    super.initState();
    if (_interceptor.token.trim().isNotEmpty) {
      _loadCats();
    } else {
      _error = 'Для поиска добавьте свой ключ через кнопку «Ключ API».';
    }
  }

  LoggingInterceptor get _interceptor =>
      GetIt.instance<Dio>().interceptors.whereType<LoggingInterceptor>().single;

  Future<void> _editApiKey() async {
    String enteredKey = '';
    final key = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ключ API Ninjas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Скопируйте свой ключ из аккаунта api-ninjas.com. Он хранится только до закрытия приложения.',
            ),
            const SizedBox(height: 12),
            TextField(
              autofocus: true,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Ваш API-ключ'),
              onChanged: (value) => enteredKey = value.trim(),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  Navigator.pop(context, value.trim());
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              if (enteredKey.isNotEmpty) Navigator.pop(context, enteredKey);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (!mounted || key == null) return;
    _interceptor.token = key;
    await _loadCats();
  }

  Future<void> _loadCats() async {
    if (_isLoading) return;
    final query = _search.text.trim();
    if (query.isEmpty) {
      setState(() => _error = 'Введите название породы на английском.');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
      _cats = [];
      _loadedQuery = query;
    });
    try {
      final cats = await _catService.fetchCats(query);
      if (!mounted) return;
      setState(() => _cats = cats);
    } on CatException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleFavorite(Map<String, dynamic> cat) {
    final name = cat['name'] as String? ?? 'Без названия';
    setState(() {
      if (_favorites.containsKey(name)) {
        _favorites.remove(name);
      } else {
        _favorites[name] = cat;
      }
    });
  }

  Widget _catTile(Map<String, dynamic> cat, {bool favoriteSection = false}) {
    final name = cat['name'] as String? ?? 'Без названия';
    final saved = _favorites.containsKey(name);
    return ExpansionTile(
      key: PageStorageKey('$favoriteSection:$name'),
      tilePadding: EdgeInsets.zero,
      title: Row(
        children: [
          Expanded(child: Text(name)),
          IconButton(
            tooltip: saved ? 'Убрать из избранного' : 'В избранное',
            onPressed: () => _toggleFavorite(cat),
            icon: Icon(
              saved ? Icons.favorite : Icons.favorite_border,
              size: 22,
            ),
          ),
        ],
      ),
      subtitle: Text('Происхождение: ${cat['origin'] ?? 'нет данных'}'),
      leading: CatPhoto(name: name),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 12, right: 12, bottom: 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Продолжительность жизни: ${cat['min_life_expectancy'] ?? '—'}–${cat['max_life_expectancy'] ?? '—'} лет\n'
              'Игривость: ${cat['playfulness'] ?? '—'} / 5\n'
              'Привязанность к семье: ${cat['family_friendly'] ?? '—'} / 5\n'
              'Линька: ${cat['shedding'] ?? '—'} / 5',
              style: const TextStyle(height: 1.7),
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 18),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFD8D6CE)),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Material(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final visible = _cats
        .where(
          (cat) => !_playfulOnly || ((cat['playfulness'] as num?) ?? 0) >= 4,
        )
        .toList();
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
          children: [
            const Text(
              'Кошачья тетрадка',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text('Породы, которые хочется узнать поближе.'),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _isLoading ? null : _editApiKey,
                icon: const Icon(Icons.key, size: 18),
                label: const Text('Ключ API'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final breed in const [
                  ['siberian', 'Сибирская'],
                  ['british_shorthair', 'Британская короткошёрстная'],
                  ['abyssinian', 'Абиссинская'],
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image.asset(
                                'assets/cats/${breed[0]}.jpg',
                                fit: BoxFit.cover,
                                semanticLabel: breed[1],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            breed[1],
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _section('1. Найти породу', [
              TextField(
                controller: _search,
                enabled: !_isLoading,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loadCats(),
                decoration: const InputDecoration(
                  labelText: 'Название на английском',
                  hintText: 'Например, Siberian',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: ['Siberian', 'British', 'Abyssinian']
                    .map(
                      (name) => ActionChip(
                        label: Text(name),
                        onPressed: _isLoading
                            ? null
                            : () {
                                _search.text = name;
                                _loadCats();
                              },
                      ),
                    )
                    .toList(),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Только игривые (4–5 из 5)'),
                subtitle: const Text('Фильтр по загруженным результатам'),
                value: _playfulOnly,
                onChanged: (value) =>
                    setState(() => _playfulOnly = value ?? false),
              ),
              FilledButton(
                onPressed: _isLoading ? null : _loadCats,
                child: Text(_isLoading ? 'Ищу…' : 'Найти'),
              ),
            ]),
            _section('2. Результаты', [
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                TextButton(
                  onPressed: _loadCats,
                  child: const Text('Повторить поиск'),
                ),
              ] else ...[
                Text('Поиск: $_loadedQuery • Показано: ${visible.length}'),
                const SizedBox(height: 8),
                if (_cats.isEmpty)
                  const Text('Ничего не найдено. Попробуйте другое название.')
                else if (visible.isEmpty)
                  const Text(
                    'По этому фильтру ничего нет. Снимите галочку выше.',
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: visible.length,
                    itemBuilder: (_, index) => _catTile(visible[index]),
                  ),
                if (_cats.length == 20)
                  const Text('API вернул первые 20 пород. Уточните название.'),
              ],
            ]),
            _section('3. Мои любимые (${_favorites.length})', [
              const Text('Сохраняются, пока приложение открыто.'),
              const SizedBox(height: 8),
              if (_favorites.isEmpty)
                const Text('Нажмите сердечко рядом с породой.')
              else
                ..._favorites.values.map(
                  (cat) => _catTile(cat, favoriteSection: true),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
