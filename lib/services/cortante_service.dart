import 'dart:math';

class ResultadosCortante {
  final double? vrd1; // kN (null se não for Laje)
  final String vrd1Text;
  final String vsdVrd1Text;
  final String dispensaText;
  final double vrd2; // kN
  final double vsdVrd2Percent; // %
  final String condicaoSecao;
  final double vc0; // kN
  final double vc1; // kN
  final double fywkEfetivoMPa;
  final double fywdMPa;
  final double vsw; // kN
  final double asw; // (cm²)/m
  final double aswMin; // (cm²)/m
  final double vsdMin; // kN
  final double sMax; // cm
  final double sRamosMax; // cm
  final double al; // cm

  const ResultadosCortante({
    required this.vrd1,
    required this.vrd1Text,
    required this.vsdVrd1Text,
    required this.dispensaText,
    required this.vrd2,
    required this.vsdVrd2Percent,
    required this.condicaoSecao,
    required this.vc0,
    required this.vc1,
    required this.fywkEfetivoMPa,
    required this.fywdMPa,
    required this.vsw,
    required this.asw,
    required this.aswMin,
    required this.vsdMin,
    required this.sMax,
    required this.sRamosMax,
    required this.al,
  });
}

class CortanteService {
  static double _cot(double rad) => 1.0 / tan(rad);

