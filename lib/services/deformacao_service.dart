import 'dart:math';

class ResultadosDeformacao {
  // Condição da seção
  final double alphaMr;
  final double mrKNm;
  final bool fissurada;
  final String estadoSecao; // "Seção Fissurada" / "Seção Não Fissurada"

  // Propriedades da seção
  final double alphaE;
  final double x2Cm;
  final double i2Cm4;
  final double z2Cm;
  final String classificacaoSecao;
  final double ieqCm4;
  final double ieqSobreI0;

  // Coeficientes para flecha diferida
  final double rhoLinha; // decimal (ex.: 0.005)
  final double rhoLinhaPercent; // % (ex.: 0.50)
  final double deltaXi;
  final double alphaF;

  // Flechas (cm)
  final double flechaImediataCm;
  final double flechaDiferidaCm;
  final double flechaAdmissivelCm;
  final String verificacao; // "Aprovada" / "Reprovada"

  const ResultadosDeformacao({
    required this.alphaMr,
    required this.mrKNm,
    required this.fissurada,
    required this.estadoSecao,
    required this.alphaE,
    required this.x2Cm,
    required this.i2Cm4,
    required this.z2Cm,
    required this.classificacaoSecao,
    required this.ieqCm4,
    required this.ieqSobreI0,
    required this.rhoLinha,
    required this.rhoLinhaPercent,
    required this.deltaXi,
    required this.alphaF,
    required this.flechaImediataCm,
    required this.flechaDiferidaCm,
    required this.flechaAdmissivelCm,
    required this.verificacao,
  });
}

class DeformacaoService {
  /// Coeficiente de fluência ξ(t) da NBR 6118 (em meses).
  static double _xi(double tMeses) {
    final t = tMeses.clamp(0.0, 70.0).toDouble();
    if (t <= 0.0) return 0.0;
    return 0.68 * pow(0.996, t).toDouble() * pow(t, 0.32).toDouble();
  }

