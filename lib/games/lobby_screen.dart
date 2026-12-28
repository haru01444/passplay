import 'package:material_ui/material_ui.dart';
import '../core/models/custom_word_pack.dart';
import '../core/models/game_catalog_item.dart';
import '../core/models/player.dart';
import '../core/models/player_group.dart';
import '../core/theme/app_theme.dart';
import '../data/local_storage.dart';
import 'chameleon/chameleon_screen.dart';
import 'fake_artist/fake_artist_screen.dart';
import 'heads_up/heads_up_screen.dart';
import 'just_one/just_one_screen.dart';
import 'spyfall/spyfall_screen.dart';
import 'undercover/undercover_logic.dart';
import 'undercover/undercover_screen.dart';
import 'wavelength/wavelength_screen.dart';
import 'werewolf/werewolf_screen.dart';
import 'who_am_i/who_am_i_screen.dart';

/// Layar Lobby / Setup sebelum memulai sesi permainan PassPlay.
/// Mendukung input pemain manual, import grup/riwayat dari `shared_preferences`,
/// simpan grup baru, validasi minimal & duplikat nama, serta pengaturan game.
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({
    super.key,
    required this.game,
  });

  final GameCatalogItem game;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final TextEditingController _nameController = TextEditingController();
  final List<Player> _players = [];
  List<PlayerGroup> _savedGroups = [];
  List<String> _recentNames = [];
  List<CustomWordPack> _customPacks = [];

  int _discussionMinutes = 5;
  int _undercoverCount = 1;
  int _mrWhiteCount = 0;
  CustomWordPack? _selectedPack;

  bool _isLoading = true;
  String? _inputError;

  GameCatalogItem get _game => widget.game;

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
    final savedGroups = await LocalStorage.loadPlayerGroups();
    final recentNames = await LocalStorage.loadRecentPlayerNames();
    final savedMinutes = await LocalStorage.loadDiscussionMinutes();
    final customPacks = _game.id == 'undercover'
        ? (await LocalStorage.loadCustomPacks())
            .where((p) => p.words.isNotEmpty)
            .toList()
        : <CustomWordPack>[];

    if (!mounted) return;
    setState(() {
      _players
        ..clear()
        ..addAll(savedPlayers);
      _savedGroups = savedGroups;
      _recentNames = recentNames;
      _discussionMinutes = savedMinutes;
      _customPacks = customPacks;
      _rebalanceUndercoverRoles();
      _isLoading = false;
    });
  }

  void _rebalanceUndercoverRoles() {
    if (_game.id != 'undercover') return;
    if (_players.length < 3) {
      _undercoverCount = 1;
      _mrWhiteCount = 0;
      return;
    }
    if (!UndercoverLogic.isValidComposition(
      totalPlayers: _players.length,
      undercoverCount: _undercoverCount,
      mrWhiteCount: _mrWhiteCount,
    )) {
      _undercoverCount =
          UndercoverLogic.recommendedUndercoverCount(_players.length);
      _mrWhiteCount = UndercoverLogic.recommendedMrWhiteCount(_players.length);
    }
  }

  bool _isDuplicateName(String rawName) {
    final lower = rawName.toLowerCase();
    return _players.any((p) => p.name.toLowerCase() == lower);
  }

  void _addPlayer() {
    final raw = _nameController.text.trim();
    if (raw.isEmpty) {
      setState(() => _inputError = 'Nama pemain tidak boleh kosong.');
      return;
    }
    if (_isDuplicateName(raw)) {
      setState(() => _inputError = 'Nama "$raw" sudah ada di daftar.');
      return;
    }
    if (_players.length >= _game.maxPlayers) {
      setState(
        () => _inputError = 'Maksimal ${_game.maxPlayers} pemain untuk game ini.',
      );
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
      _rebalanceUndercoverRoles();
    });
    _persistActivePlayers();
  }

  void _addPlayerByName(String rawName) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return;
    if (_isDuplicateName(trimmed)) {
      _showSnack('Nama "$trimmed" sudah ada di daftar.');
      return;
    }
    if (_players.length >= _game.maxPlayers) {
      _showSnack('Maksimal ${_game.maxPlayers} pemain untuk game ini.');
      return;
    }
    setState(() {
      _players.add(
        Player(
          id: '${DateTime.now().microsecondsSinceEpoch}_${trimmed.hashCode}',
          name: trimmed,
        ),
      );
      _inputError = null;
      _rebalanceUndercoverRoles();
    });
    _persistActivePlayers();
  }

  void _removePlayer(Player player) {
    setState(() {
      _players.removeWhere((p) => p.id == player.id);
      _rebalanceUndercoverRoles();
    });
    _persistActivePlayers();
  }

  void _clearAllPlayers() {
    setState(() {
      _players.clear();
      _inputError = null;
      _rebalanceUndercoverRoles();
    });
    _persistActivePlayers();
  }

  Future<void> _persistActivePlayers() async {
    await LocalStorage.savePlayers(_players);
    if (_players.isNotEmpty) {
      final updatedRecent = await LocalStorage.recordRecentPlayerNames(
        _players.map((p) => p.name).toList(),
      );
      if (mounted) {
        setState(() => _recentNames = updatedRecent);
      }
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openSaveGroupDialog() async {
    if (_players.isEmpty) {
      _showSnack('Tambahkan minimal 1 pemain sebelum menyimpan grup.');
      return;
    }

    final controller = TextEditingController();
    String? errorText;

    final groupName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'SIMPAN GRUP PEMAIN',
                style: AppTheme.mono(
                  size: 15,
                  weight: FontWeight.w700,
                  color: _game.accentColor,
                  letterSpacing: 1.0,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Simpan ${_players.length} pemain aktif agar mudah di-import di sesi berikutnya.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) {
                      if (errorText != null) {
                        setDialogState(() => errorText = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'Contoh: Anak Kos, Kantor, Nongkrong',
                      errorText: errorText,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(110, 42),
                    backgroundColor: _game.accentColor,
                    foregroundColor: AppTheme.background,
                  ),
                  onPressed: () {
                    final name = controller.text.trim();
                    if (name.isEmpty) {
                      setDialogState(
                        () => errorText = 'Nama grup tidak boleh kosong.',
                      );
                      return;
                    }
                    Navigator.of(dialogCtx).pop(name);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (groupName == null || !mounted) return;

    final newGroup = PlayerGroup(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      groupName: groupName,
      players: List<Player>.of(_players),
      lastUsed: DateTime.now(),
    );

    final updated = await LocalStorage.upsertPlayerGroup(newGroup);
    if (!mounted) return;
    setState(() => _savedGroups = updated);
    _showSnack('Grup "$groupName" (${_players.length} pemain) tersimpan.');
  }

  Future<void> _importGroup(PlayerGroup group, {required bool replace}) async {
    final imported = <Player>[];
    if (!replace) {
      imported.addAll(_players);
    }

    int skippedDuplicates = 0;
    int skippedLimit = 0;
    for (final p in group.players) {
      final exists = imported.any(
        (existing) => existing.name.toLowerCase() == p.name.toLowerCase(),
      );
      if (exists) {
        skippedDuplicates++;
        continue;
      }
      if (imported.length >= _game.maxPlayers) {
        skippedLimit++;
        continue;
      }
      imported.add(p);
    }

    final updatedGroups = await LocalStorage.touchPlayerGroup(group.id);
    if (!mounted) return;
    setState(() {
      _players
        ..clear()
        ..addAll(imported);
      _savedGroups = updatedGroups;
      _inputError = null;
      _rebalanceUndercoverRoles();
    });
    await _persistActivePlayers();

    final notes = <String>[];
    if (skippedDuplicates > 0) notes.add('$skippedDuplicates duplikat dilewati');
    if (skippedLimit > 0) notes.add('$skippedLimit melewati batas');
    final suffix = notes.isEmpty ? '' : ' (${notes.join(', ')})';
    _showSnack('Grup "${group.groupName}" di-import$suffix.');
  }

  Future<void> _openImportSheet() async {
    final groups = await LocalStorage.loadPlayerGroups();
    final recent = await LocalStorage.loadRecentPlayerNames();
    if (!mounted) return;
    setState(() {
      _savedGroups = groups;
      _recentNames = recent;
    });

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final availableRecent = _recentNames
                .where((name) => !_isDuplicateName(name))
                .toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.62,
              minChildSize: 0.4,
              maxChildSize: 0.88,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            Icons.group_add_rounded,
                            color: _game.accentColor,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'IMPORT PEMAIN',
                            style: AppTheme.mono(
                              size: 15,
                              weight: FontWeight.w700,
                              color: _game.accentColor,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'GRUP TERSIMPAN (${_savedGroups.length})',
                        style: AppTheme.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppTheme.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_savedGroups.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Text(
                            'Belum ada grup tersimpan. Isi daftar pemain di Lobby lalu tekan "Simpan Grup".',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        )
                      else
                        ..._savedGroups.map(
                          (group) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          group.groupName,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _game.bgColor,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          '${group.players.length} pemain',
                                          style: AppTheme.mono(
                                            size: 10,
                                            color: _game.accentColor,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus grup',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () async {
                                          final updated = await LocalStorage
                                              .deletePlayerGroup(group.id);
                                          if (!mounted) return;
                                          setState(
                                            () => _savedGroups = updated,
                                          );
                                          setSheetState(() {});
                                          _showSnack(
                                            'Grup "${group.groupName}" dihapus.',
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    group.players.map((p) => p.name).join(', '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize:
                                                const Size(double.infinity, 38),
                                            padding: EdgeInsets.zero,
                                            textStyle: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.of(sheetCtx).pop();
                                            _importGroup(
                                              group,
                                              replace: false,
                                            );
                                          },
                                          child: const Text('Gabung'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            minimumSize:
                                                const Size(double.infinity, 38),
                                            padding: EdgeInsets.zero,
                                            backgroundColor: _game.accentColor,
                                            foregroundColor:
                                                AppTheme.background,
                                            textStyle: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.of(sheetCtx).pop();
                                            _importGroup(group, replace: true);
                                          },
                                          child: const Text('Pakai Grup'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        'RIWAYAT NAMA TERAKHIR (${availableRecent.length})',
                        style: AppTheme.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: AppTheme.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (availableRecent.isEmpty)
                        const Text(
                          'Semua riwayat nama sudah ada di daftar aktif atau belum ada riwayat.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableRecent.map((name) {
                            return ActionChip(
                              avatar: Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: _game.accentColor,
                              ),
                              label: Text(name),
                              backgroundColor: AppTheme.surfaceElevated,
                              side: const BorderSide(color: AppTheme.border),
                              onPressed: () {
                                _addPlayerByName(name);
                                setSheetState(() {});
                              },
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  bool get _canStartGame {
    if (!_game.requiresPlayers) return true;
    if (_players.length < _game.minPlayers) return false;
    if (_game.id == 'undercover') {
      return UndercoverLogic.isValidComposition(
        totalPlayers: _players.length,
        undercoverCount: _undercoverCount,
        mrWhiteCount: _mrWhiteCount,
      );
    }
    return true;
  }

  Future<void> _startGame() async {
    if (!_canStartGame) return;

    await _persistActivePlayers();
    if (_game.supportsTimer) {
      await LocalStorage.saveDiscussionMinutes(_discussionMinutes);
    }
    if (!mounted) return;

    final playersCopy = List<Player>.of(_players);
    Widget destination;
    switch (_game.id) {
      case 'undercover':
        destination = UndercoverScreen(
          players: playersCopy,
          undercoverCount: _undercoverCount,
          mrWhiteCount: _mrWhiteCount,
          discussionMinutes: _discussionMinutes,
          customPack: _selectedPack,
        );
        break;
      case 'spyfall':
        destination = SpyfallScreen(
          players: playersCopy,
          discussionMinutes: _discussionMinutes,
        );
        break;
      case 'chameleon':
        destination = ChameleonScreen(
          players: playersCopy,
          discussionMinutes: _discussionMinutes,
        );
        break;
      case 'who_am_i':
        destination = WhoAmIScreen(
          players: playersCopy,
          discussionMinutes: _discussionMinutes,
        );
        break;
      case 'just_one':
        destination = JustOneScreen(players: playersCopy);
        break;
      case 'wavelength':
        destination = WavelengthScreen(players: playersCopy);
        break;
      case 'fake_artist':
        destination = FakeArtistScreen(players: playersCopy);
        break;
      case 'heads_up':
        destination = const HeadsUpScreen();
        break;
      case 'werewolf':
        destination = WerewolfScreen(
          players: playersCopy,
          discussionMinutes: _discussionMinutes,
        );
        break;
      default:
        return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    final missingCount =
        _game.requiresPlayers ? (_game.minPlayers - _players.length) : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text('LOBBY • ${_game.title.toUpperCase()}'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      // Game Info Banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _game.accentColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: _game.bgColor,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _game.accentColor.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Icon(
                                _game.icon,
                                color: _game.accentColor,
                                size: 26,
                              ),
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
                                          _game.title,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _game.bgColor,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          _game.playerRangeLabel,
                                          style: AppTheme.mono(
                                            size: 10,
                                            color: _game.accentColor,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _game.shortDesc,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (!_game.requiresPlayers) ...[
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _game.bgColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _game.accentColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Text(
                            'Game ini tidak wajib mencatat nama pemain. Kamu bisa langsung mulai, atau tetap mengelola daftar pemain di bawah.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),

                      // Player Management Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'PEMAIN AKTIF (${_players.length}/${_game.maxPlayers})',
                            style: AppTheme.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: AppTheme.textMuted,
                              letterSpacing: 1.2,
                            ),
                          ),
                          if (_players.isNotEmpty)
                            TextButton(
                              onPressed: _clearAllPlayers,
                              style: TextButton.styleFrom(
                                foregroundColor: AppTheme.textMuted,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Hapus semua',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Manual Input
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
                                hintText: 'Ketik nama pemain...',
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
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                backgroundColor: _game.accentColor,
                                foregroundColor: AppTheme.background,
                              ),
                              child: const Icon(Icons.add_rounded),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Import & Save Group Actions
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _openImportSheet,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _savedGroups.isEmpty
                                    ? 'Import Pemain'
                                    : 'Import (${_savedGroups.length})',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _players.isEmpty ? null : _openSaveGroupDialog,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 44),
                                textStyle: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              icon: const Icon(
                                Icons.bookmark_add_outlined,
                                size: 18,
                              ),
                              label: const Text('Simpan Grup'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (_players.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Text(
                            _game.requiresPlayers
                                ? 'Tambahkan minimal ${_game.minPlayers} pemain lewat input manual atau Import Pemain.'
                                : 'Daftar pemain masih kosong.',
                            style: AppTheme.mono(
                              size: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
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

                      // Game Options Section
                      if (_game.id == 'undercover' || _game.supportsTimer) ...[
                        const SizedBox(height: 24),
                        Text(
                          'PENGATURAN SESI',
                          style: AppTheme.mono(
                            size: 12,
                            weight: FontWeight.w700,
                            color: AppTheme.textMuted,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_game.id == 'undercover') ...[
                                _buildUndercoverOptions(),
                                const SizedBox(height: 14),
                              ],
                              if (_game.id == 'spyfall' &&
                                  _players.length >= _game.minPlayers) ...[
                                Text(
                                  '${_players.length} pemain • 1 Mata-mata & ${_players.length - 1} Warga Lokal.',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                              ],
                              if (_game.supportsTimer) ...[
                                Text(
                                  _game.id == 'spyfall'
                                      ? 'Durasi Tanya-Jawab'
                                      : 'Durasi Diskusi',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _DurationSelector(
                                  selectedMinutes: _discussionMinutes,
                                  accentColor: _game.accentColor,
                                  onSelected: (m) =>
                                      setState(() => _discussionMinutes = m),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Sticky Bottom Start Button
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: const BoxDecoration(
                    color: AppTheme.surface,
                    border: Border(top: BorderSide(color: AppTheme.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (missingCount > 0) ...[
                          Text(
                            'Tambahkan $missingCount pemain lagi untuk memulai ${_game.title}.',
                            style: AppTheme.mono(
                              size: 11,
                              color: AppTheme.textMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _game.accentColor,
                            foregroundColor: AppTheme.background,
                          ),
                          onPressed: _canStartGame ? _startGame : null,
                          child: Text('Mulai ${_game.title}'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildUndercoverOptions() {
    final total = _players.length;
    final enoughPlayers = total >= 3;
    final maxSpecial = enoughPlayers ? total - 2 : 0;
    final maxImpostors = total <= 3 ? 1 : (total - 1) ~/ 2;
    final civilianCount = enoughPlayers
        ? (total - _undercoverCount - _mrWhiteCount).clamp(0, total)
        : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              _RolePill(
                label: 'WARGA',
                count: civilianCount,
                color: AppTheme.civilian,
              ),
              _RolePill(
                label: 'UNDERCOVER',
                count: enoughPlayers ? _undercoverCount : 0,
                color: AppTheme.undercover,
              ),
              _RolePill(
                label: 'MR. WHITE',
                count: enoughPlayers ? _mrWhiteCount : 0,
                color: AppTheme.mrWhite,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CounterRow(
          title: 'Jumlah Undercover',
          value: _undercoverCount,
          accentColor: AppTheme.undercover,
          onDecrement: enoughPlayers &&
                  _undercoverCount > 0 &&
                  !(_undercoverCount == 1 && _mrWhiteCount == 0)
              ? () => setState(() => _undercoverCount--)
              : null,
          onIncrement: enoughPlayers &&
                  _undercoverCount + _mrWhiteCount < maxImpostors &&
                  _undercoverCount + _mrWhiteCount < maxSpecial
              ? () => setState(() => _undercoverCount++)
              : null,
        ),
        _CounterRow(
          title: 'Jumlah Mr. White',
          subtitle: 'Tanpa kata (menebak kata warga)',
          value: _mrWhiteCount,
          accentColor: AppTheme.mrWhite,
          onDecrement: enoughPlayers &&
                  _mrWhiteCount > 0 &&
                  !(_mrWhiteCount == 1 && _undercoverCount == 0)
              ? () => setState(() => _mrWhiteCount--)
              : null,
          onIncrement: enoughPlayers &&
                  total >= 4 &&
                  _undercoverCount + _mrWhiteCount < maxImpostors &&
                  _undercoverCount + _mrWhiteCount < maxSpecial
              ? () => setState(() => _mrWhiteCount++)
              : null,
        ),
        if (_customPacks.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text(
            'Sumber Kata',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Bawaan (35)'),
                selected: _selectedPack == null,
                selectedColor: AppTheme.undercover,
                labelStyle: TextStyle(
                  color: _selectedPack == null
                      ? AppTheme.background
                      : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selectedPack = null),
              ),
              ..._customPacks.map(
                (pack) => ChoiceChip(
                  label: Text('${pack.name} (${pack.words.length})'),
                  selected: _selectedPack?.id == pack.id,
                  selectedColor: AppTheme.undercover,
                  labelStyle: TextStyle(
                    color: _selectedPack?.id == pack.id
                        ? AppTheme.background
                        : AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _selectedPack = pack),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$count',
          style: AppTheme.mono(size: 20, weight: FontWeight.w800, color: color),
        ),
        Text(
          label,
          style: AppTheme.mono(size: 10, color: AppTheme.textSecondary),
        ),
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textMuted,
                  ),
                ),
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
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: AppTheme.mono(size: 15),
          ),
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
                  color: selected
                      ? accentColor.withValues(alpha: 0.16)
                      : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? accentColor : AppTheme.border,
                  ),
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
