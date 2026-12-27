import 'dart:math';

class ResultadosArmaduras {
  // Armadura transversal
  final double asdTCm2PorM; // Asw efetivo (cm²/m)
  final double aswNecCm2PorM; // Asw necessário (cm²/m)
  final double asRamoCm2PorM; // A90 por ramo efetivo (cm²/m)
  final double a90NecCm2PorM; // A90 necessário (cm²/m)
  final String verifTransversal;

  // Armadura longitudinal tracionada
  final List<String> opcoesPosicao;
  final String posTracionada;
  final double ycgCm;
  final double d1Cm;
  final double as1EfetivoCm2;
  final double as1NecCm2;
  final double razaoAsCalcEfetPercent; // %
  final String verifTracionada;

  // Armadura longitudinal comprimida
  final String posComprimida;
  final double d2Cm;
  final double as2EfetivoCm2;
  final double as2NecCm2;
  final String verifComprimida;

  // Armadura lateral
  final double asLateralCm2;
  final double aslNecCm2;
  final double asPeleNecCm2;
  final String verifLateral;

  const ResultadosArmaduras({
    required this.asdTCm2PorM,
    required this.aswNecCm2PorM,
    required this.asRamoCm2PorM,
    required this.a90NecCm2PorM,
    required this.verifTransversal,
    required this.opcoesPosicao,
    required this.posTracionada,
    required this.ycgCm,
    required this.d1Cm,
    required this.as1EfetivoCm2,
    required this.as1NecCm2,
    required this.razaoAsCalcEfetPercent,
    required this.verifTracionada,
    required this.posComprimida,
    required this.d2Cm,
    required this.as2EfetivoCm2,
    required this.as2NecCm2,
    required this.verifComprimida,
    required this.asLateralCm2,
    required this.aslNecCm2,
    required this.asPeleNecCm2,
    required this.verifLateral,
  });
}

class ArmadurasService {
  static String _verificarEscoamento({
    required double asEfetivo,
    required double asNec,
    required double ycg,
    required double yMin,
    required double yMax,
    required double hCm,
  }) {
    if (asEfetivo < asNec) return 'Reprovada';
    if ((ycg - yMin > 0.1 * hCm) || (yMax - ycg > 0.1 * hCm)) {
      return 'Verificar o escoamento das armaduras';
    }
    return 'Aprovada';
  }

