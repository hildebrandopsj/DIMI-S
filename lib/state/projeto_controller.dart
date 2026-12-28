import 'package:flutter/foundation.dart';
import '../services/alojamento_service.dart';
import '../services/armaduras_service.dart';
import '../services/arranjo_service.dart';
import '../services/cortante_service.dart';
import '../services/deformacao_service.dart';
import '../services/detalhamento_service.dart';
import '../services/fadiga_service.dart';
import '../services/fissuracao_service.dart';
import '../services/flexao_service.dart';
import '../services/materiais_service.dart';
import '../services/secao_service.dart';
import '../services/torcao_service.dart';

class ProjetoController extends ChangeNotifier {
  // === Materiais ===
  double gammaS = 1.15;
  double gammaC = 1.4;
  int fck = 35; // MPa
  TipoAgregado agregado = TipoAgregado.basalto;
  ClasseAco acoFyk = ClasseAco.ca50;
  ClasseAco acoFywk = ClasseAco.ca50;

  double get fyk => acoFyk.valorMPa;

  // === Seção ===
  TipoElemento tipoElemento = TipoElemento.viga;
  TipoGeometria geometria = TipoGeometria.retangular;
  double bw = 40.0; // cm
  double h = 190.0; // cm
  double bf = 0.0; // cm (zerado para seção retangular)
  double hf = 0.0; // cm (zerado para seção retangular)
  double d = 171.0; // cm
  double dLinha = 5.0; // cm
  double c = 3.5; // cm

  // === Flexão ===
  double delta = 1.0;
  double nsd = 0.0; // kN
  double msd = 11325.0; // kN·m
  bool considerarArmMinPilar = false;

  // === Cortante ===
  double vsd = 10.0; // kN
  double ncp = 0.0; // kN
  int modeloCalculo = 2;
  double theta = 30.0; // graus
  double alpha = 90.0; // graus
  bool considerarVc = true;
  String tipoArmadura = 'Estribos';
  bool usarDEfetivoCortante = false;

  // === Torção ===
  double tsd = 10.0; // kN·m
  int indiceHe = 0;

  // === Arranjo (7 camadas) ===
  List<double> phiP = [5, 5, 5, 5, 5, 5, 5];
  List<int> qtdP = [6, 6, 6, 4, 4, 4, 2];
  List<double> phiN = [5, 5, 5, 5, 5, 5, 5];
  List<int> qtdN = [0, 0, 0, 0, 0, 0, 0];

  // === Alojamento ===
  double vibradorMm = 35.0;
  Brita brita = AlojamentoService.opcoesBrita[2]; // Brita 2 (25 mm)
  int? camadaInfSel = 1;
  int? camadaSupSel;

  // === Armaduras ===
  double phiTMm = 10.0;
  int numRamos = 4;
  double espacamentoCm = 15.0;
  String get posTracionada => msd >= 0 ? 'Inferior' : 'Superior';
  double phiPeleMm = 5.0;
  int qtdPele = 3;

  // === Fissuração ===
  double nsk = 10.0; // kN
  double msk = 10.0; // kN·m
  double alphaEFiss = 15.0;
  String tipoVerifFiss = 'Conjunto';
  int? camadaFissSel = 1;
  double wkLimMm = 0.30;
  bool usarDEfetivoFissuracao = true;

  // === Deformação ===
  double mskDef = 294.21; // kN·m
  double vaoCm = 1182.3; // cm
  double limiteFlecha = 250.0;
  double flechaElastCm = 1.41; // cm
  String analiseDeformacao = 'Peça';
  double tFinalMeses = 70.0;
  double tInicialMeses = 1.0;
  bool usarDEfetivoDeformacao = true;

  // === Fadiga ===
  double mFadMax = 0.0; // kN·m
  double mFadMin = 0.0; // kN·m
  double alphaEFad = 10.0;
  double vFadMax = 0.0; // kN
  double vFadMin = 0.0; // kN
  bool usarDEfetivoFadiga = true;

  // === Detalhamento ===
  double phiAncoMm = 5.0;
  String tipoAncoragem = 'Reta';
  String condicaoConcretagem = 'Boa aderência';
  double pressaoTransversalMPa = 0.0; // MPa
  double betaAncoragem = 1.0; // As Calculado / As Efetivo
  String porcentagemEmendadas = '≤ 20';

