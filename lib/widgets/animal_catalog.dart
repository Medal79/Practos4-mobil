import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/catalog_cubit.dart';
import '../cubit/catalog_state.dart';
import '../entities/animal.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _searchController = TextEditingController();
  int _tab = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search(String value) {
    if (value.trim().isEmpty) return;
    _searchController.text = value;
    FocusScope.of(context).unfocus();
    context.read<CatalogCubit>().search(value);
  }

  Future<void> _configureKey() async {
    final key = await showDialog<String>(
      context: context,
      builder: (_) => const _ApiKeyDialog(),
    );
    if (!mounted || key == null) return;
    context.read<CatalogCubit>().setApiKey(key);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          key.isEmpty
              ? 'Ключ удалён'
              : 'Ключ установлен. Можно искать животных.',
        ),
      ),
    );
  }

  void _openAnimal(Animal animal) {
    final cubit = context.read<CatalogCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: AnimalDetailsPage(animal: animal),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) {
        final cubit = context.read<CatalogCubit>();
        final favoritesOnly = _tab == 1;
        final animals = state.visibleAnimals(favoritesOnly: favoritesOnly);
        final sourceCount = favoritesOnly
            ? state.favorites.length
            : state.results.length;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Мир животных'),
            actions: [
              IconButton(
                tooltip: 'API-ключ',
                onPressed: _configureKey,
                icon: Icon(state.hasKey ? Icons.key : Icons.key_off),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (value) => setState(() => _tab = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.travel_explore),
                label: 'Поиск',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmark_border),
                label: 'Избранное',
              ),
            ],
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                if (!favoritesOnly && state.hasKey && state.query.isNotEmpty) {
                  await cubit.search(state.query);
                }
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            favoritesOnly
                                ? 'Твоя коллекция'
                                : 'Открой мир дикой природы',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            favoritesOnly
                                ? 'Сохранённые карточки доступны без интернета.'
                                : 'Находи виды, изучай их особенности и сохраняй интересное.',
                          ),
                          if (state.notice != null) ...[
                            const SizedBox(height: 12),
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.info_outline),
                                title: Text(state.notice!),
                                trailing: IconButton(
                                  tooltip: 'Скрыть сообщение',
                                  onPressed: cubit.clearNotice,
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ),
                          ],
                          if (!favoritesOnly) ...[
                            const SizedBox(height: 16),
                            if (!state.hasKey) ...[
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Подключи API Ninjas',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Получи API-ключ на api-ninjas.com и введи его здесь.',
                                      ),
                                      const SizedBox(height: 10),
                                      FilledButton.icon(
                                        onPressed: _configureKey,
                                        icon: const Icon(Icons.key),
                                        label: const Text('Ввести API-ключ'),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              onSubmitted: state.hasKey ? _search : null,
                              decoration: InputDecoration(
                                labelText: 'Название на английском',
                                hintText: 'Например: fox, tiger, dolphin',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: IconButton(
                                  tooltip: 'Очистить поле',
                                  onPressed: _searchController.clear,
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: state.hasKey
                                  ? () => _search(_searchController.text)
                                  : null,
                              icon: const Icon(Icons.search),
                              label: const Text('Найти животных'),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children:
                                  {
                                    'Лиса': 'fox',
                                    'Тигр': 'tiger',
                                    'Дельфин': 'dolphin',
                                    'Орёл': 'eagle',
                                  }.entries.map((entry) {
                                    return ActionChip(
                                      label: Text(entry.key),
                                      onPressed: state.hasKey
                                          ? () => _search(entry.value)
                                          : null,
                                    );
                                  }).toList(),
                            ),
                            if (state.history.isNotEmpty) ...[
                              Row(
                                children: [
                                  const Expanded(
                                    child: Text('Недавние запросы'),
                                  ),
                                  TextButton(
                                    onPressed: cubit.clearHistory,
                                    child: const Text('Очистить'),
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: 8,
                                children: state.history
                                    .map(
                                      (query) => ActionChip(
                                        avatar: const Icon(
                                          Icons.history,
                                          size: 16,
                                        ),
                                        label: Text(query),
                                        onPressed: state.hasKey
                                            ? () => _search(query)
                                            : null,
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: 8),
                            const Text(
                              'Названия и сведения от API приходят на английском языке.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: state.dietFilter,
                                  decoration: const InputDecoration(
                                    labelText: 'Питание',
                                    isDense: true,
                                  ),
                                  items:
                                      const {
                                            'Все': 'Все виды',
                                            'carnivore': 'Хищники',
                                            'herbivore': 'Травоядные',
                                            'omnivore': 'Всеядные',
                                          }.entries
                                          .map(
                                            (e) => DropdownMenuItem(
                                              value: e.key,
                                              child: Text(e.value),
                                            ),
                                          )
                                          .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      cubit.setDietFilter(value);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                tooltip: state.ascending
                                    ? 'Сортировка: от А до Я'
                                    : 'Сортировка: от Я до А',
                                onPressed: cubit.toggleSort,
                                icon: Icon(
                                  state.ascending
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (sourceCount > 0)
                            Text(
                              'Показано: ${animals.length} из $sourceCount',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          if (!favoritesOnly &&
                              state.status == SearchStatus.success)
                            Text(
                              'Запрос: ${state.query}. Количество совпадений определяется API.',
                              style: const TextStyle(fontSize: 12),
                            ),
                          if (!favoritesOnly &&
                              state.status == SearchStatus.loading)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (!favoritesOnly &&
                              state.status == SearchStatus.failure)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Column(
                                children: [
                                  const Icon(Icons.cloud_off, size: 42),
                                  const SizedBox(height: 8),
                                  Text(
                                    state.error ?? 'Ошибка запроса',
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  OutlinedButton(
                                    onPressed: () => _search(state.query),
                                    child: const Text('Повторить'),
                                  ),
                                ],
                              ),
                            ),
                          if (animals.isEmpty &&
                              (favoritesOnly ||
                                  state.status == SearchStatus.success))
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Column(
                                children: [
                                  Icon(
                                    favoritesOnly
                                        ? Icons.bookmarks_outlined
                                        : Icons.search_off,
                                    size: 44,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    sourceCount > 0
                                        ? 'По этому фильтру ничего нет. Выбери «Все виды».'
                                        : favoritesOnly
                                        ? 'Коллекция пока пустая. Сохраняй животных кнопкой закладки.'
                                        : 'Ничего не найдено. Проверь название на английском.',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          if (!favoritesOnly &&
                              state.status == SearchStatus.initial &&
                              state.hasKey)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'Введи название или выбери один из готовых запросов.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    sliver: SliverList.builder(
                      itemCount: animals.length,
                      itemBuilder: (context, index) {
                        final animal = animals[index];
                        return Card(
                          key: ValueKey(animal.id),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: const CircleAvatar(
                              child: Icon(Icons.pets),
                            ),
                            title: Text(
                              animal.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${animal.scientificName}\n${animal.locations.join(', ')}\nПитание: ${animal.diet}',
                            ),
                            isThreeLine: true,
                            onTap: () => _openAnimal(animal),
                            trailing: IconButton(
                              tooltip: state.isFavorite(animal)
                                  ? 'Убрать из избранного'
                                  : 'В избранное',
                              onPressed: () => cubit.toggleFavorite(animal),
                              icon: Icon(
                                state.isFavorite(animal)
                                    ? Icons.bookmark
                                    : Icons.bookmark_border,
                              ),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class AnimalDetailsPage extends StatelessWidget {
  const AnimalDetailsPage({super.key, required this.animal});
  final Animal animal;

  static const labels = {
    'kingdom': 'Царство',
    'phylum': 'Тип',
    'class': 'Класс',
    'order': 'Отряд',
    'family': 'Семейство',
    'genus': 'Род',
    'scientific_name': 'Научное название',
    'prey': 'Добыча',
    'habitat': 'Среда обитания',
    'diet': 'Питание',
    'lifespan': 'Продолжительность жизни',
    'weight': 'Масса',
    'height': 'Высота',
    'length': 'Длина',
    'top_speed': 'Максимальная скорость',
    'slogan': 'Интересный факт',
    'group': 'Группа',
    'color': 'Окраска',
    'skin_type': 'Покров',
    'lifestyle': 'Образ жизни',
    'name_of_young': 'Название детёныша',
    'group_behavior': 'Поведение в группе',
    'estimated_population_size': 'Численность популяции',
    'biggest_threat': 'Главная угроза',
    'most_distinctive_feature': 'Отличительная особенность',
    'gestation_period': 'Продолжительность беременности',
    'average_litter_size': 'Размер потомства',
    'common_name': 'Общее название',
    'number_of_species': 'Количество видов',
    'location': 'Распространение',
    'age_of_sexual_maturity': 'Половая зрелость',
    'age_of_weaning': 'Отлучение от молока',
  };

  Widget _section(
    BuildContext context,
    String title,
    Map<String, String> values,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (values.isEmpty) const Text('Нет данных'),
        ...values.entries.map(
          (entry) => Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labels[entry.key] ?? entry.key.replaceAll('_', ' '),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    entry.value.isEmpty ? 'Не указано' : entry.value,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CatalogCubit, CatalogState>(
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(animal.name),
          actions: [
            IconButton(
              tooltip: state.isFavorite(animal)
                  ? 'Убрать из избранного'
                  : 'В избранное',
              onPressed: () =>
                  context.read<CatalogCubit>().toggleFavorite(animal),
              icon: Icon(
                state.isFavorite(animal)
                    ? Icons.bookmark
                    : Icons.bookmark_border,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Icon(Icons.pets, size: 72, color: Color(0xFF176B51)),
              const SizedBox(height: 12),
              Text(
                animal.name,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                animal.scientificName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              _section(context, 'Где обитает', {
                'location': animal.locations.isEmpty
                    ? 'Не указано'
                    : animal.locations.join(', '),
              }),
              _section(context, 'Особенности вида', animal.characteristics),
              _section(context, 'Классификация', animal.taxonomy),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApiKeyDialog extends StatefulWidget {
  const _ApiKeyDialog();

  @override
  State<_ApiKeyDialog> createState() => _ApiKeyDialogState();
}

class _ApiKeyDialogState extends State<_ApiKeyDialog> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Подключение API Ninjas'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Скопируй API Key из личного кабинета api-ninjas.com. Ключ используется только до закрытия приложения.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            obscureText: _obscure,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'API Key',
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Показать ключ' : 'Скрыть ключ',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, ''),
          child: const Text('Удалить ключ'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _controller.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Подключить'),
        ),
      ],
    );
  }
}
