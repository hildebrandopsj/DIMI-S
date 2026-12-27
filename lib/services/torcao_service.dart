import 'dart:math';

class OpcaoHe {
  final String rotulo;
  final double valorCm;
  const OpcaoHe(this.rotulo, this.valorCm);
}

class ResultadosTorcao {
  // Parede equivalente
  final double c1Cm;
  final double doisC1Cm;
  final double aSobreUCm;
  final List<OpcaoHe> opcoesHe;
  final double heCm;
  final double bsCm;
  final double hsCm;
  final double aeCm2;
  final double ueCm;

  // Verificações do concreto
  final double trd2KNm;
  final double tsdTrd2Percent;
  final double somaInteracaoPercent;
  final String condicaoSecao;

  // Armaduras transversais (cm²/m)
  final double a90PorRamo;
  final double a90MinPorRamo;
  final double a90MaisAswPorRamo;

  // Armaduras longitudinais (cm²/m)
  final double asl;
  final double aslMin;

  // Distribuição horizontal (cm²)
  final double aslHoriz;
  final double aslHorizMin;

  // Distribuição vertical (cm²)
  final double aslVert;
  final double aslVertMin;
  final double asPele;

  const ResultadosTorcao({
    required this.c1Cm,
    required this.doisC1Cm,
    required this.aSobreUCm,
    required this.opcoesHe,
    required this.heCm,
    required this.bsCm,
    required this.hsCm,
    required this.aeCm2,
    required this.ueCm,
    required this.trd2KNm,
    required this.tsdTrd2Percent,
    required this.somaInteracaoPercent,
    required this.condicaoSecao,
    required this.a90PorRamo,
    required this.a90MinPorRamo,
    required this.a90MaisAswPorRamo,
    required this.asl,
    required this.aslMin,
    required this.aslHoriz,
    required this.aslHorizMin,
    required this.aslVert,
    required this.aslVertMin,
    required this.asPele,
  });
}

class TorcaoService {
  static double _cot(double rad) => 1.0 / tan(rad);