  // =========================================================================
  // RESULTADOS CALCULADOS EM CADEIA
  // =========================================================================

  ResultadosMateriais get materiais => MateriaisService.calcular(
        gammaS: gammaS,
        gammaC: gammaC,
        fck: fck,
        agregado: agregado,
        acoFyk: acoFyk,
        acoFywk: acoFywk,
      );

  ResultadosSecao get secao => SecaoService.calcular(
        geometria: geometria,
        bw: bw,
        h: h,
        bf: bf,
        hf: hf,
      );

  double get acR => bw * h;
  double get uR => 2.0 * (bw + h);
  double get ycgR => h / 2.0;

  double get dEfetivo {
    final aloj = alojamento;
    final ycgRef = posTracionada == 'Inferior' ? aloj.ycgPCm : aloj.ycgNCm;
    if (ycgRef > 0 && h > ycgRef) {
      return h - ycgRef;
    }
    return d;
  }

  double _resolverDCm(bool usarEfetivo) => usarEfetivo ? dEfetivo : d;

  ResultadosFlexao get flexao {
    final mat = materiais;
    final sec = secao;
    return FlexaoService.calcular(
      delta: delta,
      nsdKN: nsd,
      msdKNm: msd,
      considerarArmMinPilar: considerarArmMinPilar,
      fck: fck,
      fcdMPa: mat.fcd,
      fctkSupMPa: mat.fctkSup,
      fydMPa: mat.fyd,
      esMPa: mat.es,
      alphaC: mat.alphaC,
      etaC: mat.etaC,
      lambda: mat.lambda,
      epsC2PorMil: mat.epsC2,
      epsCuPorMil: mat.epsCu,
      epsYdPorMil: mat.epsYd,
      rhoMinPorCento: mat.rhoMin,
      tipoElemento: tipoElemento.rotulo,
      geo: geometria.rotulo,
      bwCm: bw,
      bfCm: bf,
      hCm: h,
      hfCm: hf,
      dCm: d,
      dLinhaCm: dLinha,
      acCm2: sec.ac,
      acRCm2: acR,
      ycgCm: sec.ycg,
      ycgRCm: ycgR,
      w0SupCm3: sec.w0Sup,
      w0InfCm3: sec.w0Inf,
    );
  }

  ResultadosCortante get cortante {
    final mat = materiais;
    final sec = secao;
    final flx = flexao;
    return CortanteService.calcular(
      vsdKN: vsd,
      ncpKN: ncp,
      modeloCalculo: modeloCalculo,
      thetaGraus: theta,
      alphaGraus: alpha,
      considerarVc: considerarVc,
      tipoArmadura: tipoArmadura,
      gammaC: gammaC,
      gammaS: gammaS,
      fck: fck.toDouble(),
      fcdMPa: mat.fcd,
      fctmMPa: mat.fctm,
      fctdMPa: mat.fctd,
      alphaV2: mat.alphaV2,
      tipoElemento: tipoElemento.rotulo,
      dominio: flx.dominio,
      bwCm: bw,
      hCm: h,
      dCm: _resolverDCm(usarDEfetivoCortante),
      acCm2: sec.ac,
      as1Cm2: flx.as1,
    );
  }

  ResultadosArranjo get arranjo => ArranjoService.calcular(
        phiP: phiP,
        qtdP: qtdP,
        phiN: phiN,
        qtdN: qtdN,
      );

  ResultadosTorcao get torcao {
    final mat = materiais;
    final flx = flexao;
    final crt = cortante;
    final arr = arranjo;
    final thetaEfetivo = modeloCalculo == 1 ? 45.0 : theta;

    return TorcaoService.calcular(
      tsdKNm: tsd,
      indiceHe: indiceHe,
      bwCm: bw,
      hCm: h,
      acRCm2: acR,
      uCm: uR,
      cCm: c,
      phiTMm: phiTMm,
      phiLMm: arr.phiL,
      alphaV2: mat.alphaV2,
      fcdMPa: mat.fcd,
      fctmMPa: mat.fctm,
      fykMPa: mat.fyd * gammaS,
      fydMPa: mat.fyd,
      fywdMPa: crt.fywdMPa,
      thetaGraus: thetaEfetivo,
      vsdVrd2Percent: crt.vsdVrd2Percent,
      aswCm2PorM: crt.asw,
      numRamos: numRamos,
      asPeleCm2: flx.asPele,
    );
  }