  static ResultadosCortante calcular({
    // Entradas da aba Cortante
    required double vsdKN,
    required double ncpKN,
    required int modeloCalculo, // 1 ou 2
    required double thetaGraus,
    required double alphaGraus,
    required bool considerarVc,
    required String tipoArmadura, // "Estribos", "Conectores", etc.
    // Entradas herdadas de Materiais
    required double gammaC,
    required double gammaS,
    required double fck, // MPa
    required double fcdMPa,
    required double fctmMPa,
    required double fctdMPa,
    required double alphaV2,
    // Entradas herdadas de Seção e Flexão
    required String tipoElemento, // "Viga", "Laje", "Pilar"
    required String dominio, // "1", "2", "3", "4", etc.
    required double bwCm,
    required double hCm,
    required double dCm,
    required double acCm2,
    required double as1Cm2, // As tracionada para ρ1
  }) {
    // 1. Tratamento dos esforços e ângulos (limites da NBR 6118)
    final ncp = ncpKN < 0 ? 0.0 : ncpKN;
    final vsd = vsdKN.abs();
    final thetaUsado =
        modeloCalculo == 1 ? 45.0 : thetaGraus.clamp(30.0, 45.0).toDouble();
    final alphaUsado = alphaGraus.clamp(45.0, 90.0).toDouble();

    final thetaRad = thetaUsado * pi / 180.0;
    final alphaRad = alphaUsado * pi / 180.0;
    final sinTheta = sin(thetaRad);
    final cotTheta = _cot(thetaRad);
    final sinAlpha = sin(alphaRad);
    final cotAlpha = (alphaUsado - 90.0).abs() < 1e-6 ? 0.0 : _cot(alphaRad);

    final fcdKNcm2 = fcdMPa / 10.0;
    final fctdKNcm2 = fctdMPa / 10.0;

    // 2. Dispensa da armadura transversal (VRd1) - apenas para Laje
    double? vrd1;
    String vrd1Text;
    String vsdVrd1Text;
    String dispensaText;

    if (tipoElemento == 'Laje') {
      final dM = dCm / 100.0;
      final dMm = dCm * 10.0;
      final kNbr = max(1.0, 1.6 - dM);
      final rho1 = (bwCm > 0 && dCm > 0) ? min(as1Cm2 / (bwCm * dCm), 0.02) : 0.0;
      final sigmaCpKNcm2 = acCm2 > 0 ? ncp.abs() / acCm2 : 0.0;

      if (hCm > 60.0) {
        // Eurocode 2 (VRdc)
        final cRdc = 0.18 / gammaC;
        const k1 = 0.15;
        final kEc = dMm > 0 ? min(1.0 + sqrt(200.0 / dMm), 2.0) : 2.0;
        final vMinMPa = 0.035 * pow(kEc, 1.5).toDouble() * sqrt(fck);
        final vMinKNcm2 = vMinMPa / 10.0;
        final sigmaCpEcKNcm2 = min(sigmaCpKNcm2, 0.2 * fcdKNcm2);

        final termo1MPa =
            cRdc * kEc * pow(100.0 * rho1 * fck, 1.0 / 3.0).toDouble();
        final v1 = ((termo1MPa / 10.0) + k1 * sigmaCpEcKNcm2) * bwCm * dCm;
        final v2 = (vMinKNcm2 + k1 * sigmaCpEcKNcm2) * bwCm * dCm;
        vrd1 = v1 < v2 ? v2 : v1;
      } else {
        // NBR 6118
        final tauRdMPa = fck > 60.0
            ? ((0.7 * 2.12 * log(1.0 + 0.11 * 60.0)) / gammaC) * 0.25
            : 0.25 * fctdMPa;
        final tauRdKNcm2 = tauRdMPa / 10.0;
        vrd1 = (tauRdKNcm2 * kNbr * (1.2 + 40.0 * rho1) + 0.15 * sigmaCpKNcm2) *
            bwCm *
            dCm;
      }

      final razaoVrd1 = vrd1 > 0 ? vsd / vrd1 : 0.0;
      vrd1Text = vrd1.toStringAsFixed(2);
      vsdVrd1Text = '${(razaoVrd1 * 100.0).toStringAsFixed(2)} %';
      dispensaText = razaoVrd1 > 1.0 ? 'Não' : 'Sim';
    } else {
      vrd1 = null;
      vrd1Text = 'Parâmetro disponível apenas para lajes';
      vsdVrd1Text = '-';
      dispensaText = '-';
    }

    // 3. Verificações do concreto (VRd2)
    final vrd2 = 0.54 *
        alphaV2 *
        fcdKNcm2 *
        bwCm *
        dCm *
        (sinTheta * sinTheta) *
        (cotAlpha + cotTheta);
    final vsdVrd2Percent = vrd2 > 0 ? (vsd / vrd2) * 100.0 : 0.0;
    final condicaoSecao = vsd <= vrd2 ? 'Aprovada' : 'Reprovada';

    // 4. Contribuição do concreto (Vc0 e Vc1)
    final double cVc = considerarVc ? 1.0 : 0.0;
    final double vc0 = dominio == '1' ? 0.0 : 0.6 * fctdKNcm2 * bwCm * dCm * cVc;

    final double vc1;
    if (modeloCalculo == 1) {
      vc1 = vc0;
    } else if (vsd <= vc0) {
      vc1 = vc0;
    } else if ((vsd - vrd2).abs() < 1e-9 || (vrd2 - vc0).abs() < 1e-9) {
      vc1 = 0.0;
    } else {
      final calc = vc0 * ((vrd2 - vsd) / (vrd2 - vc0));
      vc1 = calc >= 0 ? calc : 0.0;
    }

    // 5. fywk e fywd (regra específica para lajes)
    final double fywkEfetivoMPa;
    if (tipoElemento == 'Laje') {
      final fMax = tipoArmadura == 'Conectores' ? 345.0 : 287.5;
      if (hCm > 15.0 && hCm <= 35.0) {
        fywkEfetivoMPa = 500.0 - ((500.0 - fMax) / (35.0 - 15.0)) * (35.0 - hCm);
      } else if (hCm <= 15.0) {
        fywkEfetivoMPa = fMax;
      } else {
        fywkEfetivoMPa = 500.0;
      }
    } else {
      fywkEfetivoMPa = 500.0;
    }

    final fywdMPa = fywkEfetivoMPa / gammaS;
    final fywdKNcm2 = fywdMPa / 10.0;

    // 6. Armadura transversal
    final vsw = (vsd - vc1) <= 0 ? 0.0 : (vsd - vc1);
    final fatorAng = (cotAlpha + cotTheta) * sinAlpha;

    final asw = (vsw == 0 || fatorAng == 0 || dCm == 0)
        ? 0.0
        : (vsw / (0.9 * dCm * fywdKNcm2 * fatorAng)) * 100.0; // cm²/m

    final aswMin =
        0.20 * (fctmMPa / fywkEfetivoMPa) * bwCm * sinAlpha * 100.0; // cm²/m

    final vsdMin = (aswMin / 100.0) * 0.9 * dCm * fywdKNcm2 * fatorAng + vc0;

    // 7. Espaçamentos máximos (cm)
    final double sMax;
    if (vsd <= 0.67 * vrd2) {
      sMax = (0.6 * dCm >= 30.0) ? 30.0 : 0.6 * dCm;
    } else {
      sMax = (0.3 * dCm >= 20.0) ? 20.0 : 0.3 * dCm;
    }

    final double sRamosMax;
    if (vsd <= 0.2 * vrd2) {
      sRamosMax = (dCm >= 80.0) ? 80.0 : dCm;
    } else {
      sRamosMax = (0.6 * dCm >= 35.0) ? 35.0 : 0.6 * dCm;
    }

    // 8. Decalagem (al) em cm (NBR 6118)
    final double alMin = (alphaUsado - 45.0).abs() < 1e-6 ? 0.2 * dCm : 0.5 * dCm;
    double al;
    if (tipoElemento == 'Laje') {
      al = 1.5 * dCm;
    } else if (modeloCalculo == 1) {
      if (vsd <= vc1) {
        al = dCm;
      } else {
        final denom = 2.0 * (vsd - vc1);
        al = denom > 0
            ? dCm * ((vsd / denom) * (1.0 + cotAlpha) - cotAlpha)
            : dCm;
        al = al.clamp(alMin, dCm).toDouble();
      }
    } else {
      al = 0.5 * dCm * (cotTheta - cotAlpha);
      al = max(al, alMin);
    }

    return ResultadosCortante(
      vrd1: vrd1,
      vrd1Text: vrd1Text,
      vsdVrd1Text: vsdVrd1Text,
      dispensaText: dispensaText,
      vrd2: vrd2,
      vsdVrd2Percent: vsdVrd2Percent,
      condicaoSecao: condicaoSecao,
      vc0: vc0,
      vc1: vc1,
      fywkEfetivoMPa: fywkEfetivoMPa,
      fywdMPa: fywdMPa,
      vsw: vsw,
      asw: asw,
      aswMin: aswMin,
      vsdMin: vsdMin,
      sMax: sMax,
      sRamosMax: sRamosMax,
      al: al,
    );
  }
}