  static ResultadosTorcao calcular({
    // Esforço solicitante
    required double tsdKNm,
    // Opção selecionada no dropdown he (índice da lista opcoesHe)
    int indiceHe = 0,
    // Dados da seção
    required double bwCm,
    required double hCm,
    required double acRCm2, // bw * h
    required double uCm, // 2 * (bw + h)
    required double cCm, // cobrimento
    // Dados de bitolas (mm) para cálculo de c1
    double phiTMm = 6.3,
    double phiLMm = 12.5,
    // Dados de materiais
    required double alphaV2,
    required double fcdMPa,
    required double fctmMPa,
    required double fykMPa,
    required double fydMPa,
    required double fywdMPa,
    // Dados vindos de Cortante e Flexão
    required double thetaGraus,
    required double vsdVrd2Percent, // ex.: 0.29 (%)
    required double aswCm2PorM, // Asw do cortante (cm²/m)
    required int numRamos, // nr
    required double asPeleCm2,
  }) {
    final tsdAbsKNm = tsdKNm.abs();
    final tsdKNcm = tsdAbsKNm * 100.0;

    // 1. Parede equivalente
    final c1Cm = cCm + (phiTMm / 10.0) + 0.5 * (phiLMm / 10.0);
    final doisC1Cm = 2.0 * c1Cm;
    final aSobreUCm = uCm > 0 ? acRCm2 / uCm : 0.0;

    final List<OpcaoHe> opcoesHe;
    if (aSobreUCm < doisC1Cm) {
      if (aSobreUCm <= bwCm - doisC1Cm) {
        opcoesHe = [OpcaoHe('Ac/u', aSobreUCm)];
      } else {
        opcoesHe = [
          OpcaoHe('Ac/u ≤ bw-2*c1', min(aSobreUCm, max(0.0, bwCm - doisC1Cm))),
        ];
      }
    } else {
      opcoesHe = [
        OpcaoHe('Ac/u', aSobreUCm),
        OpcaoHe('2*c1', doisC1Cm),
      ];
    }

    final idx = indiceHe.clamp(0, opcoesHe.length - 1);
    final heCm = opcoesHe[idx].valorCm;

    // Dimensões da seção vazada (protegidas contra valores negativos)
    final bsCm = aSobreUCm < doisC1Cm ? (bwCm - doisC1Cm) : (bwCm - heCm);
    final hsCm = aSobreUCm < doisC1Cm ? (hCm - doisC1Cm) : (hCm - heCm);
    final bsEfetivoCm = max(0.0, bsCm);
    final hsEfetivoCm = max(0.0, hsCm);
    final aeCm2 = bsEfetivoCm * hsEfetivoCm;
    final ueCm = 2.0 * (bsEfetivoCm + hsEfetivoCm);

    // 2. Verificações do concreto (limite da NBR 6118: 30° ≤ θ ≤ 45°)
    final thetaUsado = thetaGraus.clamp(30.0, 45.0).toDouble();
    final thetaRad = thetaUsado * pi / 180.0;
    final sin2Theta = sin(2.0 * thetaRad);
    final tanTheta = tan(thetaRad);
    final cotTheta = _cot(thetaRad);

    final fcdKNcm2 = fcdMPa / 10.0;
    final fydKNcm2 = fydMPa / 10.0;
    final fywdKNcm2 = fywdMPa / 10.0;

    final trd2KNcm = 0.50 * alphaV2 * fcdKNcm2 * aeCm2 * heCm * sin2Theta;
    final trd2KNm = trd2KNcm / 100.0;
    final tsdTrd2Percent = trd2KNm > 0 ? (tsdAbsKNm / trd2KNm) * 100.0 : 0.0;
    final somaInteracaoPercent = vsdVrd2Percent + tsdTrd2Percent;
    final condicaoSecao = somaInteracaoPercent <= 100.0 ? 'Aprovada' : 'Reprovada';

    // 3. Armaduras transversais de equilíbrio geral (cm²/m)
    final a90PorRamo = (aeCm2 > 0 && fywdKNcm2 > 0 && cotTheta > 0)
        ? (tsdKNcm / (fywdKNcm2 * 2.0 * aeCm2 * cotTheta)) * 100.0
        : 0.0;

    final a90MinPorRamo = tsdAbsKNm == 0
        ? 0.0
        : 0.2 * (fctmMPa / fykMPa) * (heCm / (cotTheta * cotTheta)) * 100.0;

    final nr = numRamos > 0 ? numRamos : 2;
    final a90MaisAswPorRamo = a90PorRamo + (aswCm2PorM / nr);

    // 4. Armaduras longitudinais de equilíbrio geral (cm²/m)
    final asl = (aeCm2 > 0 && fydKNcm2 > 0 && tanTheta > 0)
        ? (tsdKNcm / (fydKNcm2 * 2.0 * aeCm2 * tanTheta)) * 100.0
        : 0.0;

    final aslMin = tsdAbsKNm == 0
        ? 0.0
        : 0.2 * (fctmMPa / fykMPa) * heCm * 100.0;

    // 5. Distribuição horizontal (cm²)
    final aslHoriz = hCm > 60.0
        ? (bsEfetivoCm / 100.0) * asl
        : 0.5 * (ueCm / 100.0) * asl;

    final aslHorizMin = tsdAbsKNm == 0
        ? 0.0
        : (hCm > 60.0
            ? (bsEfetivoCm / 100.0) * aslMin
            : 0.5 * (ueCm / 100.0) * aslMin);

    // 6. Distribuição vertical (cm²)
    final aslVert = hCm > 60.0 ? (hsEfetivoCm / 100.0) * asl : 0.0;
    final aslVertMin = tsdAbsKNm == 0
        ? 0.0
        : (hCm > 60.0 ? (hsEfetivoCm / 100.0) * aslMin : 0.0);

    return ResultadosTorcao(
      c1Cm: c1Cm,
      doisC1Cm: doisC1Cm,
      aSobreUCm: aSobreUCm,
      opcoesHe: opcoesHe,
      heCm: heCm,
      bsCm: bsCm,
      hsCm: hsCm,
      aeCm2: aeCm2,
      ueCm: ueCm,
      trd2KNm: trd2KNm,
      tsdTrd2Percent: tsdTrd2Percent,
      somaInteracaoPercent: somaInteracaoPercent,
      condicaoSecao: condicaoSecao,
      a90PorRamo: a90PorRamo,
      a90MinPorRamo: a90MinPorRamo,
      a90MaisAswPorRamo: a90MaisAswPorRamo,
      asl: asl,
      aslMin: aslMin,
      aslHoriz: aslHoriz,
      aslHorizMin: aslHorizMin,
      aslVert: aslVert,
      aslVertMin: aslVertMin,
      asPele: asPeleCm2,
    );
  }
}