  ResultadosAlojamento get alojamento => AlojamentoService.calcular(
        vibradorMm: vibradorMm,
        brita: brita,
        camadaInfSelecionada: camadaInfSel,
        camadaSupSelecionada: camadaSupSel,
        phiP: phiP,
        qtdP: qtdP,
        phiN: phiN,
        qtdN: qtdN,
        bwCm: bw,
        hCm: h,
        cCm: c,
        phiTMm: phiTMm,
        numRamos: numRamos,
      );

  ResultadosArmaduras get armaduras {
    final flx = flexao;
    final crt = cortante;
    final tor = torcao;
    final aloj = alojamento;

    return ArmadurasService.calcular(
      phiTMm: phiTMm,
      numRamos: numRamos,
      espacamentoCm: espacamentoCm,
      posTracionadaSel: posTracionada,
      phiPeleMm: phiPeleMm,
      qtdPele: qtdPele,
      geo: geometria.rotulo,
      hCm: h,
      msdKNm: msd,
      as1FCm2: flx.as1,
      as2FCm2: flx.as2,
      asMinCm2: flx.asMin,
      asPeleCm2: flx.asPele,
      sMaxCm: crt.sMax,
      aswCm2PorM: crt.asw,
      aswMinCm2PorM: crt.aswMin,
      a90Cm2PorM: tor.a90PorRamo,
      a90MinCm2PorM: tor.a90MinPorRamo,
      aslCm2PorM: tor.asl,
      aslMinCm2PorM: tor.aslMin,
      bsCm: tor.bsCm,
      hsCm: tor.hsCm,
      ueCm: tor.ueCm,
      as1RealCm2: aloj.as1RealCm2,
      as2RealCm2: aloj.as2RealCm2,
      ycgPCm: aloj.ycgPCm,
      ycgNCm: aloj.ycgNCm,
      ypMinCm: aloj.ypMinCm ?? 0.0,
      ypMaxCm: aloj.ypMaxCm ?? 0.0,
      ynMinCm: aloj.ynMinCm ?? 0.0,
      ynMaxCm: aloj.ynMaxCm ?? 0.0,
    );
  }

  ResultadosFissuracao get fissuracao {
    final mat = materiais;
    final sec = secao;
    final aloj = alojamento;
    final arm = armaduras;
    final isInf = arm.posTracionada == 'Inferior';

    return FissuracaoService.calcular(
      nskKN: nsk,
      mskKNm: msk,
      alphaE: alphaEFiss,
      tipoVerificacao: tipoVerifFiss,
      camadaSel: camadaFissSel,
      wkLimMm: wkLimMm,
      fctkInfMPa: mat.fctkInf,
      fctmMPa: mat.fctm,
      esMPa: mat.es,
      fydMPa: mat.fyd,
      geo: geometria.rotulo,
      bwCm: bw,
      bfCm: bf,
      hCm: h,
      hfCm: hf,
      dCm: _resolverDCm(usarDEfetivoFissuracao),
      dLinhaCm: arm.d2Cm > 0 ? arm.d2Cm : dLinha,
      acCm2: sec.ac,
      i0Cm4: sec.i0,
      ycgCm: sec.ycg,
      w0SupCm3: sec.w0Sup,
      w0InfCm3: sec.w0Inf,
      posTracionada: arm.posTracionada,
      as1Cm2: arm.as1EfetivoCm2,
      as2Cm2: arm.as2EfetivoCm2,
      acrTotalCm2: isInf ? aloj.acrTotalPosCm2 : aloj.acrTotalNegCm2,
      camadasTracionadasAtivas:
          isInf ? aloj.camadasInfAtivas : aloj.camadasSupAtivas,
    );
  }

  double get asComprimidaCm2 => armaduras.as2EfetivoCm2;

  ResultadosDeformacao get deformacao {
    final mat = materiais;
    final sec = secao;
    final arm = armaduras;

    return DeformacaoService.calcular(
      mskKNm: mskDef,
      lCm: vaoCm,
      limiteL: limiteFlecha,
      flechaElastCm: flechaElastCm,
      analiseComo: analiseDeformacao,
      tFinalMeses: tFinalMeses,
      tInicialMeses: tInicialMeses,
      fctmMPa: mat.fctm,
      esMPa: mat.es,
      ecsMPa: mat.ecs,
      geo: geometria.rotulo,
      bwCm: bw,
      bfCm: bf,
      hfCm: hf,
      dCm: _resolverDCm(usarDEfetivoDeformacao),
      i0Cm4: sec.i0,
      ycgCm: sec.ycg,
      w0SupCm3: sec.w0Sup,
      w0InfCm3: sec.w0Inf,
      asTracionadaCm2: arm.as1EfetivoCm2,
      asComprimidaCm2: arm.as2EfetivoCm2,
    );
  }

