import 'dart:math';
import 'alojamento_service.dart';

class ResultadosFissuracao {
  // Solicitação e condição da seção
  final String caso; // "Flexo Compressão", "Flexo Tração", "Flexão Simples"
  final double alphaMr;
  final double mrKNm;
  final double sigmaRMPa;
  final double sigmaCfMPa;
  final bool fissurada;
  final String estadoSecao; // "Seção Fissurada" / "Seção Não Fissurada"

  // Propriedades da seção
  final double x2Cm;
  final double i2Cm4;
  final double z2Cm;
  final String classificacaoSecao; // sc

  // Propriedades do conjunto
  final double sigmaCMPa;
  final String sigmaS2Text;
  final double sigmaS1MPa;

  // Propriedades da camada
  final double phiWkMm;
  final double asICm2;
  final double acrICm2;
  final double rhoRiPercent; // %
  final double epsS1PorMil; // ‰
  final double ycWkCm;
  final double sigmaSiMPa;

  // Abertura de fissuras
  final double wk1Mm;
  final double wk2Mm;
  final String conclusao;

  const ResultadosFissuracao({
    required this.caso,
    required this.alphaMr,
    required this.mrKNm,
    required this.sigmaRMPa,
    required this.sigmaCfMPa,
    required this.fissurada,
    required this.estadoSecao,
    required this.x2Cm,
    required this.i2Cm4,
    required this.z2Cm,
    required this.classificacaoSecao,
    required this.sigmaCMPa,
    required this.sigmaS2Text,
    required this.sigmaS1MPa,
    required this.phiWkMm,
    required this.asICm2,
    required this.acrICm2,
    required this.rhoRiPercent,
    required this.epsS1PorMil,
    required this.ycWkCm,
    required this.sigmaSiMPa,
    required this.wk1Mm,
    required this.wk2Mm,
    required this.conclusao,
  });
}

class FissuracaoService {
  /// Resolve a raiz de f(x) = 0 no intervalo [a, b] pelo método da bissecção.
  static double _bissecao(
    double Function(double x) fn,
    double a,
    double b, {
    int maxIter = 80,
    double tol = 1e-6,
  }) {
    double fa = fn(a);
    double fb = fn(b);
    if (fa.abs() < tol) return a;
    if (fb.abs() < tol) return b;
    if (fa * fb > 0) {
      // Fallback: busca o ponto mais próximo de zero em uma grade fina
      double melhorX = a;
      double melhorAbs = fa.abs();
      const int passos = 200;
      for (int i = 1; i <= passos; i++) {
        final x = a + (b - a) * (i / passos);
        final v = fn(x).abs();
        if (v < melhorAbs) {
          melhorAbs = v;
          melhorX = x;
        }
      }
      return melhorX;
    }

    double lo = a;
    double hi = b;
    for (int i = 0; i < maxIter; i++) {
      final mid = 0.5 * (lo + hi);
      final fm = fn(mid);
      if (fm.abs() < tol || (hi - lo).abs() < tol) return mid;
      if (fa * fm <= 0) {
        hi = mid;
        fb = fm;
      } else {
        lo = mid;
        fa = fm;
      }
    }
    return 0.5 * (lo + hi);
  }

