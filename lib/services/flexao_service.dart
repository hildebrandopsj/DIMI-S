import 'dart:math';

class ResultadosFlexao {
  // Esforços e adimensionais
  final double msdAbsKNm;
  final double msdMinKNm;
  final double eCm;
  final double nu;
  final double mu;
  final double betaF;
  final double betaW;
  final double e1Cm;
  final double e2Cm;
  final double betaE1;
  final double betaE2;
  final double delta1;
  final double delta2;

  // Linha neutra, domínios e verificação
  final String sc;
  final double betaLimDuct;
  final double betaXLim;
  final double betaYLim;
  final double yLimCm;
  final double beta23D; // x23 / d (β 2/3 exibido)
  final double beta34D; // x34 / d (β 3/4 exibido)
  final double betaLimD; // xlim / d (β lim exibido)
  final double yCm;
  final double xCm;
  final double betaX; // x / h
  final String dominio;
  final String zona;
  final String verificacao;

  // Deformações e tensões nas armaduras
  final double epsS1d; // Face inferior (mm/mm)
  final double epsS2d; // Face superior (mm/mm)
  final bool erroDeformacao;
  final double sigmaS1dMPa; // Face inferior (MPa)
  final double sigmaS2dMPa; // Face superior (MPa)
  final double alpha1;
  final double alpha2;
  final double rho1;
  final double rho2;

  // Armaduras (cm²)
  final String tipoArmacao;
  final double as1; // Face inferior (calculada)
  final double as2; // Face superior (calculada)
  final double as1Efetivo; // Face inferior (com critério de armadura mínima)
  final double as2Efetivo; // Face superior (com critério de armadura mínima)
  final double asMin;
  final double asMinRho;
  final double rhoMinCalc; // As,min / Ac
  final double asMax;
  final bool alertaAsMax;
  final double asPele;

  const ResultadosFlexao({
    required this.msdAbsKNm,
    required this.msdMinKNm,
    required this.eCm,
    required this.nu,
    required this.mu,
    required this.betaF,
    required this.betaW,
    required this.e1Cm,
    required this.e2Cm,
    required this.betaE1,
    required this.betaE2,
    required this.delta1,
    required this.delta2,
    required this.sc,
    required this.betaLimDuct,
    required this.betaXLim,
    required this.betaYLim,
    required this.yLimCm,
    required this.beta23D,
    required this.beta34D,
    required this.betaLimD,
    required this.yCm,
    required this.xCm,
    required this.betaX,
    required this.dominio,
    required this.zona,
    required this.verificacao,
    required this.epsS1d,
    required this.epsS2d,
    required this.erroDeformacao,
    required this.sigmaS1dMPa,
    required this.sigmaS2dMPa,
    required this.alpha1,
    required this.alpha2,
    required this.rho1,
    required this.rho2,
    required this.tipoArmacao,
    required this.as1,
    required this.as2,
    required this.as1Efetivo,
    required this.as2Efetivo,
    required this.asMin,
    required this.asMinRho,
    required this.rhoMinCalc,
    required this.asMax,
    required this.alertaAsMax,
    required this.asPele,
  });
}

class FlexaoService {
  static double _round(double valor, int casas) {
    final fator = pow(10.0, casas);
    return (valor * fator).roundToDouble() / fator;
  }

  static double _bissecao(
    double Function(double) f,
    double lo,
    double hi,
    double alvo,
  ) {
    if (alvo <= f(lo)) return lo;
    if (alvo >= f(hi)) return hi;
    double a = lo;
    double b = hi;
    for (int i = 0; i < 60; i++) {
      final mid = (a + b) * 0.5;
      if (f(mid) < alvo) {
        a = mid;
      } else {
        b = mid;
      }
    }
    return (a + b) * 0.5;
  }

  static double _calcularSigmaS(double eps, double esMPa, double fydMPa) {
    if (eps > 0) {
      return (eps.abs() * esMPa > fydMPa) ? fydMPa : eps * esMPa;
    } else {
      return (eps.abs() * esMPa > fydMPa) ? -fydMPa : eps * esMPa;
    }
  }