  ResultadosFadiga get fadiga {
    final mat = materiais;
    final crt = cortante;
    final arm = armaduras;
    final thetaEfetivo = modeloCalculo == 1 ? 45.0 : theta;

    return FadigaService.calcular(
      mFadMaxKNm: mFadMax,
      mFadMinKNm: mFadMin,
      alphaE: alphaEFad,
      vFadMaxKN: vFadMax,
      vFadMinKN: vFadMin,
      fydMPa: mat.fyd,
      geo: geometria.rotulo,
      bwCm: bw,
      bfCm: bf,
      hfCm: hf,
      dCm: _resolverDCm(usarDEfetivoFadiga),
      modeloCalculo: modeloCalculo,
      thetaGraus: thetaEfetivo,
      vc1KN: crt.vc1,
      asTracionadaCm2: arm.as1EfetivoCm2,
      aswTransCm2PorM: arm.asdTCm2PorM,
    );
  }

  ResultadosDetalhamento get detalhamento {
    final mat = materiais;
    return DetalhamentoService.calcular(
      phiAncoMm: phiAncoMm,
      tipoAncoragem: tipoAncoragem,
      condicaoConcretagem: condicaoConcretagem,
      pressaoTransversalMPa: pressaoTransversalMPa,
      beta: betaAncoragem,
      porcentagemEmendadas: porcentagemEmendadas,
      fykMPa: fyk,
      fydMPa: mat.fyd,
      fctdMPa: mat.fctd,
    );
  }

  // =========================================================================
  // MÉTODOS DE ATUALIZAÇÃO
  // =========================================================================

  void atualizarMateriais({
    double? novoGammaS,
    double? novoGammaC,
    int? novoFck,
    TipoAgregado? novoAgregado,
    ClasseAco? novoFyk,
    ClasseAco? novoFywk,
  }) {
    if (novoGammaS != null) gammaS = novoGammaS;
    if (novoGammaC != null) gammaC = novoGammaC;
    if (novoFck != null) fck = novoFck;
    if (novoAgregado != null) agregado = novoAgregado;
    if (novoFyk != null) acoFyk = novoFyk;
    if (novoFywk != null) acoFywk = novoFywk;
    notifyListeners();
  }

  void atualizarSecao({
    TipoElemento? novoTipoElemento,
    TipoGeometria? novaGeometria,
    double? novoBw,
    double? novoH,
    double? novoBf,
    double? novoHf,
    double? novoD,
    double? novoDLinha,
    double? novoC,
  }) {
    if (novoTipoElemento != null) {
      tipoElemento = novoTipoElemento;
      if (tipoElemento == TipoElemento.viga) {
        tipoArmadura = 'Estribos';
      }
    }
    if (novaGeometria != null) geometria = novaGeometria;
    if (novoBw != null) bw = novoBw;
    if (novoH != null) h = novoH;
    if (geometria == TipoGeometria.retangular) {
      bf = 0.0;
      hf = 0.0;
    } else {
      if (novoBf != null) bf = novoBf;
      if (novoHf != null) hf = novoHf;
    }
    if (novoD != null) d = novoD;
    if (novoDLinha != null) dLinha = novoDLinha;
    if (novoC != null) c = novoC;
    notifyListeners();
  }

  void atualizarFlexao({
    double? novoDelta,
    double? novoNsd,
    double? novoMsd,
    bool? novoConsiderarArmMinPilar,
  }) {
    if (novoDelta != null) delta = novoDelta;
    if (novoNsd != null) nsd = novoNsd;
    if (novoMsd != null) msd = novoMsd;
    if (novoConsiderarArmMinPilar != null) {
      considerarArmMinPilar = novoConsiderarArmMinPilar;
    }
    notifyListeners();
  }