  static ResultadosArmaduras calcular({
    // Entradas da aba Armaduras
    required double phiTMm,
    required int numRamos,
    required double espacamentoCm,
    String posTracionadaSel = 'Inferior', // mantido apenas por compatibilidade
    required double phiPeleMm,
    required int qtdPele,
    // Dados vindos de Seção
    required String geo, // "Seção Retangular", "Seção Tê", "Seção Tê Invertido", "Seção I"
    required double hCm,
    // Dados vindos de Flexão
    required double msdKNm,
    required double as1FCm2,
    required double as2FCm2,
    required double asMinCm2,
    required double asPeleCm2,
    // Dados vindos de Cortante
    required double sMaxCm,
    required double aswCm2PorM,
    required double aswMinCm2PorM,
    // Dados vindos de Torção
    required double a90Cm2PorM,
    required double a90MinCm2PorM,
    required double aslCm2PorM,
    required double aslMinCm2PorM,
    required double bsCm,
    required double hsCm,
    required double ueCm,
    // Dados vindos de Alojamento
    required double as1RealCm2,
    required double as2RealCm2,
    required double ycgPCm,
    required double ycgNCm,
    required double ypMinCm,
    required double ypMaxCm,
    required double ynMinCm,
    required double ynMaxCm,
  }) {
    // 1. Armadura transversal
    final double phiTCm = phiTMm / 10.0;
    final int nr = numRamos > 0 ? numRamos : 1;
    final double sCm = espacamentoCm > 0 ? espacamentoCm : 1.0;

    final double asdCm2 = 0.25 * phiTCm * phiTCm * pi;
    final double asdTCm2PorM = ((asdCm2 * nr) / sCm) * 100.0;

    final double aswNecCm2PorM = max(aswCm2PorM, aswMinCm2PorM);
    final double asRamoCm2PorM = asdTCm2PorM / nr;
    final double a90NecCm2PorM = max(
      (aswCm2PorM / nr) + a90Cm2PorM,
      max(aswMinCm2PorM / nr, a90MinCm2PorM),
    );

    final bool espacamentoOk = sMaxCm <= 0 || sCm <= sMaxCm;
    final String verifTransversal;
    if (asdTCm2PorM < aswNecCm2PorM || asRamoCm2PorM < a90NecCm2PorM) {
      verifTransversal = 'Reprovada';
    } else if (!espacamentoOk) {
      verifTransversal = 'Reprovada — espaçamento acima de s,máx';
    } else {
      verifTransversal = 'Aprovada';
    }

    // 2. Armadura longitudinal tracionada (vinculada ao sinal de Msd)
    final bool isInfTracionada = msdKNm >= 0;
    final String posTracionada = isInfTracionada ? 'Inferior' : 'Superior';
    final List<String> opcoesPosicao = [posTracionada];

    final double ycgCm = isInfTracionada ? ycgPCm : ycgNCm;
    final double d1Cm = hCm - ycgCm;
    final double as1EfetivoCm2 = isInfTracionada ? as1RealCm2 : as2RealCm2;

    final double bsM = max(0.0, bsCm) / 100.0;
    final double ueM = max(0.0, ueCm) / 100.0;
    final double hsM = max(0.0, hsCm) / 100.0;

    final double parcTorcaoAs1 =
        hCm > 60.0 ? (bsM * aslCm2PorM) : (0.5 * ueM * aslCm2PorM);
    final double parcTorcaoAs1Min =
        hCm > 60.0 ? (bsM * aslMinCm2PorM) : (0.5 * ueM * aslMinCm2PorM);

    final double as1NecCm2 = max(
      max(as1FCm2, asMinCm2) + parcTorcaoAs1,
      parcTorcaoAs1Min,
    );

    final double razaoAsCalcEfetPercent =
        as1EfetivoCm2 > 0 ? (as1NecCm2 / as1EfetivoCm2) * 100.0 : 0.0;

    final String verifTracionada = _verificarEscoamento(
      asEfetivo: as1EfetivoCm2,
      asNec: as1NecCm2,
      ycg: isInfTracionada ? ycgPCm : ycgNCm,
      yMin: isInfTracionada ? ypMinCm : ynMinCm,
      yMax: isInfTracionada ? ypMaxCm : ynMaxCm,
      hCm: hCm,
    );

    // 3. Armadura longitudinal comprimida
    final String posComprimida = isInfTracionada ? 'Superior' : 'Inferior';
    final double d2Cm = isInfTracionada ? ycgNCm : ycgPCm;
    final double as2EfetivoCm2 = isInfTracionada ? as2RealCm2 : as1RealCm2;

    final double parcTorcaoAs2 = hCm > 60.0
        ? (as2FCm2 - bsM * aslCm2PorM).abs()
        : (as2FCm2 - 0.5 * ueM * aslCm2PorM).abs();
    final double parcTorcaoAs2Min =
        hCm > 60.0 ? (bsM * aslMinCm2PorM) : (0.5 * ueM * aslMinCm2PorM);

    final double as2NecCm2 = max(parcTorcaoAs2, parcTorcaoAs2Min);

    final String verifComprimida = _verificarEscoamento(
      asEfetivo: as2EfetivoCm2,
      asNec: as2NecCm2,
      ycg: isInfTracionada ? ycgNCm : ycgPCm,
      yMin: isInfTracionada ? ynMinCm : ypMinCm,
      yMax: isInfTracionada ? ynMaxCm : ypMaxCm,
      hCm: hCm,
    );

    // 4. Armadura lateral (torção lateral apenas para h > 60 cm)
    final double phiPeleCm = phiPeleMm / 10.0;
    final double asLateralCm2 = 0.25 * phiPeleCm * phiPeleCm * pi * qtdPele;
    final double aslNecCm2 =
        hCm > 60.0 ? max(hsM * aslCm2PorM, hsM * aslMinCm2PorM) : 0.0;

    final String verifLateral =
        (asLateralCm2 >= aslNecCm2 && asLateralCm2 >= asPeleCm2)
            ? 'Aprovada'
            : 'Reprovada';

    return ResultadosArmaduras(
      asdTCm2PorM: asdTCm2PorM,
      aswNecCm2PorM: aswNecCm2PorM,
      asRamoCm2PorM: asRamoCm2PorM,
      a90NecCm2PorM: a90NecCm2PorM,
      verifTransversal: verifTransversal,
      opcoesPosicao: opcoesPosicao,
      posTracionada: posTracionada,
      ycgCm: ycgCm,
      d1Cm: d1Cm,
      as1EfetivoCm2: as1EfetivoCm2,
      as1NecCm2: as1NecCm2,
      razaoAsCalcEfetPercent: razaoAsCalcEfetPercent,
      verifTracionada: verifTracionada,
      posComprimida: posComprimida,
      d2Cm: d2Cm,
      as2EfetivoCm2: as2EfetivoCm2,
      as2NecCm2: as2NecCm2,
      verifComprimida: verifComprimida,
      asLateralCm2: asLateralCm2,
      aslNecCm2: aslNecCm2,
      asPeleNecCm2: asPeleCm2,
      verifLateral: verifLateral,
    );
  }
}