  static ResultadosFlexao calcular({
    required double delta,
    required double nsdKN,
    required double msdKNm,
    required bool considerarArmMinPilar,
    required int fck,
    required double fcdMPa,
    required double fctkSupMPa,
    required double fydMPa,
    required double esMPa,
    required double alphaC,
    required double etaC,
    required double lambda,
    required double epsC2PorMil,
    required double epsCuPorMil,
    required double epsYdPorMil,
    required double rhoMinPorCento,
    required String tipoElemento,
    required String geo,
    required double bwCm,
    required double bfCm,
    required double hCm,
    required double hfCm,
    required double dCm,
    required double dLinhaCm,
    required double acCm2,
    required double acRCm2,
    required double ycgCm,
    required double ycgRCm,
    required double w0SupCm3,
    required double w0InfCm3,
  }) {
    final double betaLimDuct;
    if (fck <= 50) {
      betaLimDuct = delta < 0.75 ? 0.25 : 0.8 * delta - 0.35;
    } else {
      betaLimDuct = delta < 0.75 ? 0.15 : 0.8 * delta - 0.45;
    }

    final bool momentoNegativo = msdKNm < 0;
    final bool espelharFaces = momentoNegativo;
    final msdAbsKNm = msdKNm.abs();
    final msdKNcm = msdAbsKNm * 100.0;
    final eCm = nsdKN == 0 ? 0.0 : msdKNcm / nsdKN;

    final bool isSecaoTe = geo == 'Seção Tê';
    final bool isSecaoTeInv = geo == 'Seção Tê Invertido';
    final bool isSecaoI = geo == 'Seção I';

    final bool isTeMesaComprimida = isSecaoTe && !momentoNegativo;
    final bool isTeInvMesaComprimida = isSecaoTeInv && momentoNegativo;
    final bool isTeEfetiva = isTeMesaComprimida || isTeInvMesaComprimida;
    final bool isMesaComprimida = isTeEfetiva || isSecaoI;

    final acFcn = isMesaComprimida ? acCm2 : acRCm2;
    final double ycgEfetivo = isSecaoI
        ? ycgCm
        : (isTeMesaComprimida
            ? ycgCm
            : (isTeInvMesaComprimida ? (hCm - ycgCm) : ycgRCm));

    final dInf = (hCm - dCm).clamp(0.0, hCm);
    final dSup = dLinhaCm.clamp(0.0, hCm);

    final d1 = dInf;
    final d2 = dSup;

    final dTracaoCalc = espelharFaces ? dSup : dInf;
    final dCompressaoCalc = espelharFaces ? dInf : dSup;
    final dUtilCalc = espelharFaces ? (hCm - dSup).clamp(0.0, hCm) : dCm;
    final ycgCalc = espelharFaces ? (hCm - ycgEfetivo) : ycgEfetivo;

    final fcdKNcm2 = fcdMPa / 10.0;
    final fydKNcm2 = fydMPa / 10.0;
    final fctkSupKNcm2 = fctkSupMPa / 10.0;

    final denomNu = alphaC * etaC * fcdKNcm2 * acFcn;
    final nu = denomNu > 0 ? nsdKN / denomNu : 0.0;
    final mu = (denomNu > 0 && hCm > 0) ? msdKNcm / (denomNu * hCm) : 0.0;

    final betaF = hCm > 0 ? hfCm / hCm : 0.0;
    final betaW = bwCm > 0 ? bfCm / bwCm : 1.0;

    final e1Cm = ycgEfetivo - d1;
    final e2Cm = (hCm - ycgEfetivo) - d2;

    final betaE1 = hCm > 0 ? e1Cm / hCm : 0.0;
    final betaE2 = hCm > 0 ? e2Cm / hCm : 0.0;
    final delta1 = hCm > 0 ? d1 / hCm : 0.0;
    final delta2 = hCm > 0 ? d2 / hCm : 0.0;

    final e1Calc = ycgCalc - dTracaoCalc;
    final e2Calc = (hCm - ycgCalc) - dCompressaoCalc;
    final betaE1Calc = hCm > 0 ? e1Calc / hCm : 0.0;
    final betaE2Calc = hCm > 0 ? e2Calc / hCm : 0.0;
    final delta1Calc = hCm > 0 ? dTracaoCalc / hCm : 0.0;
    final delta2Calc = hCm > 0 ? dCompressaoCalc / hCm : 0.0;

    final betaXLim = hCm > 0 ? betaLimDuct * (dUtilCalc / hCm) : 0.0;
    final betaYLim = _round(betaXLim * lambda, 3);
    final yLimCm = betaYLim * hCm;

    final epsC2 = epsC2PorMil / 1000.0;
    final epsCu = epsCuPorMil / 1000.0;
    final epsYdAbs = (epsYdPorMil / 1000.0).abs();

    final beta23 = hCm > 0 ? (epsCu / (epsCu + 0.01)) * (dUtilCalc / hCm) : 0.0;
    final beta34 = hCm > 0 ? (epsCu / (epsCu + epsYdAbs)) * (dUtilCalc / hCm) : 0.0;

    final String sc;
    if (isSecaoI) {
      sc = 'Seção I';
    } else if (isTeMesaComprimida) {
      sc = 'Seção Tê';
    } else if (isTeInvMesaComprimida) {
      sc = 'Seção Tê Invertido';
    } else if ((isSecaoTe && momentoNegativo) ||
        (isSecaoTeInv && !momentoNegativo)) {
      sc = 'Seção Retangular (mesa tracionada)';
    } else {
      sc = 'Seção Retangular';
    }

    double betaYFn(double y) => hCm > 0 ? y / hCm : 0.0;
    double betaXFn(double x) => hCm > 0 ? x / hCm : 0.0;

    double betaFn(double y) {
      final by = betaYFn(y);
      if (isSecaoI) {
        final denom = 1.0 + 2.0 * (betaW - 1.0) * betaF;
        if (y >= 0 && y <= hfCm) {
          return (betaW * by) / denom;
        } else if (y <= hCm - hfCm) {
          return (by + (betaW - 1.0) * betaF) / denom;
        } else {
          return 1.0 - (betaW * (1.0 - by)) / denom;
        }
      } else if (isTeEfetiva) {
        final denom = 1.0 + (betaW - 1.0) * betaF;
        if (y >= 0 && y <= hfCm) {
          return (betaW * by) / denom;
        } else {
          return (by + (betaW - 1.0) * betaF) / denom;
        }
      } else {
        return by;
      }
    }

    double betaLinhaFn(double y) {
      final by = betaYFn(y);
      if (isSecaoI) {
        final denom = 1.0 + 2.0 * (betaW - 1.0) * betaF;
        if (y >= 0 && y <= hfCm) {
          return (betaFn(y) * by) / 2.0;
        } else if (y <= hCm - hfCm) {
          return (by * by + (betaW - 1.0) * betaF * betaF) / (2.0 * denom);
        } else {
          return 0.5 - (betaW * (1.0 - by * by)) / (2.0 * denom);
        }
      } else if (isTeEfetiva) {
        final denom = 1.0 + (betaW - 1.0) * betaF;
        if (y >= 0 && y <= hfCm) {
          return (betaFn(y) * by) / 2.0;
        } else {
          return (by * by + (betaW - 1.0) * betaF * betaF) / (2.0 * denom);
        }
      } else {
        return (by * by) / 2.0;
      }
    }

    final betaFuncLim = betaFn(yLimCm);
    final betaLinhaLim = betaLinhaFn(yLimCm);

    final muAB = betaE2Calc * nu + delta2Calc - betaLinhaFn(hCm);
    final muBC = betaE2Calc * nu + betaFuncLim * delta2Calc - betaLinhaLim;
    final muCD = -betaE1Calc * nu + betaFuncLim * (1.0 - delta1Calc) - betaLinhaLim;
    final muB = betaFuncLim * (betaE2Calc + delta2Calc) - betaLinhaLim;
    final muDE = -betaE1Calc * nu;

    final yBO = _bissecao(betaFn, 0.0, hCm, nu);
    final muBO = nu * (betaE2Calc + delta2Calc) - betaLinhaFn(yBO);
    final muDO = muBO;

    final String zona;
    if (nu < 0) {
      if (mu >= muCD) {
        zona = 'C';
      } else if (mu > muDE && mu < muCD) {
        zona = 'D';
      } else {
        zona = 'E';
      }
    } else if (nu == 0) {
      zona = mu >= muCD ? 'C' : 'D';
    } else if (nu > 0 && nu < betaFuncLim) {
      if (mu >= muCD) {
        zona = 'C';
      } else if (mu > muDO && mu < muCD) {
        zona = 'D';
      } else {
        zona = 'O';
      }
    } else if (nu == betaFuncLim) {
      zona = mu >= muB ? 'B' : 'O';
    } else if (nu > betaFuncLim && nu < 1.0) {
      if (mu >= muBC) {
        zona = 'C';
      } else if (mu > muBO && mu < muBC) {
        zona = 'B';
      } else {
        zona = 'O';
      }
    } else if (nu == 1.0) {
      zona = mu >= muBC ? 'C' : 'B';
    } else {
      if (mu >= muBC) {
        zona = 'C';
      } else if (mu > muAB && mu < muBC) {
        zona = 'B';
      } else {
        zona = 'A';
      }
    }

    double yCm = 0.0;
    if (zona == 'A') {
      yCm = hCm;
    } else if (zona == 'B') {
      final alvo = betaE2Calc * nu - mu;
      yCm = _bissecao(
        (y) => betaLinhaFn(y) - betaFn(y) * delta2Calc,
        yLimCm.clamp(0.0, hCm),
        hCm,
        alvo,
      );
    } else if (zona == 'C') {
      yCm = yLimCm;
    } else if (zona == 'D') {
      final alvo = betaE1Calc * nu + mu;
      yCm = _bissecao(
        (y) => betaFn(y) * (1.0 - delta1Calc) - betaLinhaFn(y),
        0.0,
        yLimCm.clamp(0.0, hCm),
        alvo,
      );
    } else {
      yCm = 0.0;
    }

    final xCm = lambda > 0 ? yCm / lambda : 0.0;
    final betaX = betaXFn(xCm);
    final betaY = betaYFn(yCm);

    double eps1Calc = 0.0;
    double eps2Calc = 0.0;
    bool erroDeformacao = false;

    if (zona == 'A') {
      eps1Calc = epsC2;
      eps2Calc = epsC2;
    } else if (zona == 'B') {
      if (betaX > 1.0) {
        eps1Calc = epsC2 * (betaX - delta1Calc) / (betaX - ((epsCu - epsC2) / epsCu));
        eps2Calc = epsC2;
      } else if (betaY >= betaYLim && betaY <= lambda) {
        eps1Calc = betaX != 0 ? epsCu * (betaX - (1.0 - delta1Calc)) / betaX : 0.0;
        eps2Calc = betaX != 0 ? epsCu * (betaX - delta2Calc) / betaX : 0.0;
      } else {
        erroDeformacao = true;
      }
    } else if (zona == 'C') {
      eps2Calc = betaX != 0 ? epsCu * (betaX - delta2Calc) / betaX : 0.0;
      eps1Calc = betaX != 0 ? epsCu * (betaX - (1.0 - delta1Calc)) / betaX : 0.0;
    } else if (zona == 'D') {
      if (betaX >= beta23 && betaX <= betaXLim) {
        eps2Calc = betaX != 0 ? epsCu * (betaX - delta2Calc) / betaX : 0.0;
        eps1Calc = betaX != 0 ? epsCu * (betaX - (1.0 - delta1Calc)) / betaX : 0.0;
      } else if (betaX >= 0 && betaX <= beta23) {
        eps2Calc = 0.0;
        eps1Calc = -0.01;
      } else {
        erroDeformacao = true;
      }
    } else if (zona == 'E') {
      eps2Calc = -0.01;
      eps1Calc = -0.01;
    }

    final sigma1CalcMPa = _calcularSigmaS(eps1Calc, esMPa, fydMPa);
    final sigma2CalcMPa = _calcularSigmaS(eps2Calc, esMPa, fydMPa);
    final sigmaCdMPa = alphaC * etaC * fcdMPa;

    final alpha1Calc = sigmaCdMPa > 0 ? sigma1CalcMPa / sigmaCdMPa : 0.0;
    final alpha2Calc = sigmaCdMPa > 0 ? sigma2CalcMPa / sigmaCdMPa : 0.0;

    final alpha1Eq = alpha1Calc.abs();
    final alpha2Eq = alpha2Calc.abs();

    final denomRho = betaE2Calc + betaE1Calc;
    final numRho1 =
        (betaE2Calc * nu - mu - betaLinhaFn(yCm) + betaFn(yCm) * (1.0 - delta1Calc)).abs();
    final numRho2 =
        (betaE1Calc * nu + mu + betaLinhaFn(yCm) - betaFn(yCm) * delta2Calc).abs();

    final rho1Calc = (alpha1Eq == 0 || denomRho == 0)
        ? 0.0
        : numRho1 / (alpha1Eq * denomRho);

    final rho2Calc = (alpha2Eq == 0 || denomRho == 0)
        ? 0.0
        : numRho2 / (alpha2Eq * denomRho);

    final epsS1d = espelharFaces ? eps2Calc : eps1Calc;
    final epsS2d = espelharFaces ? eps1Calc : eps2Calc;
    final sigmaS1dMPa = espelharFaces ? sigma2CalcMPa : sigma1CalcMPa;
    final sigmaS2dMPa = espelharFaces ? sigma1CalcMPa : sigma2CalcMPa;
    final alpha1 = espelharFaces ? alpha2Calc : alpha1Calc;
    final alpha2 = espelharFaces ? alpha1Calc : alpha2Calc;
    final rho1 = espelharFaces ? rho2Calc : rho1Calc;
    final rho2 = espelharFaces ? rho1Calc : rho2Calc;

    double as1Calc = acFcn * rho1;
    double as2Calc = acFcn * rho2;

    // Equilíbrio direto para flexão simples (nsdKN == 0) quando rho1/rho2 colapsam
    if (nsdKN == 0 && msdAbsKNm > 0 && fydKNcm2 > 0) {
      final yRef = yCm > 0 ? yCm : yLimCm;
      final z = max(0.5 * dUtilCalc, dUtilCalc - 0.5 * min(yRef, hfCm > 0 ? hfCm : yRef));
      final asSimples = z > 0 ? msdKNcm / (fydKNcm2 * z) : 0.0;
      if (!momentoNegativo && as1Calc <= 1e-4) {
        as1Calc = asSimples;
      } else if (momentoNegativo && as2Calc <= 1e-4) {
        as2Calc = asSimples;
      }
    }

    final as1 = as1Calc;
    final as2 = as2Calc;
    final tipoArmacao = (as1 > 1e-4 && as2 > 1e-4)
        ? 'Armadura Dupla'
        : 'Armadura Simples';

    double xDeMomento(double mKNcm, double bCm) {
      if (mKNcm <= 0 || bCm <= 0 || dUtilCalc <= 0 || lambda <= 0) return 0.0;
      final invLambda = 1.0 / lambda;
      final denom =
          0.50 * alphaC * etaC * bCm * fcdKNcm2 * dUtilCalc * dUtilCalc * lambda * lambda;
      final termo = (invLambda * invLambda) - (denom > 0 ? mKNcm / denom : 0.0);
      return dUtilCalc * (invLambda - sqrt(max(0.0, termo)));
    }

    final w0RefCm3 = momentoNegativo ? w0SupCm3 : w0InfCm3;
    final msdMinKNm = (0.8 * w0RefCm3 * fctkSupKNcm2) / 100.0;
    final msdMinKNcm = msdMinKNm * 100.0;

    double rCwdMin = 0.0;
    double rCfdMin = 0.0;

    if (isMesaComprimida) {
      final xMesa = xDeMomento(msdMinKNcm, bfCm);
      if (lambda * xMesa > hfCm) {
        rCfdMin = alphaC * etaC * fcdKNcm2 * (bfCm - bwCm) * hfCm;
        final mCwdMin = msdMinKNcm - rCfdMin * (dUtilCalc - hfCm / 2.0);
        if (mCwdMin > 0) {
          final xMin = xDeMomento(mCwdMin, bwCm);
          rCwdMin = alphaC * etaC * fcdKNcm2 * bwCm * lambda * xMin;
        } else {
          rCwdMin = 0.0;
        }
      } else {
        rCwdMin = 0.0;
        rCfdMin = alphaC * etaC * fcdKNcm2 * bfCm * lambda * xMesa;
      }
    } else {
      final xMin = xDeMomento(msdMinKNcm, bwCm);
      rCwdMin = alphaC * etaC * fcdKNcm2 * bwCm * lambda * xMin;
      rCfdMin = 0.0;
    }

    final rSdMin = rCwdMin + rCfdMin;
    final asMinPilar = (considerarArmMinPilar && nsdKN > 0)
        ? max(0.004 * acCm2, 0.15 * nsdKN / fydKNcm2)
        : 0.0;
    final asMinRho = (rhoMinPorCento / 100.0) * acCm2;
    final asMinBase = considerarArmMinPilar
        ? max(0.0015 * acCm2, asMinPilar)
        : max(0.0015 * acCm2, asMinRho);
    final asMin = max(
      asMinBase,
      fydKNcm2 > 0 ? rSdMin / fydKNcm2 : 0.0,
    );
    final rhoMinCalc = acCm2 > 0 ? asMin / acCm2 : 0.0;
    final asMax = 0.04 * acCm2;

    final double as1Base = max(0.0, as1);
    final double as2Base = max(0.0, as2);
    final double as1Efetivo;
    final double as2Efetivo;

    if (nsdKN == 0) {
      if (momentoNegativo) {
        as1Efetivo = as1Base;
        as2Efetivo = max(as2Base, asMin);
      } else {
        as1Efetivo = max(as1Base, asMin);
        as2Efetivo = as2Base;
      }
    } else if (as1Base >= as2Base) {
      as1Efetivo = max(as1Base, asMin);
      as2Efetivo = as2Base;
    } else {
      as1Efetivo = as1Base;
      as2Efetivo = max(as2Base, asMin);
    }

    final bool alertaAsMax = (as1Efetivo + as2Efetivo) > asMax;

    final double asPele;
    if (tipoElemento == 'Viga' && hCm > 60.0) {
      final asPeleArea = 0.001 * acRCm2;
      final asPeleLimite = 5.0 * (hCm / 100.0);
      asPele = asPeleArea > asPeleLimite ? asPeleLimite : asPeleArea;
    } else {
      asPele = 0.0;
    }

    final x23 = beta23 * hCm;
    final x34 = beta34 * hCm;
    final xLim = betaXLim * hCm;

    final String dominio;
    if (xCm <= 0 && zona == 'O') {
      dominio = 'Zona O';
    } else if (xCm > 0 && xCm < x23) {
      dominio = '2';
    } else if (xCm >= x23 && xCm < x34) {
      dominio = '3';
    } else if (xCm >= x34 && xCm <= dUtilCalc) {
      dominio = '4';
    } else if (xCm > dUtilCalc && xCm <= hCm) {
      dominio = '4a';
    } else if (xCm > hCm) {
      dominio = '5';
    } else if (xCm <= 0) {
      dominio = '1';
    } else {
      dominio = 'Erro';
    }

    final beta23D = dUtilCalc > 0 ? x23 / dUtilCalc : 0.0;
    final beta34D = dUtilCalc > 0 ? x34 / dUtilCalc : 0.0;
    final betaLimD = dUtilCalc > 0 ? xLim / dUtilCalc : 0.0;

    final verificacao = (dUtilCalc > 0 && (xCm / dUtilCalc) > (xLim / dUtilCalc))
        ? 'Limite de ductilidade ultrapassado'
        : 'Ductilidade atendida';

    return ResultadosFlexao(
      msdAbsKNm: msdAbsKNm,
      msdMinKNm: msdMinKNm,
      eCm: eCm,
      nu: nu,
      mu: mu,
      betaF: betaF,
      betaW: betaW,
      e1Cm: e1Cm,
      e2Cm: e2Cm,
      betaE1: betaE1,
      betaE2: betaE2,
      delta1: delta1,
      delta2: delta2,
      sc: sc,
      betaLimDuct: betaLimDuct,
      betaXLim: betaXLim,
      betaYLim: betaYLim,
      yLimCm: yLimCm,
      beta23D: beta23D,
      beta34D: beta34D,
      betaLimD: betaLimD,
      yCm: yCm,
      xCm: xCm,
      betaX: betaX,
      dominio: dominio,
      zona: zona,
      verificacao: verificacao,
      epsS1d: epsS1d,
      epsS2d: epsS2d,
      erroDeformacao: erroDeformacao,
      sigmaS1dMPa: sigmaS1dMPa,
      sigmaS2dMPa: sigmaS2dMPa,
      alpha1: alpha1,
      alpha2: alpha2,
      rho1: rho1,
      rho2: rho2,
      tipoArmacao: tipoArmacao,
      as1: as1,
      as2: as2,
      as1Efetivo: as1Efetivo,
      as2Efetivo: as2Efetivo,
      asMin: asMin,
      asMinRho: asMinRho,
      rhoMinCalc: rhoMinCalc,
      asMax: asMax,
      alertaAsMax: alertaAsMax,
      asPele: asPele,
    );
  }
}