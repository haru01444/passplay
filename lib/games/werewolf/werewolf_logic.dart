import 'dart:math';
import '../../core/models/player.dart';

enum WerewolfRole { werewolf, seer, doctor, villager }

extension WerewolfRoleX on WerewolfRole {
  String get label => switch (this) {
        WerewolfRole.werewolf => 'WEREWOLF',
        WerewolfRole.seer => 'SEER (PENERAWANG)',
        WerewolfRole.doctor => 'DOCTOR (PELINDUNG)',
        WerewolfRole.villager => 'WARGA',
      };

  String get description => switch (this) {
        WerewolfRole.werewolf =>
          'Pilih 1 korban setiap malam. Menang jika jumlah Werewolf sama atau melebihi warga.',
        WerewolfRole.seer =>
          'Setiap malam, kamu bisa menerawang 1 pemain untuk mengetahui apakah dia Werewolf.',
        WerewolfRole.doctor =>
          'Setiap malam, kamu bisa melindungi 1 pemain dari serangan Werewolf.',
        WerewolfRole.villager =>
          'Diskusikan dan temukan siapa Werewolf sebelum desa habis!',
      };
}

enum WerewolfWinner { villagers, werewolves }

class WerewolfPlayerState {
  WerewolfPlayerState({
    required this.player,
    required this.role,
    this.isAlive = true,
  });

  final Player player;
  final WerewolfRole role;
  bool isAlive;
}

class WerewolfLogic {
  WerewolfLogic._();

  /// Membagi peran Werewolf, Seer, Doctor, dan Warga secara seimbang.
  static List<WerewolfPlayerState> assignRoles(
    List<Player> players, {
    Random? random,
  }) {
    if (players.length < 4) {
      throw ArgumentError('Minimal 4 pemain dibutuhkan untuk Werewolf.');
    }
    final rng = random ?? Random();
    final wolfCount = players.length >= 8 ? 2 : 1;
    final roles = <WerewolfRole>[
      ...List.filled(wolfCount, WerewolfRole.werewolf),
      WerewolfRole.seer,
      WerewolfRole.doctor,
      ...List.filled(players.length - wolfCount - 2, WerewolfRole.villager),
    ]..shuffle(rng);

    return [
      for (var i = 0; i < players.length; i++)
        WerewolfPlayerState(player: players[i], role: roles[i]),
    ];
  }

  /// Mengecek kondisi menang otomatis.
  static WerewolfWinner? checkWinner(List<WerewolfPlayerState> states) {
    final aliveWolves =
        states.where((s) => s.isAlive && s.role == WerewolfRole.werewolf).length;
    final aliveVillagers =
        states.where((s) => s.isAlive && s.role != WerewolfRole.werewolf).length;

    if (aliveWolves == 0) return WerewolfWinner.villagers;
    if (aliveWolves >= aliveVillagers) return WerewolfWinner.werewolves;
    return null;
  }

  /// Menyelesaikan aksi malam: returns `null` jika korban berhasil dilindungi Doctor.
  static WerewolfPlayerState? resolveNightKill({
    required WerewolfPlayerState? wolfTarget,
    required WerewolfPlayerState? doctorTarget,
  }) {
    if (wolfTarget == null) return null;
    if (doctorTarget != null && wolfTarget.player.id == doctorTarget.player.id) {
      return null;
    }
    wolfTarget.isAlive = false;
    return wolfTarget;
  }
}