  void atualizarCortante({
    double? novoVsd,
    double? novoNcp,
    int? novoModeloCalculo,
    double? novoTheta,
    double? novoAlpha,
    bool? novoConsiderarVc,
    String? novoTipoArmadura,
    bool? novoUsarDEfetivo,
  }) {
    if (novoVsd != null) vsd = novoVsd;
    if (novoNcp != null) ncp = novoNcp;
    if (novoModeloCalculo != null) modeloCalculo = novoModeloCalculo;
    if (modeloCalculo == 1) {
      theta = 45.0;
    } else if (novoTheta != null) {
      theta = novoTheta.clamp(30.0, 45.0).toDouble();
    }
    if (novoAlpha != null) alpha = novoAlpha.clamp(45.0, 90.0).toDouble();
    if (novoConsiderarVc != null) considerarVc = novoConsiderarVc;
    if (novoTipoArmadura != null) {
      tipoArmadura = (tipoElemento == TipoElemento.viga)
          ? 'Estribos'
          : novoTipoArmadura;
    }
    if (novoUsarDEfetivo != null) usarDEfetivoCortante = novoUsarDEfetivo;
    notifyListeners();
  }

  void atualizarTorcao({double? novoTsd, int? novoIndiceHe}) {
    if (novoTsd != null) tsd = novoTsd;
    if (novoIndiceHe != null) indiceHe = novoIndiceHe;
    notifyListeners();
  }

  void atualizarArranjo({
    List<double>? novoPhiP,
    List<int>? novoQtdP,
    List<double>? novoPhiN,
    List<int>? novoQtdN,
  }) {
    if (novoPhiP != null) phiP = List.of(novoPhiP);
    if (novoQtdP != null) qtdP = List.of(novoQtdP);
    if (novoPhiN != null) phiN = List.of(novoPhiN);
    if (novoQtdN != null) qtdN = List.of(novoQtdN);
    notifyListeners();
  }

  void atualizarAlojamento({
    double? novoVibradorMm,
    Brita? novaBrita,
    int? novaCamadaInfSel,
    int? novaCamadaSupSel,
  }) {
    if (novoVibradorMm != null) vibradorMm = novoVibradorMm;
    if (novaBrita != null) brita = novaBrita;
    if (novaCamadaInfSel != null) camadaInfSel = novaCamadaInfSel;
    if (novaCamadaSupSel != null) camadaSupSel = novaCamadaSupSel;
    notifyListeners();
  }

  void atualizarArmaduras({
    double? novoPhiTMm,
    int? novoNumRamos,
    double? novoEspacamentoCm,
    @Deprecated('posTracionada é derivada automaticamente do sinal de msd.')
    String? novaPosTracionada,
    double? novoPhiPeleMm,
    int? novoQtdPele,
  }) {
    if (novoPhiTMm != null) phiTMm = novoPhiTMm;
    if (novoNumRamos != null) numRamos = novoNumRamos;
    if (novoEspacamentoCm != null) espacamentoCm = novoEspacamentoCm;
    if (novoPhiPeleMm != null) phiPeleMm = novoPhiPeleMm;
    if (novoQtdPele != null) qtdPele = novoQtdPele;
    notifyListeners();
  }

  void atualizarFissuracao({
    double? novoNsk,
    double? novoMsk,
    double? novoAlphaE,
    String? novoTipoVerif,
    int? novaCamadaSel,
    double? novoWkLimMm,
    bool? novoUsarDEfetivo,
  }) {
    if (novoNsk != null) nsk = novoNsk;
    if (novoMsk != null) msk = novoMsk;
    if (novoAlphaE != null) alphaEFiss = novoAlphaE;
    if (novoTipoVerif != null) tipoVerifFiss = novoTipoVerif;
    if (novaCamadaSel != null) camadaFissSel = novaCamadaSel;
    if (novoWkLimMm != null) wkLimMm = novoWkLimMm;
    if (novoUsarDEfetivo != null) usarDEfetivoFissuracao = novoUsarDEfetivo;
    notifyListeners();
  }

