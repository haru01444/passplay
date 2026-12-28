import 'package:material_ui/material_ui.dart';
import '../../core/models/custom_word_pack.dart';
import '../../core/models/undercover_word.dart';
import '../../core/theme/app_theme.dart';
import '../../data/local_storage.dart';

/// Layar manajemen paket kata kustom (*inside joke* kelompok) untuk Undercover.
class CustomPacksScreen extends StatefulWidget {
  const CustomPacksScreen({super.key});

  @override
  State<CustomPacksScreen> createState() => _CustomPacksScreenState();
}

class _CustomPacksScreenState extends State<CustomPacksScreen> {
  List<CustomWordPack> _packs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPacks();
  }

  Future<void> _loadPacks() async {
    final packs = await LocalStorage.loadCustomPacks();
    if (!mounted) return;
    setState(() {
      _packs = packs;
      _isLoading = false;
    });
  }

  Future<void> _savePacks() async {
    await LocalStorage.saveCustomPacks(_packs);
  }

  Future<void> _createPack() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Paket Kata Baru'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'Misal: Inside Joke Tongkrongan',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 42),
            ),
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.of(ctx).pop(text);
            },
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;

    final newPack = CustomWordPack(
      id: 'pack_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      words: const [],
    );
    setState(() => _packs.add(newPack));
    await _savePacks();
  }

  Future<void> _deletePack(CustomWordPack pack) async {
    setState(() => _packs.removeWhere((p) => p.id == pack.id));
    await _savePacks();
  }

  Future<void> _addWordToPack(CustomWordPack pack) async {
    final civController = TextEditingController();
    final ucController = TextEditingController();
    final result = await showDialog<UndercoverWord>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah Kata — ${pack.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: civController,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Kata 1 (mis. Kopi)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ucController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Kata 2 (mis. Teh)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(110, 42),
            ),
            onPressed: () {
              final c = civController.text.trim();
              final u = ucController.text.trim();
              if (c.isEmpty || u.isEmpty || c.toLowerCase() == u.toLowerCase()) {
                return;
              }
              Navigator.of(ctx).pop(
                UndercoverWord(
                  id: 'cw_${DateTime.now().microsecondsSinceEpoch}',
                  category: pack.name,
                  civilian: c,
                  undercover: u,
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    civController.dispose();
    ucController.dispose();

    if (result == null || !mounted) return;
    final idx = _packs.indexWhere((p) => p.id == pack.id);
    if (idx == -1) return;
    setState(() {
      _packs[idx] = pack.copyWith(words: [...pack.words, result]);
    });
    await _savePacks();
  }

  Future<void> _removeWordFromPack(
    CustomWordPack pack,
    UndercoverWord word,
  ) async {
    final idx = _packs.indexWhere((p) => p.id == pack.id);
    if (idx == -1) return;
    setState(() {
      _packs[idx] = pack.copyWith(
        words: pack.words.where((w) => w.id != word.id).toList(),
      );
    });
    await _savePacks();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PAKET KATA KUSTOM'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.undercover,
        foregroundColor: AppTheme.background,
        onPressed: _createPack,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Paket Baru'),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _packs.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text(
                        'Belum ada paket kata kustom.\n'
                        'Buat paket untuk inside joke kelompokmu lalu pilih saat mulai Undercover.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                    itemCount: _packs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final pack = _packs[index];
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    pack.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${pack.words.length} pasang',
                                  style: AppTheme.mono(
                                    size: 11,
                                    color: AppTheme.undercover,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus paket',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppTheme.danger,
                                    size: 20,
                                  ),
                                  onPressed: () => _deletePack(pack),
                                ),
                              ],
                            ),
                            if (pack.words.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Belum ada pasangan kata.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              )
                            else
                              ...pack.words.map(
                                (w) => Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.surfaceElevated,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${w.civilian}  vs  ${w.undercover}',
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () =>
                                              _removeWordFromPack(pack, w),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => _addWordToPack(pack),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 42),
                                side: const BorderSide(
                                  color: AppTheme.undercover,
                                ),
                                foregroundColor: AppTheme.undercover,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Tambah Pasangan Kata'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
