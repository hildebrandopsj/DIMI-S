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
  final double epsS1d; // adimensional (mm/mm)
  final double epsS2d;
  final bool erroDeformacao;
  final double sigmaS1dMPa;
  final double sigmaS2dMPa;
  final double alpha1;
  final double alpha2;
  final double rho1;
  final double rho2;

  // Armaduras (cm²)
  final String tipoArmacao;
  final double as1;
  final double as2;
  final double asMin;
  final double asMinRho;
  final double rhoMinCalc; // As,min / Ac
  final double asMax;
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
    required this.asMin,
    required this.asMinRho,
    required this.rhoMinCalc,
    required this.asMax,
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
      // Mantém sinal negativo na tração
      return (eps.abs() * esMPa > fydMPa) ? -fydMPa : eps * esMPa;
    }
  }

  static ResultadosFlexao calcular({
    // Entradas da aba Flexão
    required double delta,
    required double nsdKN,
    required double msdKNm,
    required bool considerarArmMinPilar,
    // Entradas da aba Materiais
    required int fck,
    required double fcdMPa,
    required double fctkSupMPa,
    required double fydMPa,
    required double esMPa,
    required double alphaC,
    required double etaC,
    required double lambda,
    required double epsC2PorMil, // ex.: 2.0
    required double epsCuPorMil, // ex.: 3.5
    required double epsYdPorMil, // ex.: -2.0704
    required double rhoMinPorCento, // ex.: 0.164
    // Entradas da aba Seção
    required String tipoElemento, // "Viga", "Laje"
    required String geo, // "Seção Tê", "Seção I", "Seção Tê Invertido", "Seção Retangular"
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
    // 1. Limite de ductilidade βlim
    final double betaLimDuct;
    if (fck <= 50) {
      betaLimDuct = delta < 0.75 ? 0.25 : 0.8 * delta - 0.35;
    } else {
      betaLimDuct = delta < 0.75 ? 0.15 : 0.8 * delta - 0.45;
    }

    // 2. Esforços e excentricidade
    final bool momentoNegativo = msdKNm < 0;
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

    final d1 = hCm - dCm;
    final d2 = dLinhaCm;

    // 3. Parâmetros adimensionais
    final fcdKNcm2 = fcdMPa / 10.0;
    final fydKNcm2 = fydMPa / 10.0;
    final fctkSupKNcm2 = fctkSupMPa / 10.0;

    final denomNu = alphaC * etaC * fcdKNcm2 * acFcn;
    final nu = denomNu > 0 ? nsdKN / denomNu : 0.0;
    final mu = (denomNu > 0 && hCm > 0) ? msdKNcm / (denomNu * hCm) : 0.0;

    final betaF = hCm > 0 ? hfCm / hCm : 0.0;
    final betaW = bwCm > 0 ? bfCm / bwCm : 1.0;

    final e1Cm = ycgEfetivo - (hCm - dCm);
    final e2Cm = hCm - ycgEfetivo - dLinhaCm;

    final betaE1 = hCm > 0 ? e1Cm / hCm : 0.0;
    final betaE2 = hCm > 0 ? e2Cm / hCm : 0.0;
    final delta1 = hCm > 0 ? d1 / hCm : 0.0;
    final delta2 = hCm > 0 ? d2 / hCm : 0.0;

    // 4. Limites de linha neutra e domínios
    final betaXLim = hCm > 0 ? betaLimDuct * (dCm / hCm) : 0.0;
    final betaYLim = _round(betaXLim * lambda, 3);
    final yLimCm = betaYLim * hCm;

    final epsC2 = epsC2PorMil / 1000.0;
    final epsCu = epsCuPorMil / 1000.0;
    final epsYdAbs = (epsYdPorMil / 1000.0).abs();

    final beta23 = hCm > 0 ? (epsCu / (epsCu + 0.01)) * (dCm / hCm) : 0.0;
    final beta34 = hCm > 0 ? (epsCu / (epsCu + epsYdAbs)) * (dCm / hCm) : 0.0;

    // 5. Funções β(y) e β'(y)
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

    // 6. Limites entre as zonas
    final betaFuncLim = betaFn(yLimCm);
    final betaLinhaLim = betaLinhaFn(yLimCm);

    final muAB = betaE2 * nu + delta2 - betaLinhaFn(hCm);
    final muBC = betaE2 * nu + betaFuncLim * delta2 - betaLinhaLim;
    final muCD = -betaE1 * nu + betaFuncLim * (1.0 - delta1) - betaLinhaLim;
    final muB = betaFuncLim * (betaE2 + delta2) - betaLinhaLim;
    final muDE = -betaE1 * nu;

    final yBO = _bissecao(betaFn, 0.0, hCm, nu);
    final muBO = nu * (betaE2 + delta2) - betaLinhaFn(yBO);
    final muDO = muBO;

    // 7. Determinação da zona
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

    // 8. Cálculo da linha neutra (y e x) por bisseção
    double yCm = 0.0;
    if (zona == 'A') {
      yCm = hCm;
    } else if (zona == 'B') {
      final alvo = betaE2 * nu - mu;
      yCm = _bissecao(
        (y) => betaLinhaFn(y) - betaFn(y) * delta2,
        yLimCm.clamp(0.0, hCm),
        hCm,
        alvo,
      );
    } else if (zona == 'C') {
      yCm = yLimCm;
    } else if (zona == 'D') {
      final alvo = betaE1 * nu + mu;
      yCm = _bissecao(
        (y) => betaFn(y) * (1.0 - delta1) - betaLinhaFn(y),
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

    // 9. Deformação nas armaduras (εs1d e εs2d)
    double epsS1d = 0.0;
    double epsS2d = 0.0;
    bool erroDeformacao = false;

    if (zona == 'A') {
      epsS1d = epsC2;
      epsS2d = epsC2;
    } else if (zona == 'B') {
      if (betaX > 1.0) {
        epsS2d = epsC2 * (betaX - delta2) / (betaX - ((epsCu - epsC2) / epsCu));
        epsS1d = 0.0;
      } else if (betaY >= betaYLim && betaY <= lambda) {
        epsS2d = betaX != 0 ? epsCu * (betaX - delta2) / betaX : 0.0;
        epsS1d = 0.0;
      } else {
        erroDeformacao = true;
      }
    } else if (zona == 'C') {
      epsS2d = betaX != 0 ? epsCu * (betaX - delta2) / betaX : 0.0;
      epsS1d = betaX != 0 ? epsCu * (betaX - 1.0 + delta1) / betaX : 0.0;
    } else if (zona == 'D') {
      if (betaX >= beta23 && betaX <= betaXLim) {
        epsS2d = 0.0;
        epsS1d = betaX != 0 ? epsCu * (betaX - 1.0 + delta1) / betaX : 0.0;
      } else if (betaX >= 0 && betaX <= beta23) {
        epsS2d = 0.0;
        epsS1d = -0.01; // -10‰
      } else {
        erroDeformacao = true;
      }
    } else if (zona == 'E') {
      epsS2d = -0.01; // -10‰
      epsS1d = -0.01; // -10‰
    }

    // 10. Tensões nas armaduras e taxas ρ1, ρ2
    final sigmaS1dMPa = _calcularSigmaS(epsS1d, esMPa, fydMPa);
    final sigmaS2dMPa = _calcularSigmaS(epsS2d, esMPa, fydMPa);
    final sigmaCdMPa = alphaC * etaC * fcdMPa;

    final alpha1 = sigmaCdMPa > 0 ? sigmaS1dMPa / sigmaCdMPa : 0.0;
    final alpha2 = sigmaCdMPa > 0 ? sigmaS2dMPa / sigmaCdMPa : 0.0;

    final denomRho = betaE2 + betaE1;
    final rho1 = (alpha1 == 0 || denomRho == 0)
        ? 0.0
        : (betaE2 * nu - mu - betaLinhaFn(yCm) + betaFn(yCm) * delta2) /
            (alpha1 * denomRho);

    final rho2 = (alpha2 == 0 || denomRho == 0)
        ? 0.0
        : (betaE1 * nu + mu + betaLinhaFn(yCm) - betaFn(yCm) * (1.0 - delta1)) /
            (alpha2 * denomRho);

    final as1 = acFcn * rho1;
    final as2 = acFcn * rho2;
    final tipoArmacao = as2 > 1e-4 ? 'Armadura Dupla' : 'Armadura Simples';

    // 11. Função x(M#, b#) para momento mínimo
    double xDeMomento(double mKNcm, double bCm) {
      if (mKNcm <= 0 || bCm <= 0 || dCm <= 0 || lambda <= 0) return 0.0;
      final invLambda = 1.0 / lambda;
      final denom =
          0.50 * alphaC * etaC * bCm * fcdKNcm2 * dCm * dCm * lambda * lambda;
      final termo = (invLambda * invLambda) - (denom > 0 ? mKNcm / denom : 0.0);
      return dCm * (invLambda - sqrt(max(0.0, termo)));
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
        final mCwdMin = msdMinKNcm - rCfdMin * (dCm - hfCm / 2.0);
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
    final asMax = 0.04 * acCm2; // Limite para As1 + As2 fora de emendas

    // 12. Armadura de pele (exigida para Viga com h > 60 cm, por face)
    final double asPele;
    if (tipoElemento == 'Viga' && hCm > 60.0) {
      final asPeleArea = 0.001 * acRCm2; // 0,1% * (bw * h) (cm²)
      final asPeleLimite = 5.0 * (hCm / 100.0); // 5 cm²/m * h(m) (cm²)
      asPele = asPeleArea > asPeleLimite ? asPeleLimite : asPeleArea;
    } else {
      asPele = 0.0;
    }

    // 13. Domínio de deformação e verificação de ductilidade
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
    } else if (xCm >= x34 && xCm <= dCm) {
      dominio = '4';
    } else if (xCm > dCm && xCm <= hCm) {
      dominio = '4a';
    } else if (xCm > hCm) {
      dominio = '5';
    } else if (xCm <= 0) {
      dominio = '1';
    } else {
      dominio = 'Erro';
    }

    final beta23D = dCm > 0 ? x23 / dCm : 0.0;
    final beta34D = dCm > 0 ? x34 / dCm : 0.0;
    final betaLimD = dCm > 0 ? xLim / dCm : 0.0;

    final verificacao = (dCm > 0 && (xCm / dCm) > (xLim / dCm))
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
      asMin: asMin,
      asMinRho: asMinRho,
      rhoMinCalc: rhoMinCalc,
      asMax: asMax,
      asPele: asPele,
    );
  }
}