  void atualizarDeformacao({
    double? novoMskDef,
    double? novoVaoCm,
    double? novoLimiteFlecha,
    double? novaFlechaElastCm,
    String? novoAnaliseComo,
    double? novoTFinalMeses,
    double? novoTInicialMeses,
    bool? novoUsarDEfetivo,
  }) {
    if (novoMskDef != null) mskDef = novoMskDef;
    if (novoVaoCm != null) vaoCm = novoVaoCm;
    if (novoLimiteFlecha != null) limiteFlecha = novoLimiteFlecha;
    if (novaFlechaElastCm != null) flechaElastCm = novaFlechaElastCm;
    if (novoAnaliseComo != null) analiseDeformacao = novoAnaliseComo;
    if (novoTFinalMeses != null) tFinalMeses = novoTFinalMeses;
    if (novoTInicialMeses != null) tInicialMeses = novoTInicialMeses;
    if (novoUsarDEfetivo != null) usarDEfetivoDeformacao = novoUsarDEfetivo;
    notifyListeners();
  }

  void atualizarFadiga({
    double? novoMFadMax,
    double? novoMFadMin,
    double? novoAlphaEFad,
    double? novoVFadMax,
    double? novoVFadMin,
    bool? novoUsarDEfetivo,
  }) {
    if (novoMFadMax != null) mFadMax = novoMFadMax;
    if (novoMFadMin != null) mFadMin = novoMFadMin;
    if (novoAlphaEFad != null) alphaEFad = novoAlphaEFad;
    if (novoVFadMax != null) vFadMax = novoVFadMax;
    if (novoVFadMin != null) vFadMin = novoVFadMin;
    if (novoUsarDEfetivo != null) usarDEfetivoFadiga = novoUsarDEfetivo;
    notifyListeners();
  }

  void atualizarDetalhamento({
    double? novoPhiAncoMm,
    String? novoTipoAncoragem,
    String? novaCondicaoConcretagem,
    double? novaPressaoTransversalMPa,
    double? novoBetaAncoragem,
    String? novaPorcentagemEmendadas,
  }) {
    if (novoPhiAncoMm != null) phiAncoMm = novoPhiAncoMm;
    if (novoTipoAncoragem != null) tipoAncoragem = novoTipoAncoragem;
    if (novaCondicaoConcretagem != null) {
      condicaoConcretagem = novaCondicaoConcretagem;
    }
    if (novaPressaoTransversalMPa != null) {
      pressaoTransversalMPa = novaPressaoTransversalMPa;
    }
    if (novoBetaAncoragem != null) betaAncoragem = novoBetaAncoragem;
    if (novaPorcentagemEmendadas != null) {
      porcentagemEmendadas = novaPorcentagemEmendadas;
    }
    notifyListeners();
  }

  // =========================================================================
  // SERIALIZAÇÃO (SALVAR / ABRIR SEÇÃO)
  // =========================================================================

  Map<String, dynamic> toJson() {
    return {
      'materiais': {
        'gammaS': gammaS,
        'gammaC': gammaC,
        'fck': fck,
        'agregado': agregado.name,
        'acoFyk': acoFyk.name,
        'acoFywk': acoFywk.name,
      },
      'secao': {
        'tipoElemento': tipoElemento.name,
        'geometria': geometria.name,
        'bw': bw,
        'h': h,
        'bf': bf,
        'hf': hf,
        'd': d,
        'dLinha': dLinha,
        'c': c,
      },
      'flexao': {
        'delta': delta,
        'nsd': nsd,
        'msd': msd,
        'considerarArmMinPilar': considerarArmMinPilar,
      },
      'cortante': {
        'vsd': vsd,
        'ncp': ncp,
        'modeloCalculo': modeloCalculo,
        'theta': theta,
        'alpha': alpha,
        'considerarVc': considerarVc,
        'tipoArmadura': tipoArmadura,
        'usarDEfetivoCortante': usarDEfetivoCortante,
      },
      'torcao': {
        'tsd': tsd,
        'indiceHe': indiceHe,
      },
      'arranjo': {
        'phiP': List<double>.from(phiP),
        'qtdP': List<int>.from(qtdP),
        'phiN': List<double>.from(phiN),
        'qtdN': List<int>.from(qtdN),
      },
      'alojamento': {
        'vibradorMm': vibradorMm,
        'britaRotulo': brita.rotulo,
        'camadaInfSel': camadaInfSel,
        'camadaSupSel': camadaSupSel,
      },
      'armaduras': {
        'phiTMm': phiTMm,
        'numRamos': numRamos,
        'espacamentoCm': espacamentoCm,
        'phiPeleMm': phiPeleMm,
        'qtdPele': qtdPele,
      },
      'fissuracao': {
        'nsk': nsk,
        'msk': msk,
        'alphaEFiss': alphaEFiss,
        'tipoVerifFiss': tipoVerifFiss,
        'camadaFissSel': camadaFissSel,
        'wkLimMm': wkLimMm,
        'usarDEfetivoFissuracao': usarDEfetivoFissuracao,
      },
      'deformacao': {
        'mskDef': mskDef,
        'vaoCm': vaoCm,
        'limiteFlecha': limiteFlecha,
        'flechaElastCm': flechaElastCm,
        'analiseDeformacao': analiseDeformacao,
        'tFinalMeses': tFinalMeses,
        'tInicialMeses': tInicialMeses,
        'usarDEfetivoDeformacao': usarDEfetivoDeformacao,
      },
      'fadiga': {
        'mFadMax': mFadMax,
        'mFadMin': mFadMin,
        'alphaEFad': alphaEFad,
        'vFadMax': vFadMax,
        'vFadMin': vFadMin,
        'usarDEfetivoFadiga': usarDEfetivoFadiga,
      },
      'detalhamento': {
        'phiAncoMm': phiAncoMm,
        'tipoAncoragem': tipoAncoragem,
        'condicaoConcretagem': condicaoConcretagem,
        'pressaoTransversalMPa': pressaoTransversalMPa,
        'betaAncoragem': betaAncoragem,
        'porcentagemEmendadas': porcentagemEmendadas,
      },
    };
  }

