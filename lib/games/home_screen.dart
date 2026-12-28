import 'package:material_ui/material_ui.dart';
import '../core/models/custom_word_pack.dart';
import '../core/models/player.dart';
import '../core/theme/app_theme.dart';
import '../data/local_storage.dart';
import 'chameleon/chameleon_screen.dart';
import 'fake_artist/fake_artist_screen.dart';
import 'heads_up/heads_up_screen.dart';
import 'just_one/just_one_screen.dart';
import 'scoreboard_screen.dart';
import 'spyfall/spyfall_screen.dart';
import 'undercover/custom_packs_screen.dart';
import 'undercover/undercover_logic.dart';
import 'undercover/undercover_screen.dart';
import 'wavelength/wavelength_screen.dart';
import 'werewolf/werewolf_screen.dart';
import 'who_am_i/who_am_i_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final List<Player> _players = [];
  int _discussionMinutes = 5;
  bool _isLoading = true;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final savedPlayers = await LocalStorage.loadPlayers();
    final savedMinutes = await LocalStorage.loadDiscussionMinutes();
    if (!mounted) return;
    setState(() {
      _players
        ..clear()
        ..addAll(savedPlayers);
      _discussionMinutes = savedMinutes;
      _isLoading = false;
    });
  }

  void _addPlayer() {
    final raw = _nameController.text.trim();
    if (raw.isEmpty) {
      setState(() => _inputError = 'Nama pemain tidak boleh kosong.');
      return;
    }
    final isDuplicate =
        _players.any((p) => p.name.toLowerCase() == raw.toLowerCase());
    if (isDuplicate) {
      setState(() => _inputError = 'Nama "$raw" sudah ada di daftar.');
      return;
    }
    if (_players.length >= 16) {
      setState(() => _inputError = 'Maksimal 16 pemain per sesi.');
      return;
    }

    final newPlayer = Player(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: raw,
    );
    setState(() {
      _players.add(newPlayer);
      _inputError = null;
      _nameController.clear();
    });
    LocalStorage.savePlayers(_players);
  }

  void _removePlayer(Player player) {
    setState(() => _players.removeWhere((p) => p.id == player.id));
    LocalStorage.savePlayers(_players);
  }

  void _clearAllPlayers() {
    setState(() {
      _players.clear();
      _inputError = null;
    });
    LocalStorage.savePlayers(_players);
  }

  bool _ensureMinPlayers(int minPlayers, String gameName) {
    if (_players.length < minPlayers) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$gameName membutuhkan minimal $minPlayers pemain.',
          ),
        ),
      );
      return false;
    }
    return true;
  }

  void _launchWithPlayers(int minPlayers, String name, Widget Function() builder) {
    if (!_ensureMinPlayers(minPlayers, name)) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => builder()));
  }

  Future<void> _openUndercoverSetup() async {
    if (!_ensureMinPlayers(3, 'Undercover')) return;
    final customPacks = (await LocalStorage.loadCustomPacks())
        .where((p) => p.words.isNotEmpty)
        .toList();
    if (!mounted) return;

    int undercoverCount =
        UndercoverLogic.recommendedUndercoverCount(_players.length);
    int mrWhiteCount =
        UndercoverLogic.recommendedMrWhiteCount(_players.length);
    int minutes = _discussionMinutes;
    CustomWordPack? selectedPack;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final maxSpecial = _players.length - 2;
            final maxImpostors =
                _players.length <= 3 ? 1 : (_players.length - 1) ~/ 2;
            final civilianCount =
                _players.length - undercoverCount - mrWhiteCount;
            final isValid = UndercoverLogic.isValidComposition(
              totalPlayers: _players.length,
              undercoverCount: undercoverCount,
              mrWhiteCount: mrWhiteCount,
            );

            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SETUP UNDERCOVER',
                    style: AppTheme.mono(
                      size: 16,
                      weight: FontWeight.w700,
                      color: AppTheme.undercover,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _RolePill(label: 'WARGA', count: civilianCount, color: AppTheme.civilian),
                        _RolePill(label: 'UNDERCOVER', count: undercoverCount, color: AppTheme.undercover),
                        _RolePill(label: 'MR. WHITE', count: mrWhiteCount, color: AppTheme.mrWhite),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _CounterRow(
                    title: 'Jumlah Undercover',
                    value: undercoverCount,
                    accentColor: AppTheme.undercover,
                    onDecrement: undercoverCount > 0 && !(undercoverCount == 1 && mrWhiteCount == 0)
                        ? () => setModalState(() => undercoverCount--)
                        : null,
                    onIncrement: (undercoverCount + mrWhiteCount < maxImpostors &&
                            undercoverCount + mrWhiteCount < maxSpecial)
                        ? () => setModalState(() => undercoverCount++)
                        : null,
                  ),
                  _CounterRow(
                    title: 'Jumlah Mr. White',
                    subtitle: 'Tanpa kata (menebak kata warga)',
                    value: mrWhiteCount,
                    accentColor: AppTheme.mrWhite,
                    onDecrement: mrWhiteCount > 0 && !(mrWhiteCount == 1 && undercoverCount == 0)
                        ? () => setModalState(() => mrWhiteCount--)
                        : null,
                    onIncrement: (undercoverCount + mrWhiteCount < maxImpostors &&
                            _players.length >= 4 &&
                            undercoverCount + mrWhiteCount < maxSpecial)
                        ? () => setModalState(() => mrWhiteCount++)
                        : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Durasi Diskusi', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _DurationSelector(
                    selectedMinutes: minutes,
                    accentColor: AppTheme.undercover,
                    onSelected: (m) => setModalState(() => minutes = m),
                  ),
                  if (customPacks.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('Sumber Kata', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Bawaan (35)'),
                          selected: selectedPack == null,
                          selectedColor: AppTheme.undercover,
                          labelStyle: TextStyle(
                            color: selectedPack == null ? AppTheme.background : AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setModalState(() => selectedPack = null),
                        ),
                        ...customPacks.map(
                          (pack) => ChoiceChip(
                            label: Text('${pack.name} (${pack.words.length})'),
                            selected: selectedPack?.id == pack.id,
                            selectedColor: AppTheme.undercover,
                            labelStyle: TextStyle(
                              color: selectedPack?.id == pack.id ? AppTheme.background : AppTheme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) => setModalState(() => selectedPack = pack),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.undercover,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: isValid
                        ? () {
                            Navigator.of(ctx).pop();
                            setState(() => _discussionMinutes = minutes);
                            LocalStorage.saveDiscussionMinutes(minutes);
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => UndercoverScreen(
                                  players: List.of(_players),
                                  undercoverCount: undercoverCount,
                                  mrWhiteCount: mrWhiteCount,
                                  discussionMinutes: minutes,
                                  customPack: selectedPack,
                                ),
                              ),
                            );
                          }
                        : null,
                    child: const Text('Mulai Undercover'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openSpyfallSetup() async {
    if (!_ensureMinPlayers(3, 'Spyfall')) return;
    int minutes = _discussionMinutes;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SETUP SPYFALL',
                    style: AppTheme.mono(size: 16, weight: FontWeight.w700, color: AppTheme.spy),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_players.length} pemain • 1 Mata-mata & ${_players.length - 1} Warga Lokal.',
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 18),
                  const Text('Durasi Tanya-Jawab', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  _DurationSelector(
                    selectedMinutes: minutes,
                    accentColor: AppTheme.spy,
                    onSelected: (m) => setModalState(() => minutes = m),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.spy,
                      foregroundColor: AppTheme.background,
                    ),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      setState(() => _discussionMinutes = minutes);
                      LocalStorage.saveDiscussionMinutes(minutes);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => SpyfallScreen(
                            players: List.of(_players),
                            discussionMinutes: minutes,
                          ),
                        ),
                      );
                    },
                    child: const Text('Mulai Spyfall'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.civilianBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppTheme.civilian.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.casino_rounded,
                                  color: AppTheme.civilian,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'PASSPLAY',
                                      style: AppTheme.mono(
                                        size: 22,
                                        weight: FontWeight.w800,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    const Text(
                                      '9 game offline • pass-and-play',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Paket kata kustom',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const CustomPacksScreen(),
                                  ),
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppTheme.surface,
                                  side: const BorderSide(color: AppTheme.border),
                                ),
                                icon: const Icon(
                                  Icons.collections_bookmark_rounded,
                                  color: AppTheme.undercover,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Papan skor sesi',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ScoreboardScreen(
                                      players: List.of(_players),
                                    ),
                                  ),
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: AppTheme.surface,
                                  side: const BorderSide(color: AppTheme.border),
                                ),
                                icon: const Icon(
                                  Icons.leaderboard_rounded,
                                  color: AppTheme.spy,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // Player Management (Top so quick to edit before picking any game)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'DAFTAR PEMAIN (${_players.length})',
                                style: AppTheme.mono(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: AppTheme.textMuted,
                                  letterSpacing: 1.3,
                                ),
                              ),
                              if (_players.isNotEmpty)
                                TextButton(
                                  onPressed: _clearAllPlayers,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.textMuted,
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text('Hapus semua', style: TextStyle(fontSize: 12)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _nameController,
                                  textCapitalization: TextCapitalization.words,
                                  onSubmitted: (_) => _addPlayer(),
                                  onChanged: (_) {
                                    if (_inputError != null) {
                                      setState(() => _inputError = null);
                                    }
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Tambah nama pemain...',
                                    errorText: _inputError,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  onPressed: _addPlayer,
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(54, 50),
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                  ),
                                  child: const Icon(Icons.add_rounded),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_players.isEmpty)
                            Text(
                              'Tambahkan minimal 3 pemain (4 untuk Werewolf). Tersimpan otomatis di HP.',
                              style: AppTheme.mono(size: 11, color: AppTheme.textMuted),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _players
                                  .map(
                                    (p) => Chip(
                                      label: Text(p.name),
                                      backgroundColor: AppTheme.surface,
                                      side: const BorderSide(color: AppTheme.border),
                                      deleteIconColor: AppTheme.textMuted,
                                      onDeleted: () => _removePlayer(p),
                                    ),
                                  )
                                  .toList(),
                            ),

                          const SizedBox(height: 24),
                          _SectionHeader('FASE 1 • MVP INTI'),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Undercover',
                            subtitle: 'Temukan penyusup dari petunjuk kata rahasia (+ Mr. White).',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.undercover,
                            bgColor: AppTheme.undercoverBg,
                            icon: Icons.visibility_off_rounded,
                            onTap: _openUndercoverSetup,
                          ),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Spyfall',
                            subtitle: 'Tanya jawab untuk menangkap Mata-mata sebelum tebak lokasi.',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.spy,
                            bgColor: AppTheme.spyBg,
                            icon: Icons.location_searching_rounded,
                            onTap: _openSpyfallSetup,
                          ),

                          const SizedBox(height: 22),
                          _SectionHeader('FASE 2 • PLUG & PLAY'),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Chameleon',
                            subtitle: 'Grid 4×4 koordinat rahasia. Tangkap Chameleon sebelum tebak kata.',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.spy,
                            bgColor: AppTheme.spyBg,
                            icon: Icons.grid_view_rounded,
                            onTap: () => _launchWithPlayers(
                              3,
                              'Chameleon',
                              () => ChameleonScreen(
                                players: List.of(_players),
                                discussionMinutes: _discussionMinutes,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Who Am I',
                            subtitle: 'Lihat karakter semua teman kecuali dirimu sendiri.',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.civilian,
                            bgColor: AppTheme.civilianBg,
                            icon: Icons.person_search_rounded,
                            onTap: () => _launchWithPlayers(
                              3,
                              'Who Am I',
                              () => WhoAmIScreen(
                                players: List.of(_players),
                                discussionMinutes: _discussionMinutes,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Just One',
                            subtitle: 'Co-op! Tulis 1 kata petunjuk; petunjuk kembar dihapus otomatis.',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.success,
                            bgColor: const Color(0xFF0E291A),
                            icon: Icons.lightbulb_outline_rounded,
                            onTap: () => _launchWithPlayers(
                              3,
                              'Just One',
                              () => JustOneScreen(players: List.of(_players)),
                            ),
                          ),

                          const SizedBox(height: 22),
                          _SectionHeader('FASE 3 • UI INTERAKTIF'),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Wavelength',
                            subtitle: 'Geser jarum spektrum 0–100 berdasarkan petunjuk Psychic.',
                            playerRange: '2–16 pemain',
                            accentColor: AppTheme.civilian,
                            bgColor: AppTheme.civilianBg,
                            icon: Icons.tune_rounded,
                            onTap: () => _launchWithPlayers(
                              2,
                              'Wavelength',
                              () => WavelengthScreen(players: List.of(_players)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Fake Artist',
                            subtitle: 'Kanvas bersama: gambar 1 garis per giliran, temukan yang palsu.',
                            playerRange: '3–16 pemain',
                            accentColor: AppTheme.spy,
                            bgColor: AppTheme.spyBg,
                            icon: Icons.brush_rounded,
                            onTap: () => _launchWithPlayers(
                              3,
                              'Fake Artist',
                              () => FakeArtistScreen(players: List.of(_players)),
                            ),
                          ),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Heads Up! / Tebak Gaya',
                            subtitle: 'Sensor miring HP di dahi (Benar / Pass) + tombol layar.',
                            playerRange: '2+ pemain',
                            accentColor: AppTheme.success,
                            bgColor: const Color(0xFF0E291A),
                            icon: Icons.screen_rotation_rounded,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const HeadsUpScreen(),
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),
                          _SectionHeader('FASE 4 • KOMPLEKS'),
                          const SizedBox(height: 10),
                          _GameCard(
                            title: 'Werewolf / Mafia',
                            subtitle: 'Fase Malam → Pagi → Diskusi → Voting + opsi suara TTS.',
                            playerRange: '4–16 pemain',
                            accentColor: AppTheme.undercover,
                            bgColor: AppTheme.undercoverBg,
                            icon: Icons.nights_stay_rounded,
                            onTap: () => _launchWithPlayers(
                              4,
                              'Werewolf',
                              () => WerewolfScreen(
                                players: List.of(_players),
                                discussionMinutes: _discussionMinutes,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTheme.mono(
        size: 11,
        weight: FontWeight.w700,
        color: AppTheme.textMuted,
        letterSpacing: 1.4,
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.title,
    required this.subtitle,
    required this.playerRange,
    required this.accentColor,
    required this.bgColor,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String playerRange;
  final Color accentColor;
  final Color bgColor;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accentColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: accentColor.withValues(alpha: 0.4)),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            playerRange,
                            style: AppTheme.mono(size: 10, color: accentColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.label, required this.count, required this.color});
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('$count', style: AppTheme.mono(size: 20, weight: FontWeight.w800, color: color)),
        Text(label, style: AppTheme.mono(size: 10, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.title,
    this.subtitle,
    required this.value,
    required this.accentColor,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String title;
  final String? subtitle;
  final int value;
  final Color accentColor;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              if (subtitle != null)
                Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
            ],
          ),
        ),
        IconButton(
          onPressed: onDecrement,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          color: onDecrement != null ? accentColor : AppTheme.textMuted,
        ),
        SizedBox(
          width: 24,
          child: Text('$value', textAlign: TextAlign.center, style: AppTheme.mono(size: 15)),
        ),
        IconButton(
          onPressed: onIncrement,
          icon: const Icon(Icons.add_circle_outline_rounded),
          color: onIncrement != null ? accentColor : AppTheme.textMuted,
        ),
      ],
    );
  }
}

class _DurationSelector extends StatelessWidget {
  const _DurationSelector({
    required this.selectedMinutes,
    required this.accentColor,
    required this.onSelected,
  });

  final int selectedMinutes;
  final Color accentColor;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [3, 5, 7].map((m) {
        final selected = m == selectedMinutes;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: m == 7 ? 0 : 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onSelected(m),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? accentColor.withValues(alpha: 0.16) : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: selected ? accentColor : AppTheme.border),
                ),
                child: Text(
                  '$m mnt',
                  style: AppTheme.mono(
                    size: 13,
                    color: selected ? accentColor : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