  static ResultadosDeformacao calcular({
    // Entradas da aba Deformação
    required double mskKNm, // Mcqp (kN·m)
    required double lCm, // Vão L (cm)
    required double limiteL, // Denominador do limite (ex.: 250 -> L/250)
    required double flechaElastCm, // a_elast (cm)
    required String analiseComo, // "Peça" ou "Seção"
    required double tFinalMeses, // tf (meses)
    required double tInicialMeses, // ti (meses)
    // Dados de Materiais
    required double fctmMPa,
    required double esMPa,
    required double ecsMPa,
    // Dados de Seção
    required String geo, // "Seção Retangular", "Seção Tê", "Seção Tê Invertido", "Seção I"
    required double bwCm,
    required double bfCm,
    required double hfCm,
    required double dCm,
    required double i0Cm4,
    required double ycgCm,
    required double w0SupCm3,
    required double w0InfCm3,
    // Dados de Armaduras
    required double asTracionadaCm2, // As (cm²)
    required double asComprimidaCm2, // As' (cm²)
  }) {
    final double mcqpAbsKNm = mskKNm.abs();
    final double alphaE = ecsMPa > 0 ? esMPa / ecsMPa : 0.0;

    // 1. Condição da seção (αMr e Mr,DEF)
    final double alphaMr;
    if ((geo == 'Seção Tê' && mskKNm > 0) || geo == 'Seção I') {
      alphaMr = 1.2;
    } else if (geo == 'Seção Tê Invertido') {
      alphaMr = 1.3;
    } else {
      alphaMr = 1.5;
    }

    final double fctmKNcm2 = fctmMPa / 10.0;
    final double wRefCm3 = mskKNm >= 0 ? w0InfCm3 : w0SupCm3;
    final double mrKNm = (alphaMr * fctmKNcm2 * wRefCm3) / 100.0;

    final bool fissurada = mrKNm > 0 ? (mcqpAbsKNm / mrKNm) > 1.0 : false;
    final String estadoSecao =
        fissurada ? 'Seção Fissurada' : 'Seção Não Fissurada';

    // 2. Propriedades da seção no Estádio II
    double x2Cm = ycgCm;
    double i2Cm4 = i0Cm4;
    double z2Cm = dCm - ycgCm + (ycgCm * (2.0 / 3.0));
    String sc = geo;

    final bool isMesaComprimida =
        (geo == 'Seção Tê' && mskKNm > 0) ||
        (geo == 'Seção Tê Invertido' && mskKNm < 0) ||
        (geo == 'Seção I');

    if (fissurada) {
      if (isMesaComprimida && bfCm > 0) {
        double a = 0.5 * bfCm;
        double b = alphaE * asTracionadaCm2;
        double c = -alphaE * asTracionadaCm2 * dCm;
        double delta = max(0.0, b * b - 4.0 * a * c);
        x2Cm = a > 0 ? (-b + sqrt(delta)) / (2.0 * a) : 0.0;
        i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 +
            alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);

        if (x2Cm > hfCm && bwCm > 0) {
          a = 0.5 * bwCm;
          b = alphaE * asTracionadaCm2 + (bfCm - bwCm) * hfCm;
          c = -((bfCm - bwCm) * hfCm * hfCm / 2.0 +
              alphaE * asTracionadaCm2 * dCm);
          delta = max(0.0, b * b - 4.0 * a * c);
          x2Cm = (-b + sqrt(delta)) / (2.0 * a);
          i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 -
              ((bfCm - bwCm) * pow(x2Cm - hfCm, 3)) / 3.0 +
              alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);

          final numY = (bfCm * x2Cm * x2Cm) / 3.0 -
              ((bfCm - bwCm) * pow(x2Cm - hfCm, 3)) / (3.0 * x2Cm);
          final denY = (bfCm * x2Cm) / 2.0 -
              ((bfCm - bwCm) * pow(x2Cm - hfCm, 2)) / (2.0 * x2Cm);
          final y = denY.abs() > 1e-9 ? numY / denY : (2.0 / 3.0) * x2Cm;
          z2Cm = dCm - x2Cm + y;
          sc = 'Seção Tê Verdadeira';
        } else {
          final y = x2Cm * (2.0 / 3.0);
          z2Cm = dCm - x2Cm + y;
          sc = 'Seção Tê Falsa';
        }
      } else {
        final a = 0.5 * bwCm;
        final b = alphaE * asTracionadaCm2;
        final c = -alphaE * asTracionadaCm2 * dCm;
        final delta = max(0.0, b * b - 4.0 * a * c);
        x2Cm = a > 0 ? (-b + sqrt(delta)) / (2.0 * a) : 0.0;
        i2Cm4 = (bwCm * pow(x2Cm, 3)) / 3.0 +
            alphaE * asTracionadaCm2 * pow(dCm - x2Cm, 2);
        final y = x2Cm * (2.0 / 3.0);
        z2Cm = dCm - x2Cm + y;
        sc = 'Seção Retangular';
      }
    }

    // 3. Momento de inércia equivalente (Branson)
    final double nBranson = analiseComo == 'Peça' ? 3.0 : 4.0;
    double ieqCm4 = i0Cm4;
    if (fissurada && mcqpAbsKNm > 0) {
      final razao = mrKNm / mcqpAbsKNm;
      final razaoN = pow(razao, nBranson).toDouble();
      final calcIeq = razaoN * i0Cm4 + (1.0 - razaoN) * i2Cm4;
      ieqCm4 = i0Cm4 > 0 ? min(i0Cm4, calcIeq) : calcIeq;
    }
    final double ieqSobreI0 = i0Cm4 > 0 ? ieqCm4 / i0Cm4 : 1.0;

    // 4. Coeficientes para flecha diferida
    final double rhoLinha =
        (bwCm > 0 && dCm > 0) ? max(0.0, asComprimidaCm2) / (bwCm * dCm) : 0.0;
    final double rhoLinhaPercent = rhoLinha * 100.0;
    final double deltaXi = max(0.0, _xi(tFinalMeses) - _xi(tInicialMeses));
    final double alphaF = deltaXi / (1.0 + 50.0 * rhoLinha);

    // 5. Flechas e verificação
    final double flechaImediataCm =
        ieqSobreI0 > 0 ? flechaElastCm / ieqSobreI0 : 0.0;
    final double flechaDiferidaCm = flechaImediataCm * (1.0 + alphaF);
    final double flechaAdmissivelCm = limiteL > 0 ? lCm / limiteL : 0.0;
    final String verificacao =
        flechaDiferidaCm.abs() <= flechaAdmissivelCm ? 'Aprovada' : 'Reprovada';

    return ResultadosDeformacao(
      alphaMr: alphaMr,
      mrKNm: mrKNm,
      fissurada: fissurada,
      estadoSecao: estadoSecao,
      alphaE: alphaE,
      x2Cm: x2Cm,
      i2Cm4: i2Cm4,
      z2Cm: z2Cm,
      classificacaoSecao: sc,
      ieqCm4: ieqCm4,
      ieqSobreI0: ieqSobreI0,
      rhoLinha: rhoLinha,
      rhoLinhaPercent: rhoLinhaPercent,
      deltaXi: deltaXi,
      alphaF: alphaF,
      flechaImediataCm: flechaImediataCm,
      flechaDiferidaCm: flechaDiferidaCm,
      flechaAdmissivelCm: flechaAdmissivelCm,
      verificacao: verificacao,
    );
  }
}