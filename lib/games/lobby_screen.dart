import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/models/custom_word_pack.dart';
import '../core/models/game_catalog_item.dart';
import '../core/models/player.dart';
import '../core/models/player_group.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_shapes.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/audio_service.dart';
import '../core/widgets/pp_button.dart';
import '../core/widgets/pp_panel.dart';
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

/// PASSPLAY V2.1 Lobby Screen (2-Step Flow):
/// - Langkah 1: Meja Pemain (2-column chamfered roster grid + Add/Edit modal).
/// - Langkah 2: Aturan Sesi (visual role bar, role cards +/-, discussion timer).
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
  final math.Random _rng = math.Random();
  final List<Player> _players = [];
  List<PlayerGroup> _savedGroups = [];
  List<String> _recentNames = [];
  List<CustomWordPack> _customPacks = [];

  int _step = 0; // 0 = Meja Pemain, 1 = Aturan Sesi
  int _discussionMinutes = 5;
  int _undercoverCount = 1;
  int _mrWhiteCount = 0;
  CustomWordPack? _selectedPack;

  bool _isLoading = true;

  GameCatalogItem get _game => widget.game;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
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

  bool _isDuplicateName(String rawName, {String? excludePlayerId}) {
    final lower = rawName.toLowerCase();
    return _players.any(
      (p) => p.id != excludePlayerId && p.name.toLowerCase() == lower,
    );
  }

  void _addPlayerByName(String rawName, {String? avatarId}) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return;
    if (_isDuplicateName(trimmed)) {
      _showSnack('Nama "$trimmed" sudah ada di meja.');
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
          avatarId: avatarId ??
              PlayerAvatar.all[_rng.nextInt(PlayerAvatar.all.length)].key,
        ),
      );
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
      SnackBar(
        backgroundColor: AppColors.surfaceBlue,
        content: Text(
          message,
          style: AppTextStyles.body(color: AppColors.warmCream, fontSize: 13),
        ),
        behavior: SnackBarBehavior.floating,
        shape: const ChamferedShapeBorder(
          chamfer: AppShapes.utilityChamfer,
          side: BorderSide(color: AppColors.surfaceEdge),
        ),
      ),
    );
  }

  // --- Add / Edit Player Modal ---

  Future<void> _openPlayerModal({Player? existing}) async {
    final isEdit = existing != null;
    if (!isEdit && _players.length >= _game.maxPlayers) {
      _showSnack('Meja penuh! Maksimal ${_game.maxPlayers} pemain.');
      return;
    }

    final controller = TextEditingController(text: existing?.name ?? '');
    // Null means "ACAK" (random) — default when adding a new player.
    String? selectedAvatar = existing?.avatarId;
    String? errorText;

    String resolveAvatarId(String? chosen) =>
        chosen ?? PlayerAvatar.all[_rng.nextInt(PlayerAvatar.all.length)].key;

    final result = await showDialog<_PlayerModalResult>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: const ChamferedShapeBorder(chamfer: 18),
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: CustomPaint(
                painter: const _ModalFramePainter(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isEdit ? 'EDIT PEMAIN' : 'TAMBAH PEMAIN',
                                style: AppTextStyles.sectionHeading(
                                  color: AppColors.warmCream,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            _LobbyIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Tutup',
                              size: 36,
                              onTap: () => Navigator.of(dialogCtx).pop(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Full-width golden-framed selected character preview
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              width: double.infinity,
                              height: 140,
                              padding: const EdgeInsets.all(4.5),
                                decoration: const ShapeDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFFFDF7A),
                                      AppColors.actionGold,
                                      AppColors.goldDepth,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: ChamferedShapeBorder(
                                    chamfer: 14,
                                    side: BorderSide(
                                      color: Color(0xFFFFF3B8),
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                                child: ClipPath(
                                  clipper: const ChamferedClipper(chamfer: 10),
                                  child: CustomPaint(
                                    painter: const _PlayerPortraitBgPainter(),
                                    child: selectedAvatar == null
                                        ? Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Text(
                                                '?',
                                                style: TextStyle(
                                                  fontSize: 44,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.actionGold,
                                                  height: 1.0,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'ACAK',
                                                style: AppTextStyles.metadata(
                                                  color: AppColors.warmCream,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                ).copyWith(letterSpacing: 1.0),
                                              ),
                                            ],
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              6,
                                              6,
                                              6,
                                              0,
                                            ),
                                            child: Image.asset(
                                              PlayerAvatar.assetFor(
                                                selectedAvatar,
                                              ),
                                              fit: BoxFit.contain,
                                              alignment: Alignment.bottomCenter,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                selectedAvatar == null
                                    ? 'KARAKTER ACAK'
                                    : 'KARAKTER TERPILIH',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.metadata(
                                  color: AppColors.mutedBlue,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ).copyWith(letterSpacing: 0.9),
                              ),
                            ],
                          ),
                        const SizedBox(height: 14),

                        Text(
                          'NAMA PEMAIN',
                          style: AppTextStyles.metadata(
                            color: AppColors.mutedBlue,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ).copyWith(letterSpacing: 0.8),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: controller,
                          autofocus: true,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          style: AppTextStyles.body(
                            color: AppColors.warmCream,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          cursorColor: AppColors.brandCyan,
                          onChanged: (_) {
                            if (errorText != null) {
                              setModalState(() => errorText = null);
                            }
                          },
                          onSubmitted: (_) {
                            final raw = controller.text.trim();
                            if (raw.isEmpty) {
                              setModalState(
                                () => errorText = 'Nama pemain wajib diisi.',
                              );
                              return;
                            }
                            if (_isDuplicateName(
                              raw,
                              excludePlayerId: existing?.id,
                            )) {
                              setModalState(
                                () => errorText = 'Nama "$raw" sudah ada.',
                              );
                              return;
                            }
                            Navigator.of(dialogCtx).pop(
                              _PlayerModalResult.save(
                                raw,
                                resolveAvatarId(selectedAvatar),
                              ),
                            );
                          },
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppColors.deepNavy,
                            hintText: 'Contoh: Andi, Budi, Sari',
                            hintStyle: AppTextStyles.body(
                              color: AppColors.mutedBlue.withValues(alpha: 0.6),
                            ),
                            errorText: errorText,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                              borderSide: BorderSide(color: AppColors.brandCyan, width: 1.5),
                            ),
                            enabledBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                              borderSide: BorderSide(color: AppColors.brandCyan, width: 1.5),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                              borderSide: BorderSide(color: AppColors.brandCyan, width: 2.0),
                            ),
                            errorBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                              borderSide: BorderSide(color: AppColors.brandOrange, width: 1.6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'PILIH KARAKTER',
                          style: AppTextStyles.metadata(
                            color: AppColors.mutedBlue,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ).copyWith(letterSpacing: 0.8),
                        ),
                        const SizedBox(height: 10),
                        // 3x2 grid: 5 characters + 1 "? ACAK" tile
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: PlayerAvatar.all.length + 1,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.28,
                          ),
                          itemBuilder: (_, idx) {
                            final isRandomTile = idx == PlayerAvatar.all.length;
                            final selected = isRandomTile
                                ? selectedAvatar == null
                                : PlayerAvatar.all[idx].key == selectedAvatar;

                            return GestureDetector(
                              onTap: () {
                                AudioService.instance.playTap();
                                setModalState(() {
                                  selectedAvatar = isRandomTile
                                      ? null
                                      : PlayerAvatar.all[idx].key;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                                decoration: ShapeDecoration(
                                  color: selected
                                      ? AppColors.surfaceBlueLight
                                      : AppColors.deepNavy,
                                  shape: ChamferedShapeBorder(
                                    chamfer: 9,
                                    side: BorderSide(
                                      color: selected
                                          ? AppColors.actionGold
                                          : AppColors.surfaceEdge,
                                      width: selected ? 2.4 : 1.2,
                                    ),
                                  ),
                                ),
                                child: isRandomTile
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Text(
                                            '?',
                                            style: TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.actionGold,
                                              height: 1.0,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            'ACAK',
                                            style: AppTextStyles.metadata(
                                              color: AppColors.warmCream,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ).copyWith(letterSpacing: 0.7),
                                          ),
                                        ],
                                      )
                                    : Image.asset(
                                        PlayerAvatar.all[idx].value,
                                        fit: BoxFit.contain,
                                        alignment: Alignment.bottomCenter,
                                      ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: PpButton(
                                label: isEdit ? 'Hapus' : 'Batal',
                                leadingIcon: isEdit
                                    ? Icons.delete_outline_rounded
                                    : null,
                                variant: PpButtonVariant.secondary,
                                height: 48,
                                secondaryFill: isEdit
                                    ? const Color(0xFF5A2525)
                                    : AppColors.deepNavy,
                                secondaryBorder: isEdit
                                    ? AppColors.brandOrange
                                    : AppColors.surfaceEdge,
                                onPressed: () {
                                  if (isEdit) {
                                    Navigator.of(dialogCtx)
                                        .pop(const _PlayerModalResult.delete());
                                  } else {
                                    Navigator.of(dialogCtx).pop();
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 6,
                              child: PpButton(
                                label: 'SIMPAN',
                                variant: PpButtonVariant.primary,
                                height: 48,
                                onPressed: () {
                                  final raw = controller.text.trim();
                                  if (raw.isEmpty) {
                                    setModalState(
                                      () => errorText =
                                          'Nama pemain wajib diisi.',
                                    );
                                    return;
                                  }
                                  if (_isDuplicateName(
                                    raw,
                                    excludePlayerId: existing?.id,
                                  )) {
                                    setModalState(
                                      () => errorText =
                                          'Nama "$raw" sudah ada di meja.',
                                    );
                                    return;
                                  }
                                  Navigator.of(dialogCtx).pop(
                                    _PlayerModalResult.save(
                                      raw,
                                      resolveAvatarId(selectedAvatar),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(
      const Duration(milliseconds: 350),
      controller.dispose,
    );
    if (result == null || !mounted) return;

    if (result.isDelete && existing != null) {
      _removePlayer(existing);
      return;
    }

    final savedName = result.name;
    final savedAvatar = result.avatarId;
    if (savedName == null || savedAvatar == null) return;

    if (isEdit) {
      setState(() {
        final idx = _players.indexWhere((p) => p.id == existing.id);
        if (idx != -1) {
          _players[idx] = existing.copyWith(
            name: savedName,
            avatarId: savedAvatar,
          );
        }
      });
      await _persistActivePlayers();
    } else {
      _addPlayerByName(savedName, avatarId: savedAvatar);
    }
  }

  // --- Save Group & Import Sheets (Preserved Logic, V2.1 Styling) ---

  Future<void> _openSaveGroupDialog() async {
    if (_players.isEmpty) {
      _showSnack('Tambahkan minimal 1 pemain sebelum menyimpan grup.');
      return;
    }

    final controller = TextEditingController();
    String? errorText;

    final groupName = await showDialog<String>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: const ChamferedShapeBorder(chamfer: 18),
              insetPadding: const EdgeInsets.symmetric(horizontal: 22),
              child: PpPanel(
                level: PpSurfaceLevel.primary,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'SIMPAN GRUP PEMAIN',
                      style: AppTextStyles.sectionHeading(
                        color: AppColors.actionGold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Simpan ${_players.length} pemain aktif agar mudah di-import di sesi berikutnya.',
                      style: AppTextStyles.body(
                        color: AppColors.mutedBlue,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      style: AppTextStyles.body(color: AppColors.warmCream),
                      onChanged: (_) {
                        if (errorText != null) {
                          setDialogState(() => errorText = null);
                        }
                      },
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.deepNavy,
                        hintText: 'Contoh: Anak Kos, Kantor, Nongkrong',
                        hintStyle: AppTextStyles.body(
                          color: AppColors.mutedBlue.withValues(alpha: 0.6),
                        ),
                        errorText: errorText,
                        enabledBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                          borderSide: BorderSide(color: AppColors.brandCyan),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(10)),
                          borderSide:
                              BorderSide(color: AppColors.brandCyan, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: PpButton(
                            label: 'Batal',
                            variant: PpButtonVariant.secondary,
                            onPressed: () => Navigator.of(dialogCtx).pop(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PpButton(
                            label: 'SIMPAN',
                            variant: PpButtonVariant.primary,
                            onPressed: () {
                              final name = controller.text.trim();
                              if (name.isEmpty) {
                                setDialogState(
                                  () => errorText = 'Nama grup wajib diisi.',
                                );
                                return;
                              }
                              Navigator.of(dialogCtx).pop(name);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    Future<void>.delayed(
      const Duration(milliseconds: 350),
      controller.dispose,
    );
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
      backgroundColor: AppColors.surfaceBlue,
      shape: const ChamferedShapeBorder(
        chamfer: AppShapes.panelChamfer,
        side: BorderSide(color: AppColors.surfaceEdge, width: 1.4),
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
                          width: 42,
                          height: 4,
                          color: AppColors.surfaceEdge,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.group_add_rounded,
                            color: AppColors.actionGold,
                            size: 21,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'IMPORT PEMAIN',
                            style: AppTextStyles.sectionHeading(
                              color: AppColors.warmCream,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'GRUP TERSIMPAN (${_savedGroups.length})',
                        style: AppTextStyles.metadata(
                          color: AppColors.mutedBlue,
                          fontWeight: FontWeight.w700,
                        ).copyWith(letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 10),
                      if (_savedGroups.isEmpty)
                        PpPanel(
                          level: PpSurfaceLevel.secondary,
                          child: Text(
                            'Belum ada grup tersimpan. Isi daftar pemain di Meja lalu tekan "Simpan Grup".',
                            style: AppTextStyles.body(
                              color: AppColors.mutedBlue,
                              fontSize: 12.5,
                            ),
                          ),
                        )
                      else
                        ..._savedGroups.map(
                          (group) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: const ShapeDecoration(
                                color: AppColors.deepNavy,
                                shape: ChamferedShapeBorder(
                                  chamfer: 10,
                                  side: BorderSide(color: AppColors.surfaceEdge),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          group.groupName,
                                          style: AppTextStyles.body(
                                            color: AppColors.warmCream,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${group.players.length} org',
                                        style: AppTextStyles.metadata(
                                          color: AppColors.actionGold,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus grup',
                                        onPressed: () async {
                                          final updated = await LocalStorage
                                              .deletePlayerGroup(group.id);
                                          if (!mounted) return;
                                          setState(
                                            () => _savedGroups = updated,
                                          );
                                          setSheetState(() {});
                                        },
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: AppColors.mutedBlue,
                                          size: 19,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    group.players.map((p) => p.name).join(', '),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.metadata(
                                      color: AppColors.mutedBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: PpButton(
                                          label: 'Ganti Semua',
                                          variant: PpButtonVariant.primary,
                                          compact: true,
                                          height: 48,
                                          onPressed: () async {
                                            Navigator.of(sheetCtx).pop();
                                            await _importGroup(
                                              group,
                                              replace: true,
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: PpButton(
                                          label: 'Tambahkan',
                                          variant: PpButtonVariant.secondary,
                                          compact: true,
                                          height: 48,
                                          onPressed: () async {
                                            Navigator.of(sheetCtx).pop();
                                            await _importGroup(
                                              group,
                                              replace: false,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        'RIWAYAT NAMA PEMAIN',
                        style: AppTextStyles.metadata(
                          color: AppColors.mutedBlue,
                          fontWeight: FontWeight.w700,
                        ).copyWith(letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 10),
                      if (availableRecent.isEmpty)
                        Text(
                          'Semua riwayat nama sudah ada di meja atau belum ada riwayat.',
                          style: AppTextStyles.metadata(
                            color: AppColors.mutedBlue,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: availableRecent.map((name) {
                            return ActionChip(
                              backgroundColor: AppColors.deepNavy,
                              side: const BorderSide(
                                color: AppColors.surfaceEdge,
                              ),
                              avatar: const Icon(
                                Icons.add_rounded,
                                size: 16,
                                color: AppColors.actionGold,
                              ),
                              label: Text(
                                name,
                                style: AppTextStyles.body(
                                  color: AppColors.warmCream,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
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

  void _showLobbyOptionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceBlue,
      shape: const ChamferedShapeBorder(
        chamfer: AppShapes.panelChamfer,
        side: BorderSide(color: AppColors.surfaceEdge, width: 1.4),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'PENGATURAN LOBBY',
                style: AppTextStyles.sectionHeading(color: AppColors.warmCream),
              ),
              const SizedBox(height: 12),
              if (_players.isNotEmpty)
                PpButton(
                  label: 'Kosongkan Meja (${_players.length} pemain)',
                  leadingIcon: Icons.delete_sweep_rounded,
                  variant: PpButtonVariant.secondary,
                  secondaryFill: const Color(0xFF5A2525),
                  secondaryBorder: AppColors.brandOrange,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _clearAllPlayers();
                  },
                )
              else
                Text(
                  'Belum ada pemain di meja.',
                  style: AppTextStyles.body(color: AppColors.mutedBlue),
                ),
            ],
          ),
        );
      },
    );
  }

  // --- Validation & Game Launch (100% Preserved) ---

  bool get _hasEnoughPlayers =>
      !_game.requiresPlayers || _players.length >= _game.minPlayers;

  bool get _canStartGame {
    if (!_hasEnoughPlayers) return false;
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

  // --- UI Build ---

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.deepNavy,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.midnightBlue,
        body: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _LobbyAmbientBgPainter()),
            ),
            SafeArea(
              bottom: false,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.actionGold,
                      ),
                    )
                  : Column(
                      children: [
                        // Header (Back, Logo+Wordmark, Settings)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                          child: _buildHeader(),
                        ),

                        // Animated switch between Step 1 and Step 2
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            child: _step == 0
                                ? _buildStep1Players()
                                : _buildStep2Rules(),
                          ),
                        ),

                        // Sticky bottom action bar
                        _buildBottomBar(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        _LobbyIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: _step == 1 ? 'Kembali ke Meja Pemain' : 'Kembali ke Home',
          onTap: () {
            if (_step == 1) {
              setState(() => _step = 0);
            } else {
              Navigator.of(context).pop();
            }
          },
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/brand/logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Image.asset(
                  'assets/images/brand/title_faceted.png',
                  height: 20,
                  fit: BoxFit.contain,
                  semanticLabel: 'PASSPLAY',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _LobbyIconButton(
          icon: Icons.settings_rounded,
          tooltip: 'Pengaturan Lobby',
          onTap: _showLobbyOptionsSheet,
        ),
      ],
    );
  }

  Widget _buildTitleAndBadge({required String badgeText}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              'LOBBY · ',
              style: AppTextStyles.sectionHeading(
                color: AppColors.warmCream,
                letterSpacing: 1.0,
              ).copyWith(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            if (_game.titleAsset != null)
              Flexible(
                child: Image.asset(
                  _game.titleAsset!,
                  height: 28,
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                ),
              )
            else
              Flexible(
                child: Text(
                  _game.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.sectionHeading(
                    color: _game.accentColor,
                  ).copyWith(fontSize: 21, fontWeight: FontWeight.w800),
                ),
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(height: 2, color: AppColors.surfaceEdge),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: const ShapeDecoration(
            color: AppColors.deepNavy,
            shape: ChamferedShapeBorder(
              chamfer: 6,
              side: BorderSide(color: AppColors.surfaceEdge, width: 1.1),
            ),
          ),
          child: Text(
            badgeText,
            style: AppTextStyles.metadata(
              color: AppColors.mutedBlue,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ).copyWith(letterSpacing: 0.7),
          ),
        ),
      ],
    );
  }

  // --- Step 1: Meja Pemain ---

  Widget _buildStep1Players() {
    // Dynamic slots: never dump 16 empty boxes at once.
    // Start with at least 6 slots (even count), grow smoothly as players join.
    final minDisplay = _game.requiresPlayers ? 6 : 0;
    final desired = math.max(minDisplay, _players.length + 1);
    final evenSlots = desired.isOdd ? desired + 1 : desired;
    final totalSlots = evenSlots.clamp(0, _game.maxPlayers);

    return ListView(
      key: const ValueKey('lobby_step_1'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      children: [
        _buildTitleAndBadge(badgeText: 'LANGKAH 1 DARI 2 · MEJA PEMAIN'),
        const SizedBox(height: 14),

        // Quick actions: Import Pemain & Simpan Grup
        Row(
          children: [
            Expanded(
              child: PpButton(
                label: 'Import Pemain',
                leadingIcon: Icons.download_rounded,
                variant: PpButtonVariant.secondary,
                compact: true,
                height: 48,
                chamfer: AppShapes.utilityChamfer,
                onPressed: _openImportSheet,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PpButton(
                label: 'Simpan Grup',
                leadingIcon: Icons.bookmark_rounded,
                variant: PpButtonVariant.secondary,
                compact: true,
                height: 48,
                chamfer: AppShapes.utilityChamfer,
                onPressed: _openSaveGroupDialog,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Section label
        Text(
          'MEJA PEMAIN (${_players.length}/${_game.maxPlayers})',
          style: AppTextStyles.metadata(
            color: AppColors.warmCream,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ).copyWith(letterSpacing: 0.9),
        ),
        const SizedBox(height: 10),

        // 2-column chamfered player grid
        if (!_game.requiresPlayers)
          PpPanel(
            level: PpSurfaceLevel.secondary,
            child: Text(
              'Game ini tidak memerlukan daftar pemain di Meja. Tekan tombol di bawah untuk langsung lanjut!',
              style: AppTextStyles.body(color: AppColors.warmCream),
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalSlots,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.86,
            ),
            itemBuilder: (_, index) {
              if (index < _players.length) {
                final player = _players[index];
                return _FilledPlayerCard(
                  player: player,
                  onTap: () => _openPlayerModal(existing: player),
                );
              }
              return _EmptyPlayerSlotCard(
                onTap: () => _openPlayerModal(),
              );
            },
          ),
      ],
    );
  }

  // --- Step 2: Aturan Sesi ---

  Widget _buildStep2Rules() {
    final isUndercover = _game.id == 'undercover';
    final totalPlayers = _players.length;
    final civilianCount =
        (totalPlayers - _undercoverCount - _mrWhiteCount).clamp(0, totalPlayers);

    return ListView(
      key: const ValueKey('lobby_step_2'),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
      children: [
        _buildTitleAndBadge(badgeText: 'LANGKAH 2 DARI 2 · ATURAN SESI'),
        const SizedBox(height: 14),

        // Compact player summary chip
        PpPanel(
          level: PpSurfaceLevel.secondary,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: math.min(_players.length, 3) * 20.0 + 16,
                height: 32,
                child: Stack(
                  children: List.generate(
                    math.min(_players.length, 3),
                    (i) => Positioned(
                      left: i * 18.0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.deepNavy,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.warmCream,
                            width: 1.4,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          _players[i].resolvedAvatarAsset,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalPlayers Pemain Terkumpul:',
                      style: AppTextStyles.body(
                        color: AppColors.warmCream,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _players.map((p) => p.name).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.metadata(
                        color: AppColors.mutedBlue,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Undercover role distribution bar + 3 role stepper cards
        if (isUndercover) ...[
          Text(
            'DISTRIBUSI PERAN',
            style: AppTextStyles.metadata(
              color: AppColors.warmCream,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ).copyWith(letterSpacing: 0.9),
          ),
          const SizedBox(height: 10),
          _RoleDistributionBar(
            civilianCount: civilianCount,
            undercoverCount: _undercoverCount,
            mrWhiteCount: _mrWhiteCount,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _RoleCounterCard(
                  label: 'WARGA',
                  count: civilianCount,
                  icon: Icons.groups_rounded,
                  accent: AppColors.brandCyan,
                  bgTint: const Color(0xFF0E3A5D),
                  readOnly: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RoleCounterCard(
                  label: 'UNDERCOVER',
                  count: _undercoverCount,
                  icon: Icons.visibility_off_rounded,
                  accent: AppColors.brandOrange,
                  bgTint: const Color(0xFF3E241C),
                  onDecrement: _undercoverCount > 1
                      ? () => setState(() => _undercoverCount--)
                      : null,
                  onIncrement: UndercoverLogic.isValidComposition(
                    totalPlayers: totalPlayers,
                    undercoverCount: _undercoverCount + 1,
                    mrWhiteCount: _mrWhiteCount,
                  )
                      ? () => setState(() => _undercoverCount++)
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _RoleCounterCard(
                  label: 'MR. WHITE',
                  count: _mrWhiteCount,
                  icon: Icons.help_outline_rounded,
                  accent: AppColors.warmCream,
                  bgTint: const Color(0xFF28374A),
                  onDecrement: _mrWhiteCount > 0
                      ? () => setState(() => _mrWhiteCount--)
                      : null,
                  onIncrement: UndercoverLogic.isValidComposition(
                    totalPlayers: totalPlayers,
                    undercoverCount: _undercoverCount,
                    mrWhiteCount: _mrWhiteCount + 1,
                  )
                      ? () => setState(() => _mrWhiteCount++)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],

        // Discussion timer (3 / 5 / 7 min)
        if (_game.supportsTimer) ...[
          Text(
            'DURASI DISKUSI',
            style: AppTextStyles.metadata(
              color: AppColors.warmCream,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ).copyWith(letterSpacing: 0.9),
          ),
          const SizedBox(height: 10),
          Row(
            children: [3, 5, 7].map((mins) {
              final selected = _discussionMinutes == mins;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: mins == 7 ? 0 : 8),
                  child: PpButton(
                    label: '$mins mnt',
                    variant: selected
                        ? PpButtonVariant.primary
                        : PpButtonVariant.secondary,
                    height: 48,
                    chamfer: AppShapes.utilityChamfer,
                    compact: true,
                    onPressed: () => setState(() => _discussionMinutes = mins),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],

        // Custom word packs (preserved when available for Undercover)
        if (isUndercover && _customPacks.isNotEmpty) ...[
          Text(
            'PAKET KATA',
            style: AppTextStyles.metadata(
              color: AppColors.warmCream,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ).copyWith(letterSpacing: 0.9),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PackChoiceChip(
                label: 'Default',
                selected: _selectedPack == null,
                onTap: () => setState(() => _selectedPack = null),
              ),
              ..._customPacks.map(
                (pack) => _PackChoiceChip(
                  label: '${pack.name} (${pack.words.length})',
                  selected: _selectedPack?.id == pack.id,
                  onTap: () => setState(() => _selectedPack = pack),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // Balance status info strip
        if (isUndercover)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: const ShapeDecoration(
              color: AppColors.deepNavy,
              shape: ChamferedShapeBorder(
                chamfer: 8,
                side: BorderSide(color: AppColors.surfaceEdge),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.mutedBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Total Peran ($totalPlayers) sesuai dengan jumlah pemain di Meja.',
                    style: AppTextStyles.metadata(
                      color: AppColors.mutedBlue,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // --- Bottom Sticky Bar ---

  Widget _buildBottomBar() {
    final missingCount =
        _game.requiresPlayers ? (_game.minPlayers - _players.length) : 0;

    final String statusText;
    final String buttonLabel;
    final VoidCallback? onAction;

    if (_step == 0) {
      if (_hasEnoughPlayers) {
        statusText = 'Pemain sudah cukup! Siap mengatur peran.';
      } else {
        statusText = 'Tambahkan $missingCount pemain lagi untuk mulai.';
      }
      buttonLabel = 'LANJUT KE ATURAN';
      onAction = _hasEnoughPlayers ? () => setState(() => _step = 1) : null;
    } else {
      statusText = 'Semua siap! Siap-siap, HP akan dioper.';
      buttonLabel = 'MULAI ${_game.title.toUpperCase()}';
      onAction = _canStartGame ? _startGame : null;
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        decoration: const BoxDecoration(
          color: AppColors.deepNavy,
          border: Border(
            top: BorderSide(color: AppColors.surfaceEdge, width: 1.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              statusText,
              textAlign: TextAlign.center,
              style: AppTextStyles.metadata(
                color: _hasEnoughPlayers
                    ? AppColors.warmCream.withValues(alpha: 0.9)
                    : AppColors.mutedBlue,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 10),
            PpButton(
              label: buttonLabel,
              trailingIcon: Icons.chevron_right_rounded,
              variant: PpButtonVariant.primary,
              height: 50,
              onPressed: onAction,
            ),
          ],
        ),
      ),
    );
  }
}

// --- Internal Presentation Widgets ---

class _PlayerModalResult {
  const _PlayerModalResult.save(this.name, this.avatarId) : isDelete = false;
  const _PlayerModalResult.delete()
      : name = null,
        avatarId = null,
        isDelete = true;

  final String? name;
  final String? avatarId;
  final bool isDelete;
}

class _LobbyIconButton extends StatelessWidget {
  const _LobbyIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 42,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              AudioService.instance.playTap();
              onTap();
            },
            customBorder: const ChamferedShapeBorder(
              chamfer: AppShapes.utilityChamfer,
            ),
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Container(
                  width: size,
                  height: size,
                  decoration: const ShapeDecoration(
                    color: AppColors.surfaceBlue,
                    shape: ChamferedShapeBorder(
                      chamfer: AppShapes.utilityChamfer,
                      side: BorderSide(color: AppColors.surfaceEdge, width: 1.4),
                    ),
                    shadows: [
                      BoxShadow(
                        color: AppColors.deepNavy,
                        offset: Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Icon(icon, color: AppColors.warmCream, size: 20),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Beveled matte chamfered player card with full-bleed portrait & recessed nameplate.
class _FilledPlayerCard extends StatelessWidget {
  const _FilledPlayerCard({
    required this.player,
    required this.onTap,
  });

  final Player player;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const outerChamfer = 14.0;
    const innerChamfer = 10.0;
    const frameThick = 5.5;

    return Semantics(
      button: true,
      label: 'Edit pemain ${player.name}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            AudioService.instance.playTap();
            onTap();
          },
          customBorder: const ChamferedShapeBorder(chamfer: outerChamfer),
          child: CustomPaint(
            painter: const _PlayerCardFramePainter(
              chamfer: outerChamfer,
              frameThickness: frameThick,
            ),
            child: Padding(
              padding: const EdgeInsets.all(frameThick),
              child: ClipPath(
                clipper: const ChamferedClipper(chamfer: innerChamfer),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Portrait area with subtle low-poly geometric backdrop
                    Expanded(
                      child: CustomPaint(
                        painter: const _PlayerPortraitBgPainter(),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                          child: Image.asset(
                            player.resolvedAvatarAsset,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    // Crisp horizontal bevel divider
                    Container(
                      height: 3.5,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF5D80A0),
                            Color(0xFF284664),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    // Recessed dark chamfered nameplate
                    Container(
                      color: const Color(0xFF223E5C),
                      padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: const ShapeDecoration(
                          color: Color(0xFF0A1D33),
                          shape: ChamferedShapeBorder(
                            chamfer: 6,
                            side: BorderSide(
                              color: Color(0xFF3E5E7C),
                              width: 1.3,
                            ),
                          ),
                        ),
                        child: Text(
                          player.name.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.sectionHeading(
                            color: AppColors.warmCream,
                            letterSpacing: 0.9,
                          ).copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerCardFramePainter extends CustomPainter {
  const _PlayerCardFramePainter({
    required this.chamfer,
    required this.frameThickness,
  });

  final double chamfer;
  final double frameThickness;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Matte subtle drop depth
    canvas.drawPath(
      buildChamferedPath(rect.shift(const Offset(0, 4)), chamfer: chamfer),
      Paint()..color = const Color(0xFF071321).withValues(alpha: 0.8),
    );

    // Outer beveled matte steel-blue body
    final outer = buildChamferedPath(rect, chamfer: chamfer);
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF6B8FB0),
            Color(0xFF355675),
            Color(0xFF203A55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    // Crisp outer rim
    canvas.drawPath(
      buildChamferedPath(rect.deflate(0.75), chamfer: chamfer - 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF7FA3C2).withValues(alpha: 0.7),
    );

    // Subtle dark inner lip around portrait/nameplate
    final inner = rect.deflate(frameThickness - 0.6);
    canvas.drawPath(
      buildChamferedPath(inner, chamfer: chamfer - frameThickness * 0.65),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF0B1C30),
    );
  }

  @override
  bool shouldRepaint(covariant _PlayerCardFramePainter oldDelegate) =>
      oldDelegate.chamfer != chamfer ||
      oldDelegate.frameThickness != frameThickness;
}

class _PlayerPortraitBgPainter extends CustomPainter {
  const _PlayerPortraitBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF244568), Color(0xFF122842)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );

    // Subtle matte low-poly facets matching PASSPLAY character card style
    final f1 = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.58, 0)
      ..lineTo(w * 0.25, h * 0.45)
      ..lineTo(0, h * 0.28)
      ..close();
    canvas.drawPath(f1, Paint()..color = const Color(0xFF2C5278).withValues(alpha: 0.55));

    final f2 = Path()
      ..moveTo(w, 0)
      ..lineTo(w, h * 0.52)
      ..lineTo(w * 0.52, h * 0.34)
      ..close();
    canvas.drawPath(f2, Paint()..color = const Color(0xFF1D3B5B).withValues(alpha: 0.6));

    final f3 = Path()
      ..moveTo(0, h)
      ..lineTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.62, h)
      ..close();
    canvas.drawPath(f3, Paint()..color = const Color(0xFF1B3654).withValues(alpha: 0.55));

    final f4 = Path()
      ..moveTo(w * 0.62, h)
      ..lineTo(w, h * 0.58)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(f4, Paint()..color = const Color(0xFF0E2138).withValues(alpha: 0.65));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmptyPlayerSlotCard extends StatelessWidget {
  const _EmptyPlayerSlotCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Tambah Pemain',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            AudioService.instance.playTap();
            onTap();
          },
          customBorder: const ChamferedShapeBorder(
            chamfer: AppShapes.panelChamfer,
          ),
          child: CustomPaint(
            painter: const _DashedChamferPainter(
              fill: AppColors.deepNavy,
              stroke: AppColors.surfaceEdge,
              chamfer: AppShapes.panelChamfer,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: 32,
                  color: AppColors.actionGold.withValues(alpha: 0.72),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tambah Pemain',
                  style: AppTextStyles.metadata(
                    color: AppColors.mutedBlue,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleDistributionBar extends StatelessWidget {
  const _RoleDistributionBar({
    required this.civilianCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
  });

  final int civilianCount;
  final int undercoverCount;
  final int mrWhiteCount;

  @override
  Widget build(BuildContext context) {
    final total = math.max(1, civilianCount + undercoverCount + mrWhiteCount);
    return ClipPath(
      clipper: const ChamferedClipper(chamfer: 6),
      child: Container(
        height: 16,
        color: AppColors.deepNavy,
        child: Row(
          children: [
            if (civilianCount > 0)
              Expanded(
                flex: civilianCount,
                child: const ColoredBox(color: AppColors.brandCyan),
              ),
            if (undercoverCount > 0)
              Expanded(
                flex: undercoverCount,
                child: const ColoredBox(color: AppColors.brandOrange),
              ),
            if (mrWhiteCount > 0)
              Expanded(
                flex: mrWhiteCount,
                child: const ColoredBox(color: AppColors.warmCream),
              ),
            if (civilianCount + undercoverCount + mrWhiteCount < total)
              const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _RoleCounterCard extends StatelessWidget {
  const _RoleCounterCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.accent,
    required this.bgTint,
    this.onDecrement,
    this.onIncrement,
    this.readOnly = false,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color accent;
  final Color bgTint;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      decoration: ShapeDecoration(
        color: bgTint,
        shape: ChamferedShapeBorder(
          chamfer: 12,
          side: BorderSide(color: accent, width: 1.8),
        ),
        shadows: const [
          BoxShadow(
            color: AppColors.deepNavy,
            offset: Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: accent, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.metadata(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ).copyWith(letterSpacing: 0.5),
          ),
          const SizedBox(height: 4),
          Text(
            '$count',
            style: AppTextStyles.pageTitle(color: accent).copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StepperButton(
                icon: Icons.remove_rounded,
                onTap: readOnly ? null : onDecrement,
              ),
              const SizedBox(width: 6),
              _StepperButton(
                icon: Icons.add_rounded,
                onTap: readOnly ? null : onIncrement,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppColors.surfaceBlue : AppColors.deepNavy,
      shape: ChamferedShapeBorder(
        chamfer: 5,
        side: BorderSide(
          color: enabled ? AppColors.surfaceEdge : Colors.transparent,
        ),
      ),
      child: InkWell(
        onTap: enabled
            ? () {
                AudioService.instance.playTap();
                onTap?.call();
              }
            : null,
        customBorder: const ChamferedShapeBorder(chamfer: 5),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? AppColors.warmCream
                : AppColors.mutedBlue.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _PackChoiceChip extends StatelessWidget {
  const _PackChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        AudioService.instance.playTap();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: selected ? AppColors.actionGold : AppColors.surfaceBlue,
          shape: ChamferedShapeBorder(
            chamfer: 7,
            side: BorderSide(
              color: selected ? AppColors.actionGoldLight : AppColors.surfaceEdge,
            ),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.metadata(
            color: selected ? AppColors.midnightBlue : AppColors.warmCream,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ModalFramePainter extends CustomPainter {
  const _ModalFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const c = 18.0;
    canvas.drawPath(
      buildChamferedPath(rect.shift(const Offset(0, 5)), chamfer: c),
      Paint()..color = AppColors.deepNavy.withValues(alpha: 0.85),
    );
    canvas.drawPath(
      buildChamferedPath(rect, chamfer: c),
      Paint()..color = AppColors.surfaceBlue,
    );
    canvas.drawPath(
      buildChamferedPath(rect.deflate(1), chamfer: c - 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.brandOrange.withValues(alpha: 0.78),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedChamferPainter extends CustomPainter {
  const _DashedChamferPainter({
    required this.fill,
    required this.stroke,
    required this.chamfer,
  });

  final Color fill;
  final Color stroke;
  final double chamfer;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final path = buildChamferedPath(rect, chamfer: chamfer);
    canvas.drawPath(path, Paint()..color = fill.withValues(alpha: 0.78));

    final borderPath = buildChamferedPath(rect.deflate(1.2), chamfer: chamfer - 0.8);
    final dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = stroke.withValues(alpha: 0.9);

    for (final metric in borderPath.computeMetrics()) {
      double dist = 0.0;
      const dashLen = 6.0;
      const gapLen = 4.0;
      while (dist < metric.length) {
        final end = math.min(dist + dashLen, metric.length);
        canvas.drawPath(metric.extractPath(dist, end), dashPaint);
        dist += dashLen + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedChamferPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.stroke != stroke ||
      oldDelegate.chamfer != chamfer;
}

class _LobbyAmbientBgPainter extends CustomPainter {
  const _LobbyAmbientBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.midnightBlue,
            Color(0xFF0E2644),
            AppColors.deepNavy,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Offset.zero & size),
    );
    final facet = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.56, 0)
      ..lineTo(w * 0.24, h * 0.24)
      ..lineTo(0, h * 0.16)
      ..close();
    canvas.drawPath(
      facet,
      Paint()..color = AppColors.surfaceBlue.withValues(alpha: 0.36),
    );
    final br = Path()
      ..moveTo(w, h * 0.72)
      ..lineTo(w, h)
      ..lineTo(w * 0.62, h)
      ..close();
    canvas.drawPath(
      br,
      Paint()..color = AppColors.brandCyan.withValues(alpha: 0.05),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