  static ResultadosFissuracao calcular({
    // Entradas da aba Fissuração
    required double nskKN,
    required double mskKNm,
    required double alphaE,
    required String tipoVerificacao, // "Conjunto" ou "Camada"
    required int? camadaSel,
    required double wkLimMm,
    // Dados de Materiais
    required double fctkInfMPa,
    required double fctmMPa,
    required double esMPa,
    required double fydMPa,
    // Dados de Seção
    required String geo, // "Seção Retangular", "Seção Tê", "Seção Tê Invertido", "Seção I"
    required double bwCm,
    required double bfCm,
    required double hCm,
    required double hfCm,
    required double dCm,
    required double dLinhaCm,
    required double acCm2,
    required double i0Cm4,
    required double ycgCm,
    required double w0SupCm3,
    required double w0InfCm3,
    // Dados de Armaduras e Alojamento
    required String posTracionada, // "Inferior" ou "Superior"
    required double as1Cm2, // As (tracionada)
    required double as2Cm2, // As' (comprimida)
    required double acrTotalCm2,
    required List<CamadaAlojamento> camadasTracionadasAtivas,
    double eta1 = 2.25, // Aderência (CA-50 = 2.25)
  }) {
    final double mcfAbsKNm = mskKNm.abs();
    final double mcfKNcm = mcfAbsKNm * 100.0;

    // 1. Tipo de solicitação
    final String caso;
    if (geo == 'Seção Retangular') {
      if (nskKN > 0) {
        caso = 'Flexo Compressão';
      } else if (nskKN < 0) {
        caso = 'Flexo Tração';
      } else {
        caso = 'Flexão Simples';
      }
    } else {
      caso = 'Flexão Simples';
    }

    // 2. Condição da seção
    final double alphaMr;
    if ((geo == 'Seção Tê' && mskKNm > 0) || geo == 'Seção I') {
      alphaMr = 1.2;
    } else if (geo == 'Seção Tê Invertido') {
      alphaMr = 1.3;
    } else {
      alphaMr = 1.5;
    }

    final double fctkInfKNcm2 = fctkInfMPa / 10.0;
    final double w0RefCm3 = mskKNm >= 0 ? w0InfCm3 : w0SupCm3;
    final double mrKNm = (alphaMr * w0RefCm3 * fctkInfKNcm2) / 100.0;
    final double sigmaRMPa = alphaMr * fctkInfMPa;

    final double sigmaCfKNcm2 =
        (w0RefCm3 > 0 ? mcfKNcm / w0RefCm3 : 0.0) +
        (acCm2 > 0 ? (-nskKN) / acCm2 : 0.0);
    final double sigmaCfMPa = sigmaCfKNcm2 * 10.0;

    final bool fissurada =
        sigmaRMPa > 0 ? (sigmaCfMPa / sigmaRMPa) > 1.0 : false;
    final String estadoSecao =
        fissurada ? 'Seção Fissurada' : 'Seção Não Fissurada';

    // 3. Propriedades da seção e tensões
    final double ncfCalcKN = geo == 'Seção Retangular' ? -nskKN : 1.0;
    final double d2 = dLinhaCm;
    final double c2 = dCm - d2;

    double x2Cm = 0.0;
    double i2Cm4 = i0Cm4;
    double z2Cm = dCm - (ycgCm / 3.0);
    String sc = 'Seção Retangular';
    double sigmaCKNcm2 = 0.0;
    double sigmaS1KNcm2 = 0.0;
    String sigmaS2Text = '0.00';

    if (caso == 'Flexo Compressão' && ncfCalcKN.abs() > 1e-9) {
      final double ei = mcfKNcm / ncfCalcKN.abs();
      final double f = ei + 0.5 * hCm - d2;
      final double numFLim = -pow(hCm, 3) +
          3.0 * dCm * hCm * hCm +
          (6.0 * hCm / bwCm) * alphaE * as2Cm2 * c2 -
          (6.0 / bwCm) * alphaE * as2Cm2 * c2 * d2;
      final double denFLim = 3.0 * hCm * hCm +
          (6.0 * hCm / bwCm) * alphaE * (as1Cm2 + as2Cm2) -
          (6.0 / bwCm) * alphaE * (as1Cm2 * dCm + as2Cm2 * d2);
      final double fLim = denFLim.abs() > 1e-9 ? numFLim / denFLim : 0.0;
      final double eLim = fLim - 0.5 * hCm + d2;

      if (ei >= eLim) {
        x2Cm = _bissecao(
          (x) {
            final term1 = bwCm * x * x * (f + x / 3.0 - d2);
            final term2 = 2.0 * alphaE * as2Cm2 * (x - d2) * f;
            final term3 = -2.0 * alphaE * as1Cm2 * (dCm - x) * (f + c2);
            return term1 + term2 + term3;
          },
          0.01,
          hCm,
        );
        final double denom = bwCm * x2Cm * x2Cm +
            2.0 * alphaE * as2Cm2 * (x2Cm - d2) -
            2.0 * alphaE * as1Cm2 * (dCm - x2Cm);
        sigmaCKNcm2 = denom.abs() > 1e-9 ? (2.0 * ncfCalcKN * x2Cm) / denom : 0.0;
        final double s2 =
            x2Cm > 0 ? alphaE * sigmaCKNcm2 * (x2Cm - d2) / x2Cm : 0.0;
        sigmaS1KNcm2 =
            x2Cm > 0 ? -alphaE * sigmaCKNcm2 * (dCm - x2Cm) / x2Cm : 0.0;
        sigmaS2Text = (s2 * 10.0).toStringAsFixed(2);
      } else {
        final double v = 0.5 * hCm - ei;
        final double ma = -(bwCm * v * v) / 3.0 +
            0.5 * bwCm * (hCm - v) * (hCm - v) +
            as1Cm2 * (dCm - v) * alphaE -
            as2Cm2 * (v - d2) * alphaE;
        final double ia = (bwCm * pow(v, 3)) / 3.0 +
            (bwCm * pow(hCm - v, 3)) / 3.0 +
            alphaE * as1Cm2 * pow(dCm - v, 2) +
            alphaE * as2Cm2 * pow(v - d2, 2);
        final double p = ma.abs() > 1e-9 ? ia / ma : 0.0;
        x2Cm = p + v;
        final double mn = (bwCm * hCm + alphaE * (as1Cm2 + as2Cm2)) * p - ma;
        sigmaCKNcm2 = mn.abs() > 1e-9 ? (ncfCalcKN / mn) * x2Cm : 0.0;
        final double s2 =
            x2Cm > 0 ? alphaE * sigmaCKNcm2 * (x2Cm - d2) / x2Cm : 0.0;
        sigmaS1KNcm2 =
            x2Cm > 0 ? -alphaE * sigmaCKNcm2 * (dCm - x2Cm) / x2Cm : 0.0;
        sigmaS2Text = (s2 * 10.0).toStringAsFixed(2);
      }
    } else if (caso == 'Flexo Tração' && ncfCalcKN.abs() > 1e-9) {
      final double ei = mcfKNcm / ncfCalcKN.abs();
      final double f = ei - 0.5 * hCm + d2;
      final double denomFLim = d2 * as2Cm2 + dCm * as1Cm2;
      final double fLim =
          denomFLim.abs() > 1e-9 ? -(c2 * d2 * as2Cm2) / denomFLim : 0.0;
      final double eLim = fLim + 0.5 * hCm - d2;

      if (ei >= eLim) {
        x2Cm = _bissecao(
          (x) {
            final term1 = -bwCm * x * x * (f - x / 3.0 + d2);
            final term2 = -2.0 * alphaE * as2Cm2 * (x - d2) * f;
            final term3 = 2.0 * alphaE * as1Cm2 * (dCm - x) * (f + c2);
            return term1 + term2 + term3;
          },
          0.01,
          hCm,
        );
        final double denom = -bwCm * x2Cm * x2Cm -
            2.0 * alphaE * as2Cm2 * (x2Cm - d2) +
            2.0 * alphaE * as1Cm2 * (dCm - x2Cm);
        sigmaCKNcm2 =
            denom.abs() > 1e-9 ? (-2.0 * ncfCalcKN * x2Cm) / denom : 0.0;
        final double s2 =
            x2Cm > 0 ? alphaE * sigmaCKNcm2 * (x2Cm - d2) / x2Cm : 0.0;
        sigmaS1KNcm2 =
            x2Cm > 0 ? -alphaE * sigmaCKNcm2 * (dCm - x2Cm) / x2Cm : 0.0;
        sigmaS2Text = (s2 * 10.0).toStringAsFixed(2);
      } else {
        final double denomX = as2Cm2 * f + as2Cm2 * c2 + as1Cm2 * f;
        x2Cm = denomX.abs() > 1e-9
            ? (as2Cm2 * f * d2 + as2Cm2 * c2 * d2 + as1Cm2 * f * dCm) / denomX
            : 0.0;
        sigmaCKNcm2 = 0.0;
        final double s2 =
            (as2Cm2 * c2).abs() > 1e-9 ? -(ncfCalcKN * f) / (as2Cm2 * c2) : 0.0;
        sigmaS1KNcm2 =
            (d2 - x2Cm).abs() > 1e-9 ? s2 * (dCm - x2Cm) / (d2 - x2Cm) : 0.0;
        sigmaS2Text = (s2 * 10.0).toStringAsFixed(2);
      }
    } else {
      // Flexão Simples
      final bool isMesaComprimida =
          (geo == 'Seção Tê' && mskKNm >= 0) ||
          (geo == 'Seção Tê Invertido' && mskKNm < 0) ||
          (geo == 'Seção I');

      if (fissurada) {
        if (isMesaComprimida && bfCm > 0) {
          double a = 0.5 * bfCm;
          double b = alphaE * as1Cm2;
          double c = -alphaE * as1Cm2 * dCm;
          double delta = max(0.0, b * b - 4.0 * a * c);
          x2Cm = (-b + sqrt(delta)) / (2.0 * a);
          i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 +
              alphaE * as1Cm2 * pow(dCm - x2Cm, 2);

          if (x2Cm > hfCm && bwCm > 0) {
            a = 0.5 * bwCm;
            b = alphaE * as1Cm2 + (bfCm - bwCm) * hfCm;
            c = -((bfCm - bwCm) * hfCm * hfCm / 2.0 + alphaE * as1Cm2 * dCm);
            delta = max(0.0, b * b - 4.0 * a * c);
            x2Cm = (-b + sqrt(delta)) / (2.0 * a);
            i2Cm4 = (bfCm * pow(x2Cm, 3)) / 3.0 -
                ((bfCm - bwCm) * pow(x2Cm - hfCm, 3)) / 3.0 +
                alphaE * as1Cm2 * pow(dCm - x2Cm, 2);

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
          final b = alphaE * as1Cm2;
          final c = -alphaE * as1Cm2 * dCm;
          final delta = max(0.0, b * b - 4.0 * a * c);
          x2Cm = (-b + sqrt(delta)) / (2.0 * a);
          i2Cm4 = (bwCm * pow(x2Cm, 3)) / 3.0 +
              alphaE * as1Cm2 * pow(dCm - x2Cm, 2);
          final y = x2Cm * (2.0 / 3.0);
          z2Cm = dCm - x2Cm + y;
          sc = 'Seção Retangular';
        }
      } else {
        i2Cm4 = i0Cm4;
        x2Cm = ycgCm;
        final y = x2Cm * (2.0 / 3.0);
        z2Cm = dCm - x2Cm + y;
        sc = geo;
      }

      final fydKNcm2 = fydMPa / 10.0;
      final s1Calc = (z2Cm * as1Cm2) > 0 ? mcfKNcm / (z2Cm * as1Cm2) : 0.0;
      sigmaS1KNcm2 = s1Calc >= fydKNcm2 ? fydKNcm2 : s1Calc;
      sigmaS2Text = 'Não considera armadura de compressão';
      sigmaCKNcm2 = i2Cm4 > 0 ? (mcfKNcm * x2Cm) / i2Cm4 : 0.0;
    }

    final double sigmaCMPa = sigmaCKNcm2 * 10.0;
    final double sigmaS1MPa = sigmaS1KNcm2 * 10.0;

    // 4. Propriedades da camada
    CamadaAlojamento? cam;
    if (camadasTracionadasAtivas.isNotEmpty) {
      cam = camadasTracionadasAtivas.firstWhere(
        (c) => c.camada == camadaSel,
        orElse: () => camadasTracionadasAtivas.first,
      );
    }

    final double phiWkMm = cam?.phiMm ?? 0.0;
    final bool isConjunto = tipoVerificacao == 'Conjunto';
    final double asICm2 = isConjunto ? as1Cm2 : (cam?.asCm2 ?? 0.0);
    final double acrICm2 = isConjunto ? acrTotalCm2 : (cam?.acrCm2 ?? 0.0);
    final double rhoRi = acrICm2 > 0 ? asICm2 / acrICm2 : 0.0;
    final double rhoRiPercent = rhoRi * 100.0;

    final double epsS1 = esMPa > 0 ? sigmaS1MPa / esMPa : 0.0;
    final double ycWkCm = cam?.yInternoCm ?? 0.0;
    final double sigmaSiMPa = isConjunto
        ? sigmaS1MPa
        : ((dCm - x2Cm).abs() > 1e-9
            ? (epsS1 / (dCm - x2Cm)) * (hCm - x2Cm - ycWkCm) * esMPa
            : 0.0);

    // 5. Verificação da abertura de fissuras
    double wk1Mm = 0.0;
    double wk2Mm = 0.0;
    double wkMm = 0.0;

    if (!fissurada || sigmaSiMPa <= 0.0) {
      wk1Mm = 0.0;
      wk2Mm = 0.0;
      wkMm = 0.0;
    } else if (phiWkMm > 0 && eta1 > 0 && esMPa > 0 && fctmMPa > 0) {
      wk1Mm = (phiWkMm / (12.5 * eta1)) *
          (sigmaSiMPa / esMPa) *
          ((3.0 * sigmaSiMPa) / fctmMPa);
      wk2Mm = rhoRi > 0
          ? (phiWkMm / (12.5 * eta1)) *
              (sigmaSiMPa / esMPa) *
              ((4.0 / rhoRi) + 45.0)
          : 0.0;
      wkMm = min(wk1Mm, wk2Mm);
    }

    final String conclusao;
    if (fissurada) {
      conclusao = wkMm > wkLimMm
          ? 'Limite de fissuração não atendido'
          : 'Limite de fissuração atendido';
    } else {
      conclusao = 'Seção não fissurada';
    }

    return ResultadosFissuracao(
      caso: caso,
      alphaMr: alphaMr,
      mrKNm: mrKNm,
      sigmaRMPa: sigmaRMPa,
      sigmaCfMPa: sigmaCfMPa,
      fissurada: fissurada,
      estadoSecao: estadoSecao,
      x2Cm: x2Cm,
      i2Cm4: i2Cm4,
      z2Cm: z2Cm,
      classificacaoSecao: sc,
      sigmaCMPa: sigmaCMPa,
      sigmaS2Text: sigmaS2Text,
      sigmaS1MPa: sigmaS1MPa,
      phiWkMm: phiWkMm,
      asICm2: asICm2,
      acrICm2: acrICm2,
      rhoRiPercent: rhoRiPercent,
      epsS1PorMil: epsS1 * 1000.0,
      ycWkCm: ycWkCm,
      sigmaSiMPa: sigmaSiMPa,
      wk1Mm: wk1Mm,
      wk2Mm: wk2Mm,
      conclusao: conclusao,
    );
  }
}