  void fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> bloco(String chave) =>
        (json[chave] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    double numOr(Map<String, dynamic> m, String k, double fallback) {
      final v = m[k];
      return v is num ? v.toDouble() : fallback;
    }

    int intOr(Map<String, dynamic> m, String k, int fallback) {
      final v = m[k];
      return v is int ? v : (v is num ? v.toInt() : fallback);
    }

    bool boolOr(Map<String, dynamic> m, String k, bool fallback) {
      final v = m[k];
      return v is bool ? v : fallback;
    }

    String strOr(Map<String, dynamic> m, String k, String fallback) {
      final v = m[k];
      return v is String ? v : fallback;
    }

    T enumByName<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is! String) return fallback;
      for (final item in values) {
        if (item.name == raw) return item;
      }
      return fallback;
    }

    List<double> doubleListOr(
      Map<String, dynamic> m,
      String k,
      List<double> fallback,
    ) {
      final raw = m[k];
      if (raw is! List) return List<double>.from(fallback);
      return raw.map((e) => e is num ? e.toDouble() : 0.0).toList();
    }

    List<int> intListOr(
      Map<String, dynamic> m,
      String k,
      List<int> fallback,
    ) {
      final raw = m[k];
      if (raw is! List) return List<int>.from(fallback);
      return raw
          .map((e) => e is int ? e : (e is num ? e.toInt() : 0))
          .toList();
    }

    final mat = bloco('materiais');
    gammaS = numOr(mat, 'gammaS', gammaS);
    gammaC = numOr(mat, 'gammaC', gammaC);
    fck = intOr(mat, 'fck', fck);
    agregado = enumByName(TipoAgregado.values, mat['agregado'], agregado);
    acoFyk = enumByName(ClasseAco.values, mat['acoFyk'], acoFyk);
    acoFywk = enumByName(ClasseAco.values, mat['acoFywk'], acoFywk);

    final sec = bloco('secao');
    tipoElemento =
        enumByName(TipoElemento.values, sec['tipoElemento'], tipoElemento);
    geometria = enumByName(TipoGeometria.values, sec['geometria'], geometria);
    bw = numOr(sec, 'bw', bw);
    h = numOr(sec, 'h', h);
    bf = numOr(sec, 'bf', bf);
    hf = numOr(sec, 'hf', hf);
    d = numOr(sec, 'd', d);
    dLinha = numOr(sec, 'dLinha', dLinha);
    c = numOr(sec, 'c', c);

    final flx = bloco('flexao');
    delta = numOr(flx, 'delta', delta);
    nsd = numOr(flx, 'nsd', nsd);
    msd = numOr(flx, 'msd', msd);
    considerarArmMinPilar =
        boolOr(flx, 'considerarArmMinPilar', considerarArmMinPilar);

    final crt = bloco('cortante');
    vsd = numOr(crt, 'vsd', vsd);
    ncp = numOr(crt, 'ncp', ncp);
    modeloCalculo = intOr(crt, 'modeloCalculo', modeloCalculo);
    theta = numOr(crt, 'theta', theta);
    alpha = numOr(crt, 'alpha', alpha);
    considerarVc = boolOr(crt, 'considerarVc', considerarVc);
    tipoArmadura = strOr(crt, 'tipoArmadura', tipoArmadura);
    usarDEfetivoCortante =
        boolOr(crt, 'usarDEfetivoCortante', usarDEfetivoCortante);

    final tor = bloco('torcao');
    tsd = numOr(tor, 'tsd', tsd);
    indiceHe = intOr(tor, 'indiceHe', indiceHe);

    final arr = bloco('arranjo');
    phiP = doubleListOr(arr, 'phiP', phiP);
    qtdP = intListOr(arr, 'qtdP', qtdP);
    phiN = doubleListOr(arr, 'phiN', phiN);
    qtdN = intListOr(arr, 'qtdN', qtdN);

    final aloj = bloco('alojamento');
    vibradorMm = numOr(aloj, 'vibradorMm', vibradorMm);
    final britaRotulo = aloj['britaRotulo'];
    if (britaRotulo is String) {
      brita = AlojamentoService.opcoesBrita.firstWhere(
        (b) => b.rotulo == britaRotulo,
        orElse: () => brita,
      );
    }
    camadaInfSel = aloj['camadaInfSel'] as int?;
    camadaSupSel = aloj['camadaSupSel'] as int?;

    final arm = bloco('armaduras');
    phiTMm = numOr(arm, 'phiTMm', phiTMm);
    numRamos = intOr(arm, 'numRamos', numRamos);
    espacamentoCm = numOr(arm, 'espacamentoCm', espacamentoCm);
    phiPeleMm = numOr(arm, 'phiPeleMm', phiPeleMm);
    qtdPele = intOr(arm, 'qtdPele', qtdPele);

    final fiss = bloco('fissuracao');
    nsk = numOr(fiss, 'nsk', nsk);
    msk = numOr(fiss, 'msk', msk);
    alphaEFiss = numOr(fiss, 'alphaEFiss', alphaEFiss);
    tipoVerifFiss = strOr(fiss, 'tipoVerifFiss', tipoVerifFiss);
    camadaFissSel = fiss['camadaFissSel'] as int?;
    wkLimMm = numOr(fiss, 'wkLimMm', wkLimMm);
    usarDEfetivoFissuracao =
        boolOr(fiss, 'usarDEfetivoFissuracao', usarDEfetivoFissuracao);

    final def = bloco('deformacao');
    mskDef = numOr(def, 'mskDef', mskDef);
    vaoCm = numOr(def, 'vaoCm', vaoCm);
    limiteFlecha = numOr(def, 'limiteFlecha', limiteFlecha);
    flechaElastCm = numOr(def, 'flechaElastCm', flechaElastCm);
    analiseDeformacao = strOr(def, 'analiseDeformacao', analiseDeformacao);
    tFinalMeses = numOr(def, 'tFinalMeses', tFinalMeses);
    tInicialMeses = numOr(def, 'tInicialMeses', tInicialMeses);
    usarDEfetivoDeformacao =
        boolOr(def, 'usarDEfetivoDeformacao', usarDEfetivoDeformacao);

    final fad = bloco('fadiga');
    mFadMax = numOr(fad, 'mFadMax', mFadMax);
    mFadMin = numOr(fad, 'mFadMin', mFadMin);
    alphaEFad = numOr(fad, 'alphaEFad', alphaEFad);
    vFadMax = numOr(fad, 'vFadMax', vFadMax);
    vFadMin = numOr(fad, 'vFadMin', vFadMin);
    usarDEfetivoFadiga = boolOr(fad, 'usarDEfetivoFadiga', usarDEfetivoFadiga);

    final det = bloco('detalhamento');
    phiAncoMm = numOr(det, 'phiAncoMm', phiAncoMm);
    tipoAncoragem = strOr(det, 'tipoAncoragem', tipoAncoragem);
    condicaoConcretagem =
        strOr(det, 'condicaoConcretagem', condicaoConcretagem);
    pressaoTransversalMPa =
        numOr(det, 'pressaoTransversalMPa', pressaoTransversalMPa);
    betaAncoragem = numOr(det, 'betaAncoragem', betaAncoragem);
    porcentagemEmendadas =
        strOr(det, 'porcentagemEmendadas', porcentagemEmendadas);

    notifyListeners();
  }
}