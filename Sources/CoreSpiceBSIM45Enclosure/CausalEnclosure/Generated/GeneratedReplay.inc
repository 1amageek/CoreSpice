// Generated from admitted BSIM45 typed C functions. Do not edit.

int cs_bsim45_setup(Replay& replayContext, SMPmatrix * matrix, GENmodel * inModel, CKTcircuit * ckt, int * states);

int cs_bsim45_DioIjthVjmEval(Replay& replayContext, Scalar Nvtm, Scalar Ijth, Scalar Isb, Scalar XExpBV, Scalar * Vjm);

int cs_bsim45_temp(Replay& replayContext, GENmodel * inModel, CKTcircuit * ckt);

int cs_bsim45_NumFingerDiff(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int minSD, Scalar * nuIntD, Scalar * nuEndD, Scalar * nuIntS, Scalar * nuEndS);

int cs_bsim45_PAeffGeo(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int geo, int minSD, Scalar Weffcj, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar * Ps, Scalar * Pd, Scalar * As, Scalar * Ad);

int cs_bsim45_RdseffGeo(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int geo, int rgeo, int minSD, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, int Type, Scalar * Rtot);

int cs_bsim45_RdsEndIso(Replay& replayContext, CKTcircuit * ckt, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar nuEnd, int rgeo, int Type, Scalar * Rend);

int cs_bsim45_RdsEndSha(Replay& replayContext, CKTcircuit * ckt, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar nuEnd, int rgeo, int Type, Scalar * Rend);

int cs_bsim45_checkModel(Replay& replayContext, BSIM4model * model, BSIM4instance * here, CKTcircuit * ckt);

int cs_bsim45_param(Replay& replayContext, int param, IFvalue * value, GENinstance * inst, IFvalue * select);

int cs_bsim45_mParam(Replay& replayContext, int param, IFvalue * value, GENmodel * inMod);

int cs_bsim45_load(Replay& replayContext, GENmodel * inModel, CKTcircuit * ckt);

int cs_bsim45_polyDepletion(Replay& replayContext, Scalar phi, Scalar ngate, Scalar coxe, Scalar Vgs, Scalar * Vgs_eff, Scalar * dVgs_eff_dVg);

int selector_valid(Replay& replayContext, int role, int id, Scalar v);

void seed_exact_bias(Replay& replayContext, SourceOwner * h);

void static_pair(Replay& replayContext, StaticResult * out, int positive, int negative, Scalar q, Scalar capacitance);

void static_charge(Replay& replayContext, SourceOwner * h);

int cs_bsim45_setup(Replay& replayContext, SMPmatrix * matrix, GENmodel * inModel, CKTcircuit * ckt, int * states) {
  BSIM4model * model = (BSIM4model *)(inModel);
  BSIM4instance * here;
  int error;
  CKTnode * tmp;
  Scalar tmp1;
  Scalar tmp2;
  int noiseAnalGiven = 0;
  int createNode;
  Scalar Rtot;
  Scalar DMCGeff;
  Scalar DMCIeff;
  Scalar DMDGeff;
  (noiseAnalGiven = (ckt)->noiseRequested);
  for (; (model != (BSIM4model *)(((void *)(0)))); (model = (model)->BSIM4nextModel)) {
    replayContext.iteration();
{
      if ((!(model)->BSIM4typeGiven))       ((model)->BSIM4type = 1);
      if ((!(model)->BSIM4mobModGiven))       ((model)->BSIM4mobMod = 0); else       if ((((((model)->BSIM4mobMod != 0)) && (((model)->BSIM4mobMod != 1))) && (((model)->BSIM4mobMod != 2)))) {
        ((model)->BSIM4mobMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30073), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: mobMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4binUnitGiven))       ((model)->BSIM4binUnit = 1);
      if ((!(model)->BSIM4paramChkGiven))       ((model)->BSIM4paramChk = 1);
      if ((!(model)->BSIM4dioModGiven))       ((model)->BSIM4dioMod = 1); else       if ((((((model)->BSIM4dioMod != 0)) && (((model)->BSIM4dioMod != 1))) && (((model)->BSIM4dioMod != 2)))) {
        ((model)->BSIM4dioMod = 1);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30086), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: dioMod has been set to its default value: 1.\n");
      }
      if ((!(model)->BSIM4capModGiven))       ((model)->BSIM4capMod = 2); else       if ((((((model)->BSIM4capMod != 0)) && (((model)->BSIM4capMod != 1))) && (((model)->BSIM4capMod != 2)))) {
        ((model)->BSIM4capMod = 2);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30094), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: capMod has been set to its default value: 2.\n");
      }
      if ((!(model)->BSIM4rdsModGiven))       ((model)->BSIM4rdsMod = 0); else       if (((((model)->BSIM4rdsMod != 0)) && (((model)->BSIM4rdsMod != 1)))) {
        ((model)->BSIM4rdsMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30101), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: rdsMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4rbodyModGiven))       ((model)->BSIM4rbodyMod = 0); else       if ((((((model)->BSIM4rbodyMod != 0)) && (((model)->BSIM4rbodyMod != 1))) && (((model)->BSIM4rbodyMod != 2)))) {
        ((model)->BSIM4rbodyMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30107), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: rbodyMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4rgateModGiven))       ((model)->BSIM4rgateMod = 0); else       if (((((((model)->BSIM4rgateMod != 0)) && (((model)->BSIM4rgateMod != 1))) && (((model)->BSIM4rgateMod != 2))) && (((model)->BSIM4rgateMod != 3)))) {
        ((model)->BSIM4rgateMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30115), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: rgateMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4perModGiven))       ((model)->BSIM4perMod = 1); else       if (((((model)->BSIM4perMod != 0)) && (((model)->BSIM4perMod != 1)))) {
        ((model)->BSIM4perMod = 1);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30122), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: perMod has been set to its default value: 1.\n");
      }
      if ((!(model)->BSIM4geoModGiven))       ((model)->BSIM4geoMod = 0);
      if ((!(model)->BSIM4fnoiModGiven))       ((model)->BSIM4fnoiMod = 1); else       if (((((model)->BSIM4fnoiMod != 0)) && (((model)->BSIM4fnoiMod != 1)))) {
        ((model)->BSIM4fnoiMod = 1);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30132), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: fnoiMod has been set to its default value: 1.\n");
      }
      if ((!(model)->BSIM4tnoiModGiven))       ((model)->BSIM4tnoiMod = 0); else       if (((((model)->BSIM4tnoiMod != 0)) && (((model)->BSIM4tnoiMod != 1)))) {
        ((model)->BSIM4tnoiMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30138), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: tnoiMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4trnqsModGiven))       ((model)->BSIM4trnqsMod = 0); else       if (((((model)->BSIM4trnqsMod != 0)) && (((model)->BSIM4trnqsMod != 1)))) {
        ((model)->BSIM4trnqsMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30145), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: trnqsMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4acnqsModGiven))       ((model)->BSIM4acnqsMod = 0); else       if (((((model)->BSIM4acnqsMod != 0)) && (((model)->BSIM4acnqsMod != 1)))) {
        ((model)->BSIM4acnqsMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30151), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: acnqsMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4igcModGiven))       ((model)->BSIM4igcMod = 0); else       if ((((((model)->BSIM4igcMod != 0)) && (((model)->BSIM4igcMod != 1))) && (((model)->BSIM4igcMod != 2)))) {
        ((model)->BSIM4igcMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30159), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: igcMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4igbModGiven))       ((model)->BSIM4igbMod = 0); else       if (((((model)->BSIM4igbMod != 0)) && (((model)->BSIM4igbMod != 1)))) {
        ((model)->BSIM4igbMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30165), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: igbMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4tempModGiven))       ((model)->BSIM4tempMod = 0); else       if ((((((model)->BSIM4tempMod != 0)) && (((model)->BSIM4tempMod != 1))) && (((model)->BSIM4tempMod != 2)))) {
        ((model)->BSIM4tempMod = 0);
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(30172), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: tempMod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4versionGiven))       ((model)->BSIM4version = "4.5.0");
      if ((!(model)->BSIM4toxrefGiven))       ((model)->BSIM4toxref = replayContext.literal(0x1.9c511dc3a41dfp-29));
      if ((!(model)->BSIM4toxeGiven))       ((model)->BSIM4toxe = replayContext.literal(0x1.9c511dc3a41dfp-29));
      if ((!(model)->BSIM4toxpGiven))       ((model)->BSIM4toxp = (model)->BSIM4toxe);
      if ((!(model)->BSIM4toxmGiven))       ((model)->BSIM4toxm = (model)->BSIM4toxe);
      if ((!(model)->BSIM4dtoxGiven))       ((model)->BSIM4dtox = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4epsroxGiven))       ((model)->BSIM4epsrox = replayContext.literal(0x1.f333333333333p+1));
      if ((!(model)->BSIM4cdscGiven))       ((model)->BSIM4cdsc = replayContext.literal(0x1.f75104d551d69p-13));
      if ((!(model)->BSIM4cdscbGiven))       ((model)->BSIM4cdscb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4cdscdGiven))       ((model)->BSIM4cdscd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4citGiven))       ((model)->BSIM4cit = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4nfactorGiven))       ((model)->BSIM4nfactor = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4xjGiven))       ((model)->BSIM4xj = replayContext.literal(0x1.421f5f40d8376p-23));
      if ((!(model)->BSIM4vsatGiven))       ((model)->BSIM4vsat = replayContext.literal(0x1.3880000000000p+16));
      if ((!(model)->BSIM4atGiven))       ((model)->BSIM4at = replayContext.literal(0x1.01d0000000000p+15));
      if ((!(model)->BSIM4a0Given))       ((model)->BSIM4a0 = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4agsGiven))       ((model)->BSIM4ags = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4a1Given))       ((model)->BSIM4a1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4a2Given))       ((model)->BSIM4a2 = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4ketaGiven))       ((model)->BSIM4keta = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.810624dd2f1aap-5), 0));
      if ((!(model)->BSIM4nsubGiven))       ((model)->BSIM4nsub = replayContext.literal(0x1.aa535d3d0c000p+55));
      if ((!(model)->BSIM4ndepGiven))       ((model)->BSIM4ndep = replayContext.literal(0x1.2dfb0cb5e8800p+57));
      if ((!(model)->BSIM4nsdGiven))       ((model)->BSIM4nsd = replayContext.literal(0x1.5af1d78b58c40p+66));
      if ((!(model)->BSIM4phinGiven))       ((model)->BSIM4phin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ngateGiven))       ((model)->BSIM4ngate = replayContext.scalar(0));
      if ((!(model)->BSIM4vbmGiven))       ((model)->BSIM4vbm = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.8000000000000p+1), 1));
      if ((!(model)->BSIM4xtGiven))       ((model)->BSIM4xt = replayContext.literal(0x1.4cdc26b1f07d8p-23));
      if ((!(model)->BSIM4kt1Given))       ((model)->BSIM4kt1 = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.c28f5c28f5c29p-4), 2));
      if ((!(model)->BSIM4kt1lGiven))       ((model)->BSIM4kt1l = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4kt2Given))       ((model)->BSIM4kt2 = replayContext.literal(0x1.6872b020c49bap-6));
      if ((!(model)->BSIM4k3Given))       ((model)->BSIM4k3 = replayContext.literal(0x1.4000000000000p+6));
      if ((!(model)->BSIM4k3bGiven))       ((model)->BSIM4k3b = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4w0Given))       ((model)->BSIM4w0 = replayContext.literal(0x1.4f8b588e368f1p-19));
      if ((!(model)->BSIM4lpe0Given))       ((model)->BSIM4lpe0 = replayContext.literal(0x1.75a982f94cbb2p-23));
      if ((!(model)->BSIM4lpebGiven))       ((model)->BSIM4lpeb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dvtp0Given))       ((model)->BSIM4dvtp0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dvtp1Given))       ((model)->BSIM4dvtp1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dvt0Given))       ((model)->BSIM4dvt0 = replayContext.literal(0x1.199999999999ap+1));
      if ((!(model)->BSIM4dvt1Given))       ((model)->BSIM4dvt1 = replayContext.literal(0x1.0f5c28f5c28f6p-1));
      if ((!(model)->BSIM4dvt2Given))       ((model)->BSIM4dvt2 = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0624dd2f1a9fcp-5), 3));
      if ((!(model)->BSIM4dvt0wGiven))       ((model)->BSIM4dvt0w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dvt1wGiven))       ((model)->BSIM4dvt1w = replayContext.literal(0x1.437c800000000p+22));
      if ((!(model)->BSIM4dvt2wGiven))       ((model)->BSIM4dvt2w = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0624dd2f1a9fcp-5), 4));
      if ((!(model)->BSIM4droutGiven))       ((model)->BSIM4drout = replayContext.literal(0x1.1eb851eb851ecp-1));
      if ((!(model)->BSIM4dsubGiven))       ((model)->BSIM4dsub = (model)->BSIM4drout);
      if ((!(model)->BSIM4vth0Given))       ((model)->BSIM4vth0 = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.6666666666666p-1) : replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.6666666666666p-1), 5)));
      if ((!(model)->BSIM4euGiven))       ((model)->BSIM4eu = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.ab851eb851eb8p+0) : replayContext.literal(0x1.0000000000000p+0)));
      ;
      if ((!(model)->BSIM4uaGiven))       ((model)->BSIM4ua = ((((model)->BSIM4mobMod == 2)) ? replayContext.literal(0x1.203af9ee75616p-50) : replayContext.literal(0x1.12e0be826d695p-30)));
      if ((!(model)->BSIM4ua1Given))       ((model)->BSIM4ua1 = replayContext.literal(0x1.12e0be826d695p-30));
      if ((!(model)->BSIM4ubGiven))       ((model)->BSIM4ub = replayContext.literal(0x1.d83c94fb6d2acp-64));
      if ((!(model)->BSIM4ub1Given))       ((model)->BSIM4ub1 = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.2725dd1d243acp-60), 6));
      if ((!(model)->BSIM4ucGiven))       ((model)->BSIM4uc = ((((model)->BSIM4mobMod == 1)) ? replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.7ced916872b02p-5), 7) : replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.9904b0fb6b821p-35), 8)));
      if ((!(model)->BSIM4uc1Given))       ((model)->BSIM4uc1 = ((((model)->BSIM4mobMod == 1)) ? replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.cac083126e979p-5), 9) : replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.ec94ca210599ep-35), 10)));
      if ((!(model)->BSIM4udGiven))       ((model)->BSIM4ud = replayContext.literal(0x1.6bcc41e900000p+46));
      if ((!(model)->BSIM4ud1Given))       ((model)->BSIM4ud1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4upGiven))       ((model)->BSIM4up = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpGiven))       ((model)->BSIM4lp = replayContext.literal(0x1.5798ee2308c3ap-27));
      if ((!(model)->BSIM4u0Given))       ((model)->BSIM4u0 = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.126e978d4fdf4p-4) : replayContext.literal(0x1.999999999999ap-6)));
      if ((!(model)->BSIM4uteGiven))       ((model)->BSIM4ute = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.8000000000000p+0), 11));
      if ((!(model)->BSIM4voffGiven))       ((model)->BSIM4voff = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.47ae147ae147bp-4), 12));
      if ((!(model)->BSIM4vofflGiven))       ((model)->BSIM4voffl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4minvGiven))       ((model)->BSIM4minv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4fproutGiven))       ((model)->BSIM4fprout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pditsGiven))       ((model)->BSIM4pdits = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pditsdGiven))       ((model)->BSIM4pditsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pditslGiven))       ((model)->BSIM4pditsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4deltaGiven))       ((model)->BSIM4delta = replayContext.literal(0x1.47ae147ae147bp-7));
      if ((!(model)->BSIM4rdswminGiven))       ((model)->BSIM4rdswmin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rdwminGiven))       ((model)->BSIM4rdwmin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rswminGiven))       ((model)->BSIM4rswmin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rdswGiven))       ((model)->BSIM4rdsw = replayContext.literal(0x1.9000000000000p+7));
      if ((!(model)->BSIM4rdwGiven))       ((model)->BSIM4rdw = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rswGiven))       ((model)->BSIM4rsw = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4prwgGiven))       ((model)->BSIM4prwg = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4prwbGiven))       ((model)->BSIM4prwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4prtGiven))       if ((!(model)->BSIM4prtGiven))       ((model)->BSIM4prt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4eta0Given))       ((model)->BSIM4eta0 = replayContext.literal(0x1.47ae147ae147bp-4));
      if ((!(model)->BSIM4etabGiven))       ((model)->BSIM4etab = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1eb851eb851ecp-4), 13));
      if ((!(model)->BSIM4pclmGiven))       ((model)->BSIM4pclm = replayContext.literal(0x1.4cccccccccccdp+0));
      if ((!(model)->BSIM4pdibl1Given))       ((model)->BSIM4pdibl1 = replayContext.literal(0x1.8f5c28f5c28f6p-2));
      if ((!(model)->BSIM4pdibl2Given))       ((model)->BSIM4pdibl2 = replayContext.literal(0x1.19ce075f6fd22p-7));
      if ((!(model)->BSIM4pdiblbGiven))       ((model)->BSIM4pdiblb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pscbe1Given))       ((model)->BSIM4pscbe1 = replayContext.literal(0x1.945ba00000000p+28));
      if ((!(model)->BSIM4pscbe2Given))       ((model)->BSIM4pscbe2 = replayContext.literal(0x1.4f8b588e368f1p-17));
      if ((!(model)->BSIM4pvagGiven))       ((model)->BSIM4pvag = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wrGiven))       ((model)->BSIM4wr = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4dwgGiven))       ((model)->BSIM4dwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dwbGiven))       ((model)->BSIM4dwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4b0Given))       ((model)->BSIM4b0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4b1Given))       ((model)->BSIM4b1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4alpha0Given))       ((model)->BSIM4alpha0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4alpha1Given))       ((model)->BSIM4alpha1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4beta0Given))       ((model)->BSIM4beta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4agidlGiven))       ((model)->BSIM4agidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4bgidlGiven))       ((model)->BSIM4bgidl = replayContext.literal(0x1.122e6e0000000p+31));
      if ((!(model)->BSIM4cgidlGiven))       ((model)->BSIM4cgidl = replayContext.literal(0x1.0000000000000p-1));
      if ((!(model)->BSIM4egidlGiven))       ((model)->BSIM4egidl = replayContext.literal(0x1.999999999999ap-1));
      if ((!(model)->BSIM4aigcGiven))       ((model)->BSIM4aigc = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.bda5119ce075fp-7) : replayContext.literal(0x1.41205bc01a36ep-7)));
      if ((!(model)->BSIM4bigcGiven))       ((model)->BSIM4bigc = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.c044284dfce31p-10) : replayContext.literal(0x1.8def416bdb1a7p-11)));
      if ((!(model)->BSIM4cigcGiven))       ((model)->BSIM4cigc = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.3333333333333p-4) : replayContext.literal(0x1.eb851eb851eb8p-6)));
      if ((!(model)->BSIM4aigsdGiven))       ((model)->BSIM4aigsd = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.bda5119ce075fp-7) : replayContext.literal(0x1.41205bc01a36ep-7)));
      if ((!(model)->BSIM4bigsdGiven))       ((model)->BSIM4bigsd = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.c044284dfce31p-10) : replayContext.literal(0x1.8def416bdb1a7p-11)));
      if ((!(model)->BSIM4cigsdGiven))       ((model)->BSIM4cigsd = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.3333333333333p-4) : replayContext.literal(0x1.eb851eb851eb8p-6)));
      if ((!(model)->BSIM4aigbaccGiven))       ((model)->BSIM4aigbacc = replayContext.literal(0x1.bda5119ce075fp-7));
      if ((!(model)->BSIM4bigbaccGiven))       ((model)->BSIM4bigbacc = replayContext.literal(0x1.c044284dfce31p-10));
      if ((!(model)->BSIM4cigbaccGiven))       ((model)->BSIM4cigbacc = replayContext.literal(0x1.3333333333333p-4));
      if ((!(model)->BSIM4aigbinvGiven))       ((model)->BSIM4aigbinv = replayContext.literal(0x1.6bb98c7e28241p-7));
      if ((!(model)->BSIM4bigbinvGiven))       ((model)->BSIM4bigbinv = replayContext.literal(0x1.f18c9fb6134cep-11));
      if ((!(model)->BSIM4cigbinvGiven))       ((model)->BSIM4cigbinv = replayContext.literal(0x1.89374bc6a7efap-8));
      if ((!(model)->BSIM4nigcGiven))       ((model)->BSIM4nigc = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4nigbinvGiven))       ((model)->BSIM4nigbinv = replayContext.literal(0x1.8000000000000p+1));
      if ((!(model)->BSIM4nigbaccGiven))       ((model)->BSIM4nigbacc = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4ntoxGiven))       ((model)->BSIM4ntox = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4eigbinvGiven))       ((model)->BSIM4eigbinv = replayContext.literal(0x1.199999999999ap+0));
      if ((!(model)->BSIM4pigcdGiven))       ((model)->BSIM4pigcd = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4poxedgeGiven))       ((model)->BSIM4poxedge = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4xrcrg1Given))       ((model)->BSIM4xrcrg1 = replayContext.literal(0x1.8000000000000p+3));
      if ((!(model)->BSIM4xrcrg2Given))       ((model)->BSIM4xrcrg2 = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4ijthsfwdGiven))       ((model)->BSIM4ijthsfwd = replayContext.literal(0x1.999999999999ap-4));
      if ((!(model)->BSIM4ijthdfwdGiven))       ((model)->BSIM4ijthdfwd = (model)->BSIM4ijthsfwd);
      if ((!(model)->BSIM4ijthsrevGiven))       ((model)->BSIM4ijthsrev = replayContext.literal(0x1.999999999999ap-4));
      if ((!(model)->BSIM4ijthdrevGiven))       ((model)->BSIM4ijthdrev = (model)->BSIM4ijthsrev);
      if ((!(model)->BSIM4tnoiaGiven))       ((model)->BSIM4tnoia = replayContext.literal(0x1.8000000000000p+0));
      if ((!(model)->BSIM4tnoibGiven))       ((model)->BSIM4tnoib = replayContext.literal(0x1.c000000000000p+1));
      if ((!(model)->BSIM4rnoiaGiven))       ((model)->BSIM4rnoia = replayContext.literal(0x1.276c8b4395810p-1));
      if ((!(model)->BSIM4rnoibGiven))       ((model)->BSIM4rnoib = replayContext.literal(0x1.086594af4f0d8p-1));
      if ((!(model)->BSIM4ntnoiGiven))       ((model)->BSIM4ntnoi = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4lambdaGiven))       ((model)->BSIM4lambda = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4vtlGiven))       ((model)->BSIM4vtl = replayContext.literal(0x1.86a0000000000p+17));
      if ((!(model)->BSIM4xnGiven))       ((model)->BSIM4xn = replayContext.literal(0x1.8000000000000p+1));
      if ((!(model)->BSIM4lcGiven))       ((model)->BSIM4lc = replayContext.literal(0x1.5798ee2308c3ap-28));
      if ((!(model)->BSIM4vfbsdoffGiven))       ((model)->BSIM4vfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tvfbsdoffGiven))       ((model)->BSIM4tvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tvoffGiven))       ((model)->BSIM4tvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lintnoiGiven))       ((model)->BSIM4lintnoi = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4xjbvsGiven))       ((model)->BSIM4xjbvs = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4xjbvdGiven))       ((model)->BSIM4xjbvd = (model)->BSIM4xjbvs);
      if ((!(model)->BSIM4bvsGiven))       ((model)->BSIM4bvs = replayContext.literal(0x1.4000000000000p+3));
      if ((!(model)->BSIM4bvdGiven))       ((model)->BSIM4bvd = (model)->BSIM4bvs);
      if ((!(model)->BSIM4gbminGiven))       ((model)->BSIM4gbmin = replayContext.literal(0x1.19799812dea11p-40));
      if ((!(model)->BSIM4rbdbGiven))       ((model)->BSIM4rbdb = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbpbGiven))       ((model)->BSIM4rbpb = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbsbGiven))       ((model)->BSIM4rbsb = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbpsGiven))       ((model)->BSIM4rbps = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbpdGiven))       ((model)->BSIM4rbpd = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbps0Given))       ((model)->BSIM4rbps0 = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbpslGiven))       ((model)->BSIM4rbpsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpswGiven))       ((model)->BSIM4rbpsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpsnfGiven))       ((model)->BSIM4rbpsnf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpd0Given))       ((model)->BSIM4rbpd0 = replayContext.literal(0x1.9000000000000p+5));
      if ((!(model)->BSIM4rbpdlGiven))       ((model)->BSIM4rbpdl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpdwGiven))       ((model)->BSIM4rbpdw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpdnfGiven))       ((model)->BSIM4rbpdnf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpbx0Given))       ((model)->BSIM4rbpbx0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbpbxlGiven))       ((model)->BSIM4rbpbxl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpbxwGiven))       ((model)->BSIM4rbpbxw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpbxnfGiven))       ((model)->BSIM4rbpbxnf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpby0Given))       ((model)->BSIM4rbpby0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbpbylGiven))       ((model)->BSIM4rbpbyl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpbywGiven))       ((model)->BSIM4rbpbyw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbpbynfGiven))       ((model)->BSIM4rbpbynf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsbx0Given))       ((model)->BSIM4rbsbx0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbsby0Given))       ((model)->BSIM4rbsby0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbdbx0Given))       ((model)->BSIM4rbdbx0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbdby0Given))       ((model)->BSIM4rbdby0 = replayContext.literal(0x1.9000000000000p+6));
      if ((!(model)->BSIM4rbsdbxlGiven))       ((model)->BSIM4rbsdbxl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsdbxwGiven))       ((model)->BSIM4rbsdbxw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsdbxnfGiven))       ((model)->BSIM4rbsdbxnf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsdbylGiven))       ((model)->BSIM4rbsdbyl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsdbywGiven))       ((model)->BSIM4rbsdbyw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rbsdbynfGiven))       ((model)->BSIM4rbsdbynf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4cgslGiven))       ((model)->BSIM4cgsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4cgdlGiven))       ((model)->BSIM4cgdl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ckappasGiven))       ((model)->BSIM4ckappas = replayContext.literal(0x1.3333333333333p-1));
      if ((!(model)->BSIM4ckappadGiven))       ((model)->BSIM4ckappad = (model)->BSIM4ckappas);
      if ((!(model)->BSIM4clcGiven))       ((model)->BSIM4clc = replayContext.literal(0x1.ad7f29abcaf48p-24));
      if ((!(model)->BSIM4cleGiven))       ((model)->BSIM4cle = replayContext.literal(0x1.3333333333333p-1));
      if ((!(model)->BSIM4vfbcvGiven))       ((model)->BSIM4vfbcv = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 14));
      if ((!(model)->BSIM4acdeGiven))       ((model)->BSIM4acde = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4moinGiven))       ((model)->BSIM4moin = replayContext.literal(0x1.e000000000000p+3));
      if ((!(model)->BSIM4noffGiven))       ((model)->BSIM4noff = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4voffcvGiven))       ((model)->BSIM4voffcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dmcgGiven))       ((model)->BSIM4dmcg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dmciGiven))       ((model)->BSIM4dmci = (model)->BSIM4dmcg);
      if ((!(model)->BSIM4dmdgGiven))       ((model)->BSIM4dmdg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dmcgtGiven))       ((model)->BSIM4dmcgt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4xgwGiven))       ((model)->BSIM4xgw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4xglGiven))       ((model)->BSIM4xgl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4rshgGiven))       ((model)->BSIM4rshg = replayContext.literal(0x1.999999999999ap-4));
      if ((!(model)->BSIM4ngconGiven))       ((model)->BSIM4ngcon = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4tcjGiven))       ((model)->BSIM4tcj = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tpbGiven))       ((model)->BSIM4tpb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tcjswGiven))       ((model)->BSIM4tcjsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tpbswGiven))       ((model)->BSIM4tpbsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tcjswgGiven))       ((model)->BSIM4tcjswg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tpbswgGiven))       ((model)->BSIM4tpbswg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcdscGiven))       ((model)->BSIM4lcdsc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcdscbGiven))       ((model)->BSIM4lcdscb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcdscdGiven))       ((model)->BSIM4lcdscd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcitGiven))       ((model)->BSIM4lcit = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnfactorGiven))       ((model)->BSIM4lnfactor = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lxjGiven))       ((model)->BSIM4lxj = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvsatGiven))       ((model)->BSIM4lvsat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4latGiven))       ((model)->BSIM4lat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4la0Given))       ((model)->BSIM4la0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lagsGiven))       ((model)->BSIM4lags = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4la1Given))       ((model)->BSIM4la1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4la2Given))       ((model)->BSIM4la2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lketaGiven))       ((model)->BSIM4lketa = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnsubGiven))       ((model)->BSIM4lnsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lndepGiven))       ((model)->BSIM4lndep = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnsdGiven))       ((model)->BSIM4lnsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lphinGiven))       ((model)->BSIM4lphin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lngateGiven))       ((model)->BSIM4lngate = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvbmGiven))       ((model)->BSIM4lvbm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lxtGiven))       ((model)->BSIM4lxt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lkt1Given))       ((model)->BSIM4lkt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lkt1lGiven))       ((model)->BSIM4lkt1l = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lkt2Given))       ((model)->BSIM4lkt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lk3Given))       ((model)->BSIM4lk3 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lk3bGiven))       ((model)->BSIM4lk3b = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lw0Given))       ((model)->BSIM4lw0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4llpe0Given))       ((model)->BSIM4llpe0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4llpebGiven))       ((model)->BSIM4llpeb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvtp0Given))       ((model)->BSIM4ldvtp0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvtp1Given))       ((model)->BSIM4ldvtp1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt0Given))       ((model)->BSIM4ldvt0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt1Given))       ((model)->BSIM4ldvt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt2Given))       ((model)->BSIM4ldvt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt0wGiven))       ((model)->BSIM4ldvt0w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt1wGiven))       ((model)->BSIM4ldvt1w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldvt2wGiven))       ((model)->BSIM4ldvt2w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldroutGiven))       ((model)->BSIM4ldrout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldsubGiven))       ((model)->BSIM4ldsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvth0Given))       ((model)->BSIM4lvth0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4luaGiven))       ((model)->BSIM4lua = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lua1Given))       ((model)->BSIM4lua1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lubGiven))       ((model)->BSIM4lub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lub1Given))       ((model)->BSIM4lub1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lucGiven))       ((model)->BSIM4luc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4luc1Given))       ((model)->BSIM4luc1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ludGiven))       ((model)->BSIM4lud = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lud1Given))       ((model)->BSIM4lud1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lupGiven))       ((model)->BSIM4lup = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4llpGiven))       ((model)->BSIM4llp = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lu0Given))       ((model)->BSIM4lu0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4luteGiven))       ((model)->BSIM4lute = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvoffGiven))       ((model)->BSIM4lvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lminvGiven))       ((model)->BSIM4lminv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lfproutGiven))       ((model)->BSIM4lfprout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpditsGiven))       ((model)->BSIM4lpdits = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpditsdGiven))       ((model)->BSIM4lpditsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldeltaGiven))       ((model)->BSIM4ldelta = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lrdswGiven))       ((model)->BSIM4lrdsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lrdwGiven))       ((model)->BSIM4lrdw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lrswGiven))       ((model)->BSIM4lrsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lprwbGiven))       ((model)->BSIM4lprwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lprwgGiven))       ((model)->BSIM4lprwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lprtGiven))       ((model)->BSIM4lprt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4leta0Given))       ((model)->BSIM4leta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4letabGiven))       ((model)->BSIM4letab = replayContext.sub(replayContext.literal(0), replayContext.literal(0x0.0p+0), 15));
      if ((!(model)->BSIM4lpclmGiven))       ((model)->BSIM4lpclm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpdibl1Given))       ((model)->BSIM4lpdibl1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpdibl2Given))       ((model)->BSIM4lpdibl2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpdiblbGiven))       ((model)->BSIM4lpdiblb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpscbe1Given))       ((model)->BSIM4lpscbe1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpscbe2Given))       ((model)->BSIM4lpscbe2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpvagGiven))       ((model)->BSIM4lpvag = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lwrGiven))       ((model)->BSIM4lwr = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldwgGiven))       ((model)->BSIM4ldwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ldwbGiven))       ((model)->BSIM4ldwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lb0Given))       ((model)->BSIM4lb0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lb1Given))       ((model)->BSIM4lb1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lalpha0Given))       ((model)->BSIM4lalpha0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lalpha1Given))       ((model)->BSIM4lalpha1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbeta0Given))       ((model)->BSIM4lbeta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lagidlGiven))       ((model)->BSIM4lagidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbgidlGiven))       ((model)->BSIM4lbgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcgidlGiven))       ((model)->BSIM4lcgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4legidlGiven))       ((model)->BSIM4legidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4laigcGiven))       ((model)->BSIM4laigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbigcGiven))       ((model)->BSIM4lbigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcigcGiven))       ((model)->BSIM4lcigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4laigsdGiven))       ((model)->BSIM4laigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbigsdGiven))       ((model)->BSIM4lbigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcigsdGiven))       ((model)->BSIM4lcigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4laigbaccGiven))       ((model)->BSIM4laigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbigbaccGiven))       ((model)->BSIM4lbigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcigbaccGiven))       ((model)->BSIM4lcigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4laigbinvGiven))       ((model)->BSIM4laigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lbigbinvGiven))       ((model)->BSIM4lbigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcigbinvGiven))       ((model)->BSIM4lcigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnigcGiven))       ((model)->BSIM4lnigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnigbinvGiven))       ((model)->BSIM4lnigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnigbaccGiven))       ((model)->BSIM4lnigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lntoxGiven))       ((model)->BSIM4lntox = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4leigbinvGiven))       ((model)->BSIM4leigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpigcdGiven))       ((model)->BSIM4lpigcd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lpoxedgeGiven))       ((model)->BSIM4lpoxedge = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lxrcrg1Given))       ((model)->BSIM4lxrcrg1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lxrcrg2Given))       ((model)->BSIM4lxrcrg2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4leuGiven))       ((model)->BSIM4leu = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvfbGiven))       ((model)->BSIM4lvfb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4llambdaGiven))       ((model)->BSIM4llambda = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvtlGiven))       ((model)->BSIM4lvtl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lxnGiven))       ((model)->BSIM4lxn = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvfbsdoffGiven))       ((model)->BSIM4lvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ltvfbsdoffGiven))       ((model)->BSIM4ltvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ltvoffGiven))       ((model)->BSIM4ltvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcgslGiven))       ((model)->BSIM4lcgsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcgdlGiven))       ((model)->BSIM4lcgdl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lckappasGiven))       ((model)->BSIM4lckappas = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lckappadGiven))       ((model)->BSIM4lckappad = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lclcGiven))       ((model)->BSIM4lclc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcleGiven))       ((model)->BSIM4lcle = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lcfGiven))       ((model)->BSIM4lcf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvfbcvGiven))       ((model)->BSIM4lvfbcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lacdeGiven))       ((model)->BSIM4lacde = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lmoinGiven))       ((model)->BSIM4lmoin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lnoffGiven))       ((model)->BSIM4lnoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvoffcvGiven))       ((model)->BSIM4lvoffcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcdscGiven))       ((model)->BSIM4wcdsc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcdscbGiven))       ((model)->BSIM4wcdscb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcdscdGiven))       ((model)->BSIM4wcdscd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcitGiven))       ((model)->BSIM4wcit = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnfactorGiven))       ((model)->BSIM4wnfactor = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wxjGiven))       ((model)->BSIM4wxj = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvsatGiven))       ((model)->BSIM4wvsat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4watGiven))       ((model)->BSIM4wat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wa0Given))       ((model)->BSIM4wa0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wagsGiven))       ((model)->BSIM4wags = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wa1Given))       ((model)->BSIM4wa1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wa2Given))       ((model)->BSIM4wa2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wketaGiven))       ((model)->BSIM4wketa = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnsubGiven))       ((model)->BSIM4wnsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wndepGiven))       ((model)->BSIM4wndep = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnsdGiven))       ((model)->BSIM4wnsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wphinGiven))       ((model)->BSIM4wphin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wngateGiven))       ((model)->BSIM4wngate = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvbmGiven))       ((model)->BSIM4wvbm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wxtGiven))       ((model)->BSIM4wxt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wkt1Given))       ((model)->BSIM4wkt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wkt1lGiven))       ((model)->BSIM4wkt1l = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wkt2Given))       ((model)->BSIM4wkt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wk3Given))       ((model)->BSIM4wk3 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wk3bGiven))       ((model)->BSIM4wk3b = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ww0Given))       ((model)->BSIM4ww0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wlpe0Given))       ((model)->BSIM4wlpe0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wlpebGiven))       ((model)->BSIM4wlpeb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvtp0Given))       ((model)->BSIM4wdvtp0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvtp1Given))       ((model)->BSIM4wdvtp1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt0Given))       ((model)->BSIM4wdvt0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt1Given))       ((model)->BSIM4wdvt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt2Given))       ((model)->BSIM4wdvt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt0wGiven))       ((model)->BSIM4wdvt0w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt1wGiven))       ((model)->BSIM4wdvt1w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdvt2wGiven))       ((model)->BSIM4wdvt2w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdroutGiven))       ((model)->BSIM4wdrout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdsubGiven))       ((model)->BSIM4wdsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvth0Given))       ((model)->BSIM4wvth0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wuaGiven))       ((model)->BSIM4wua = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wua1Given))       ((model)->BSIM4wua1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wubGiven))       ((model)->BSIM4wub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wub1Given))       ((model)->BSIM4wub1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wucGiven))       ((model)->BSIM4wuc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wuc1Given))       ((model)->BSIM4wuc1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wudGiven))       ((model)->BSIM4wud = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wud1Given))       ((model)->BSIM4wud1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wupGiven))       ((model)->BSIM4wup = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wlpGiven))       ((model)->BSIM4wlp = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wu0Given))       ((model)->BSIM4wu0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wuteGiven))       ((model)->BSIM4wute = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvoffGiven))       ((model)->BSIM4wvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wminvGiven))       ((model)->BSIM4wminv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wfproutGiven))       ((model)->BSIM4wfprout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpditsGiven))       ((model)->BSIM4wpdits = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpditsdGiven))       ((model)->BSIM4wpditsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdeltaGiven))       ((model)->BSIM4wdelta = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wrdswGiven))       ((model)->BSIM4wrdsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wrdwGiven))       ((model)->BSIM4wrdw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wrswGiven))       ((model)->BSIM4wrsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wprwbGiven))       ((model)->BSIM4wprwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wprwgGiven))       ((model)->BSIM4wprwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wprtGiven))       ((model)->BSIM4wprt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4weta0Given))       ((model)->BSIM4weta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wetabGiven))       ((model)->BSIM4wetab = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpclmGiven))       ((model)->BSIM4wpclm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpdibl1Given))       ((model)->BSIM4wpdibl1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpdibl2Given))       ((model)->BSIM4wpdibl2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpdiblbGiven))       ((model)->BSIM4wpdiblb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpscbe1Given))       ((model)->BSIM4wpscbe1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpscbe2Given))       ((model)->BSIM4wpscbe2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpvagGiven))       ((model)->BSIM4wpvag = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wwrGiven))       ((model)->BSIM4wwr = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdwgGiven))       ((model)->BSIM4wdwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wdwbGiven))       ((model)->BSIM4wdwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wb0Given))       ((model)->BSIM4wb0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wb1Given))       ((model)->BSIM4wb1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4walpha0Given))       ((model)->BSIM4walpha0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4walpha1Given))       ((model)->BSIM4walpha1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbeta0Given))       ((model)->BSIM4wbeta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wagidlGiven))       ((model)->BSIM4wagidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbgidlGiven))       ((model)->BSIM4wbgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcgidlGiven))       ((model)->BSIM4wcgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wegidlGiven))       ((model)->BSIM4wegidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4waigcGiven))       ((model)->BSIM4waigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbigcGiven))       ((model)->BSIM4wbigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcigcGiven))       ((model)->BSIM4wcigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4waigsdGiven))       ((model)->BSIM4waigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbigsdGiven))       ((model)->BSIM4wbigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcigsdGiven))       ((model)->BSIM4wcigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4waigbaccGiven))       ((model)->BSIM4waigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbigbaccGiven))       ((model)->BSIM4wbigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcigbaccGiven))       ((model)->BSIM4wcigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4waigbinvGiven))       ((model)->BSIM4waigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wbigbinvGiven))       ((model)->BSIM4wbigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcigbinvGiven))       ((model)->BSIM4wcigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnigcGiven))       ((model)->BSIM4wnigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnigbinvGiven))       ((model)->BSIM4wnigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnigbaccGiven))       ((model)->BSIM4wnigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wntoxGiven))       ((model)->BSIM4wntox = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4weigbinvGiven))       ((model)->BSIM4weigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpigcdGiven))       ((model)->BSIM4wpigcd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wpoxedgeGiven))       ((model)->BSIM4wpoxedge = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wxrcrg1Given))       ((model)->BSIM4wxrcrg1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wxrcrg2Given))       ((model)->BSIM4wxrcrg2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4weuGiven))       ((model)->BSIM4weu = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvfbGiven))       ((model)->BSIM4wvfb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wlambdaGiven))       ((model)->BSIM4wlambda = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvtlGiven))       ((model)->BSIM4wvtl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wxnGiven))       ((model)->BSIM4wxn = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvfbsdoffGiven))       ((model)->BSIM4wvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wtvfbsdoffGiven))       ((model)->BSIM4wtvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wtvoffGiven))       ((model)->BSIM4wtvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcgslGiven))       ((model)->BSIM4wcgsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcgdlGiven))       ((model)->BSIM4wcgdl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wckappasGiven))       ((model)->BSIM4wckappas = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wckappadGiven))       ((model)->BSIM4wckappad = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcfGiven))       ((model)->BSIM4wcf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wclcGiven))       ((model)->BSIM4wclc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wcleGiven))       ((model)->BSIM4wcle = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvfbcvGiven))       ((model)->BSIM4wvfbcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wacdeGiven))       ((model)->BSIM4wacde = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wmoinGiven))       ((model)->BSIM4wmoin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wnoffGiven))       ((model)->BSIM4wnoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvoffcvGiven))       ((model)->BSIM4wvoffcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcdscGiven))       ((model)->BSIM4pcdsc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcdscbGiven))       ((model)->BSIM4pcdscb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcdscdGiven))       ((model)->BSIM4pcdscd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcitGiven))       ((model)->BSIM4pcit = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnfactorGiven))       ((model)->BSIM4pnfactor = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pxjGiven))       ((model)->BSIM4pxj = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvsatGiven))       ((model)->BSIM4pvsat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4patGiven))       ((model)->BSIM4pat = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pa0Given))       ((model)->BSIM4pa0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pagsGiven))       ((model)->BSIM4pags = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pa1Given))       ((model)->BSIM4pa1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pa2Given))       ((model)->BSIM4pa2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pketaGiven))       ((model)->BSIM4pketa = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnsubGiven))       ((model)->BSIM4pnsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pndepGiven))       ((model)->BSIM4pndep = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnsdGiven))       ((model)->BSIM4pnsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pphinGiven))       ((model)->BSIM4pphin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pngateGiven))       ((model)->BSIM4pngate = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvbmGiven))       ((model)->BSIM4pvbm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pxtGiven))       ((model)->BSIM4pxt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pkt1Given))       ((model)->BSIM4pkt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pkt1lGiven))       ((model)->BSIM4pkt1l = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pkt2Given))       ((model)->BSIM4pkt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pk3Given))       ((model)->BSIM4pk3 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pk3bGiven))       ((model)->BSIM4pk3b = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pw0Given))       ((model)->BSIM4pw0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4plpe0Given))       ((model)->BSIM4plpe0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4plpebGiven))       ((model)->BSIM4plpeb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvtp0Given))       ((model)->BSIM4pdvtp0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvtp1Given))       ((model)->BSIM4pdvtp1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt0Given))       ((model)->BSIM4pdvt0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt1Given))       ((model)->BSIM4pdvt1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt2Given))       ((model)->BSIM4pdvt2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt0wGiven))       ((model)->BSIM4pdvt0w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt1wGiven))       ((model)->BSIM4pdvt1w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdvt2wGiven))       ((model)->BSIM4pdvt2w = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdroutGiven))       ((model)->BSIM4pdrout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdsubGiven))       ((model)->BSIM4pdsub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvth0Given))       ((model)->BSIM4pvth0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4puaGiven))       ((model)->BSIM4pua = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pua1Given))       ((model)->BSIM4pua1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pubGiven))       ((model)->BSIM4pub = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pub1Given))       ((model)->BSIM4pub1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pucGiven))       ((model)->BSIM4puc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4puc1Given))       ((model)->BSIM4puc1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pudGiven))       ((model)->BSIM4pud = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pud1Given))       ((model)->BSIM4pud1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pupGiven))       ((model)->BSIM4pup = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4plpGiven))       ((model)->BSIM4plp = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pu0Given))       ((model)->BSIM4pu0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4puteGiven))       ((model)->BSIM4pute = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvoffGiven))       ((model)->BSIM4pvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pminvGiven))       ((model)->BSIM4pminv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pfproutGiven))       ((model)->BSIM4pfprout = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppditsGiven))       ((model)->BSIM4ppdits = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppditsdGiven))       ((model)->BSIM4ppditsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdeltaGiven))       ((model)->BSIM4pdelta = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4prdswGiven))       ((model)->BSIM4prdsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4prdwGiven))       ((model)->BSIM4prdw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4prswGiven))       ((model)->BSIM4prsw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pprwbGiven))       ((model)->BSIM4pprwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pprwgGiven))       ((model)->BSIM4pprwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pprtGiven))       ((model)->BSIM4pprt = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4peta0Given))       ((model)->BSIM4peta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4petabGiven))       ((model)->BSIM4petab = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppclmGiven))       ((model)->BSIM4ppclm = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppdibl1Given))       ((model)->BSIM4ppdibl1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppdibl2Given))       ((model)->BSIM4ppdibl2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppdiblbGiven))       ((model)->BSIM4ppdiblb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppscbe1Given))       ((model)->BSIM4ppscbe1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppscbe2Given))       ((model)->BSIM4ppscbe2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppvagGiven))       ((model)->BSIM4ppvag = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pwrGiven))       ((model)->BSIM4pwr = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdwgGiven))       ((model)->BSIM4pdwg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pdwbGiven))       ((model)->BSIM4pdwb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pb0Given))       ((model)->BSIM4pb0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pb1Given))       ((model)->BSIM4pb1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4palpha0Given))       ((model)->BSIM4palpha0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4palpha1Given))       ((model)->BSIM4palpha1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbeta0Given))       ((model)->BSIM4pbeta0 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pagidlGiven))       ((model)->BSIM4pagidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbgidlGiven))       ((model)->BSIM4pbgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcgidlGiven))       ((model)->BSIM4pcgidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pegidlGiven))       ((model)->BSIM4pegidl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4paigcGiven))       ((model)->BSIM4paigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbigcGiven))       ((model)->BSIM4pbigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcigcGiven))       ((model)->BSIM4pcigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4paigsdGiven))       ((model)->BSIM4paigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbigsdGiven))       ((model)->BSIM4pbigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcigsdGiven))       ((model)->BSIM4pcigsd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4paigbaccGiven))       ((model)->BSIM4paigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbigbaccGiven))       ((model)->BSIM4pbigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcigbaccGiven))       ((model)->BSIM4pcigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4paigbinvGiven))       ((model)->BSIM4paigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pbigbinvGiven))       ((model)->BSIM4pbigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcigbinvGiven))       ((model)->BSIM4pcigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnigcGiven))       ((model)->BSIM4pnigc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnigbinvGiven))       ((model)->BSIM4pnigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnigbaccGiven))       ((model)->BSIM4pnigbacc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pntoxGiven))       ((model)->BSIM4pntox = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4peigbinvGiven))       ((model)->BSIM4peigbinv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppigcdGiven))       ((model)->BSIM4ppigcd = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ppoxedgeGiven))       ((model)->BSIM4ppoxedge = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pxrcrg1Given))       ((model)->BSIM4pxrcrg1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pxrcrg2Given))       ((model)->BSIM4pxrcrg2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4peuGiven))       ((model)->BSIM4peu = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvfbGiven))       ((model)->BSIM4pvfb = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4plambdaGiven))       ((model)->BSIM4plambda = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvtlGiven))       ((model)->BSIM4pvtl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pxnGiven))       ((model)->BSIM4pxn = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvfbsdoffGiven))       ((model)->BSIM4pvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ptvfbsdoffGiven))       ((model)->BSIM4ptvfbsdoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ptvoffGiven))       ((model)->BSIM4ptvoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcgslGiven))       ((model)->BSIM4pcgsl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcgdlGiven))       ((model)->BSIM4pcgdl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pckappasGiven))       ((model)->BSIM4pckappas = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pckappadGiven))       ((model)->BSIM4pckappad = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcfGiven))       ((model)->BSIM4pcf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pclcGiven))       ((model)->BSIM4pclc = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pcleGiven))       ((model)->BSIM4pcle = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvfbcvGiven))       ((model)->BSIM4pvfbcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pacdeGiven))       ((model)->BSIM4pacde = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pmoinGiven))       ((model)->BSIM4pmoin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pnoffGiven))       ((model)->BSIM4pnoff = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvoffcvGiven))       ((model)->BSIM4pvoffcv = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4gamma1Given))       ((model)->BSIM4gamma1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lgamma1Given))       ((model)->BSIM4lgamma1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wgamma1Given))       ((model)->BSIM4wgamma1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pgamma1Given))       ((model)->BSIM4pgamma1 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4gamma2Given))       ((model)->BSIM4gamma2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lgamma2Given))       ((model)->BSIM4lgamma2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wgamma2Given))       ((model)->BSIM4wgamma2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pgamma2Given))       ((model)->BSIM4pgamma2 = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4vbxGiven))       ((model)->BSIM4vbx = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4lvbxGiven))       ((model)->BSIM4lvbx = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wvbxGiven))       ((model)->BSIM4wvbx = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4pvbxGiven))       ((model)->BSIM4pvbx = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tnomGiven))       ((model)->BSIM4tnom = (ckt)->CKTnomTemp);
      if ((!(model)->BSIM4LintGiven))       ((model)->BSIM4Lint = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4LlGiven))       ((model)->BSIM4Ll = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4LlcGiven))       ((model)->BSIM4Llc = (model)->BSIM4Ll);
      if ((!(model)->BSIM4LlnGiven))       ((model)->BSIM4Lln = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4LwGiven))       ((model)->BSIM4Lw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4LwcGiven))       ((model)->BSIM4Lwc = (model)->BSIM4Lw);
      if ((!(model)->BSIM4LwnGiven))       ((model)->BSIM4Lwn = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4LwlGiven))       ((model)->BSIM4Lwl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4LwlcGiven))       ((model)->BSIM4Lwlc = (model)->BSIM4Lwl);
      if ((!(model)->BSIM4LminGiven))       ((model)->BSIM4Lmin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4LmaxGiven))       ((model)->BSIM4Lmax = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4WintGiven))       ((model)->BSIM4Wint = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4WlGiven))       ((model)->BSIM4Wl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4WlcGiven))       ((model)->BSIM4Wlc = (model)->BSIM4Wl);
      if ((!(model)->BSIM4WlnGiven))       ((model)->BSIM4Wln = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4WwGiven))       ((model)->BSIM4Ww = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4WwcGiven))       ((model)->BSIM4Wwc = (model)->BSIM4Ww);
      if ((!(model)->BSIM4WwnGiven))       ((model)->BSIM4Wwn = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4WwlGiven))       ((model)->BSIM4Wwl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4WwlcGiven))       ((model)->BSIM4Wwlc = (model)->BSIM4Wwl);
      if ((!(model)->BSIM4WminGiven))       ((model)->BSIM4Wmin = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4WmaxGiven))       ((model)->BSIM4Wmax = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4dwcGiven))       ((model)->BSIM4dwc = (model)->BSIM4Wint);
      if ((!(model)->BSIM4dlcGiven))       ((model)->BSIM4dlc = (model)->BSIM4Lint);
      if ((!(model)->BSIM4xlGiven))       ((model)->BSIM4xl = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4xwGiven))       ((model)->BSIM4xw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4dlcigGiven))       ((model)->BSIM4dlcig = (model)->BSIM4Lint);
      if ((!(model)->BSIM4dwjGiven))       ((model)->BSIM4dwj = (model)->BSIM4dwc);
      if ((!(model)->BSIM4cfGiven))       ((model)->BSIM4cf = replayContext.mul(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (model)->BSIM4epsrox, 16), replayContext.literal(0x1.37875d0e296eap-37), 17), replayContext.literal(0x1.921fb54524550p+1), 18), replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.literal(0x1.ad7f29abcaf48p-22), (model)->BSIM4toxe, 19), 20), 21), 22));
      if ((!(model)->BSIM4xpartGiven))       ((model)->BSIM4xpart = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4sheetResistanceGiven))       ((model)->BSIM4sheetResistance = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4SunitAreaJctCapGiven))       ((model)->BSIM4SunitAreaJctCap = replayContext.literal(0x1.0624dd2f1a9fcp-11));
      if ((!(model)->BSIM4DunitAreaJctCapGiven))       ((model)->BSIM4DunitAreaJctCap = (model)->BSIM4SunitAreaJctCap);
      if ((!(model)->BSIM4SunitLengthSidewallJctCapGiven))       ((model)->BSIM4SunitLengthSidewallJctCap = replayContext.literal(0x1.12e0be826d695p-31));
      if ((!(model)->BSIM4DunitLengthSidewallJctCapGiven))       ((model)->BSIM4DunitLengthSidewallJctCap = (model)->BSIM4SunitLengthSidewallJctCap);
      if ((!(model)->BSIM4SunitLengthGateSidewallJctCapGiven))       ((model)->BSIM4SunitLengthGateSidewallJctCap = (model)->BSIM4SunitLengthSidewallJctCap);
      if ((!(model)->BSIM4DunitLengthGateSidewallJctCapGiven))       ((model)->BSIM4DunitLengthGateSidewallJctCap = (model)->BSIM4SunitLengthGateSidewallJctCap);
      if ((!(model)->BSIM4SjctSatCurDensityGiven))       ((model)->BSIM4SjctSatCurDensity = replayContext.literal(0x1.a36e2eb1c432dp-14));
      if ((!(model)->BSIM4DjctSatCurDensityGiven))       ((model)->BSIM4DjctSatCurDensity = (model)->BSIM4SjctSatCurDensity);
      if ((!(model)->BSIM4SjctSidewallSatCurDensityGiven))       ((model)->BSIM4SjctSidewallSatCurDensity = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4DjctSidewallSatCurDensityGiven))       ((model)->BSIM4DjctSidewallSatCurDensity = (model)->BSIM4SjctSidewallSatCurDensity);
      if ((!(model)->BSIM4SjctGateSidewallSatCurDensityGiven))       ((model)->BSIM4SjctGateSidewallSatCurDensity = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4DjctGateSidewallSatCurDensityGiven))       ((model)->BSIM4DjctGateSidewallSatCurDensity = (model)->BSIM4SjctGateSidewallSatCurDensity);
      if ((!(model)->BSIM4SbulkJctPotentialGiven))       ((model)->BSIM4SbulkJctPotential = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4DbulkJctPotentialGiven))       ((model)->BSIM4DbulkJctPotential = (model)->BSIM4SbulkJctPotential);
      if ((!(model)->BSIM4SsidewallJctPotentialGiven))       ((model)->BSIM4SsidewallJctPotential = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4DsidewallJctPotentialGiven))       ((model)->BSIM4DsidewallJctPotential = (model)->BSIM4SsidewallJctPotential);
      if ((!(model)->BSIM4SGatesidewallJctPotentialGiven))       ((model)->BSIM4SGatesidewallJctPotential = (model)->BSIM4SsidewallJctPotential);
      if ((!(model)->BSIM4DGatesidewallJctPotentialGiven))       ((model)->BSIM4DGatesidewallJctPotential = (model)->BSIM4SGatesidewallJctPotential);
      if ((!(model)->BSIM4SbulkJctBotGradingCoeffGiven))       ((model)->BSIM4SbulkJctBotGradingCoeff = replayContext.literal(0x1.0000000000000p-1));
      if ((!(model)->BSIM4DbulkJctBotGradingCoeffGiven))       ((model)->BSIM4DbulkJctBotGradingCoeff = (model)->BSIM4SbulkJctBotGradingCoeff);
      if ((!(model)->BSIM4SbulkJctSideGradingCoeffGiven))       ((model)->BSIM4SbulkJctSideGradingCoeff = replayContext.literal(0x1.51eb851eb851fp-2));
      if ((!(model)->BSIM4DbulkJctSideGradingCoeffGiven))       ((model)->BSIM4DbulkJctSideGradingCoeff = (model)->BSIM4SbulkJctSideGradingCoeff);
      if ((!(model)->BSIM4SbulkJctGateSideGradingCoeffGiven))       ((model)->BSIM4SbulkJctGateSideGradingCoeff = (model)->BSIM4SbulkJctSideGradingCoeff);
      if ((!(model)->BSIM4DbulkJctGateSideGradingCoeffGiven))       ((model)->BSIM4DbulkJctGateSideGradingCoeff = (model)->BSIM4SbulkJctGateSideGradingCoeff);
      if ((!(model)->BSIM4SjctEmissionCoeffGiven))       ((model)->BSIM4SjctEmissionCoeff = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4DjctEmissionCoeffGiven))       ((model)->BSIM4DjctEmissionCoeff = (model)->BSIM4SjctEmissionCoeff);
      if ((!(model)->BSIM4SjctTempExponentGiven))       ((model)->BSIM4SjctTempExponent = replayContext.literal(0x1.8000000000000p+1));
      if ((!(model)->BSIM4DjctTempExponentGiven))       ((model)->BSIM4DjctTempExponent = (model)->BSIM4SjctTempExponent);
      if ((!(model)->BSIM4jtssGiven))       ((model)->BSIM4jtss = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4jtsdGiven))       ((model)->BSIM4jtsd = (model)->BSIM4jtss);
      if ((!(model)->BSIM4jtsswsGiven))       ((model)->BSIM4jtssws = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4jtsswdGiven))       ((model)->BSIM4jtsswd = (model)->BSIM4jtssws);
      if ((!(model)->BSIM4jtsswgsGiven))       ((model)->BSIM4jtsswgs = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4jtsswgdGiven))       ((model)->BSIM4jtsswgd = (model)->BSIM4jtsswgs);
      if ((!(model)->BSIM4njtsGiven))       ((model)->BSIM4njts = replayContext.literal(0x1.4000000000000p+4));
      if ((!(model)->BSIM4njtsswGiven))       ((model)->BSIM4njtssw = replayContext.literal(0x1.4000000000000p+4));
      if ((!(model)->BSIM4njtsswgGiven))       ((model)->BSIM4njtsswg = replayContext.literal(0x1.4000000000000p+4));
      if ((!(model)->BSIM4xtssGiven))       ((model)->BSIM4xtss = replayContext.literal(0x1.47ae147ae147bp-6));
      if ((!(model)->BSIM4xtsdGiven))       ((model)->BSIM4xtsd = (model)->BSIM4xtss);
      if ((!(model)->BSIM4xtsswsGiven))       ((model)->BSIM4xtssws = replayContext.literal(0x1.47ae147ae147bp-6));
      if ((!(model)->BSIM4xtsswdGiven))       ((model)->BSIM4xtsswd = (model)->BSIM4xtssws);
      if ((!(model)->BSIM4xtsswgsGiven))       ((model)->BSIM4xtsswgs = replayContext.literal(0x1.47ae147ae147bp-6));
      if ((!(model)->BSIM4xtsswgdGiven))       ((model)->BSIM4xtsswgd = (model)->BSIM4xtsswgs);
      if ((!(model)->BSIM4tnjtsGiven))       ((model)->BSIM4tnjts = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tnjtsswGiven))       ((model)->BSIM4tnjtssw = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4tnjtsswgGiven))       ((model)->BSIM4tnjtsswg = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4vtssGiven))       ((model)->BSIM4vtss = replayContext.literal(0x1.4000000000000p+3));
      if ((!(model)->BSIM4vtsdGiven))       ((model)->BSIM4vtsd = (model)->BSIM4vtss);
      if ((!(model)->BSIM4vtsswsGiven))       ((model)->BSIM4vtssws = replayContext.literal(0x1.4000000000000p+3));
      if ((!(model)->BSIM4vtsswdGiven))       ((model)->BSIM4vtsswd = (model)->BSIM4vtssws);
      if ((!(model)->BSIM4vtsswgsGiven))       ((model)->BSIM4vtsswgs = replayContext.literal(0x1.4000000000000p+3));
      if ((!(model)->BSIM4vtsswgdGiven))       ((model)->BSIM4vtsswgd = (model)->BSIM4vtsswgs);
      if ((!(model)->BSIM4oxideTrapDensityAGiven)) {
        if (((model)->BSIM4type == 1))         ((model)->BSIM4oxideTrapDensityA = replayContext.literal(0x1.cb2d6f618c879p+138)); else         ((model)->BSIM4oxideTrapDensityA = replayContext.literal(0x1.6bb2acfde2705p+135));
      }
      if ((!(model)->BSIM4oxideTrapDensityBGiven)) {
        if (((model)->BSIM4type == 1))         ((model)->BSIM4oxideTrapDensityB = replayContext.literal(0x1.027e72f1f1281p+88)); else         ((model)->BSIM4oxideTrapDensityB = replayContext.literal(0x1.8d0bf423c03d9p+83));
      }
      if ((!(model)->BSIM4oxideTrapDensityCGiven))       ((model)->BSIM4oxideTrapDensityC = replayContext.literal(0x1.04c533c000000p+33));
      if ((!(model)->BSIM4emGiven))       ((model)->BSIM4em = replayContext.literal(0x1.38ce200000000p+25));
      if ((!(model)->BSIM4efGiven))       ((model)->BSIM4ef = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4afGiven))       ((model)->BSIM4af = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4kfGiven))       ((model)->BSIM4kf = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4sarefGiven))       ((model)->BSIM4saref = replayContext.literal(0x1.0c6f7a0b5ed8dp-20));
      if ((!(model)->BSIM4sbrefGiven))       ((model)->BSIM4sbref = replayContext.literal(0x1.0c6f7a0b5ed8dp-20));
      if ((!(model)->BSIM4wlodGiven))       ((model)->BSIM4wlod = replayContext.scalar(0));
      if ((!(model)->BSIM4ku0Given))       ((model)->BSIM4ku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4kvsatGiven))       ((model)->BSIM4kvsat = replayContext.scalar(0));
      if ((!(model)->BSIM4kvth0Given))       ((model)->BSIM4kvth0 = replayContext.scalar(0));
      if ((!(model)->BSIM4tku0Given))       ((model)->BSIM4tku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4llodku0Given))       ((model)->BSIM4llodku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4wlodku0Given))       ((model)->BSIM4wlodku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4llodvthGiven))       ((model)->BSIM4llodvth = replayContext.scalar(0));
      if ((!(model)->BSIM4wlodvthGiven))       ((model)->BSIM4wlodvth = replayContext.scalar(0));
      if ((!(model)->BSIM4lku0Given))       ((model)->BSIM4lku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4wku0Given))       ((model)->BSIM4wku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4pku0Given))       ((model)->BSIM4pku0 = replayContext.scalar(0));
      if ((!(model)->BSIM4lkvth0Given))       ((model)->BSIM4lkvth0 = replayContext.scalar(0));
      if ((!(model)->BSIM4wkvth0Given))       ((model)->BSIM4wkvth0 = replayContext.scalar(0));
      if ((!(model)->BSIM4pkvth0Given))       ((model)->BSIM4pkvth0 = replayContext.scalar(0));
      if ((!(model)->BSIM4stk2Given))       ((model)->BSIM4stk2 = replayContext.scalar(0));
      if ((!(model)->BSIM4lodk2Given))       ((model)->BSIM4lodk2 = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4steta0Given))       ((model)->BSIM4steta0 = replayContext.scalar(0));
      if ((!(model)->BSIM4lodeta0Given))       ((model)->BSIM4lodeta0 = replayContext.literal(0x1.0000000000000p+0));
      if ((!(model)->BSIM4webGiven))       ((model)->BSIM4web = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4wecGiven))       ((model)->BSIM4wec = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4kvth0weGiven))       ((model)->BSIM4kvth0we = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4k2weGiven))       ((model)->BSIM4k2we = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4ku0weGiven))       ((model)->BSIM4ku0we = replayContext.literal(0x0.0p+0));
      if ((!(model)->BSIM4screfGiven))       ((model)->BSIM4scref = replayContext.literal(0x1.0c6f7a0b5ed8dp-20));
      if ((!(model)->BSIM4wpemodGiven))       ((model)->BSIM4wpemod = replayContext.scalar(0)); else       if (((replayContext.compare(Comparison::notEqual, (model)->BSIM4wpemod, replayContext.scalar(0), 23)) && (replayContext.compare(Comparison::notEqual, (model)->BSIM4wpemod, replayContext.scalar(1), 24)))) {
        ((model)->BSIM4wpemod = replayContext.scalar(0));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(31627), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: wpemod has been set to its default value: 0.\n");
      }
      if ((!(model)->BSIM4lkvth0weGiven))       ((model)->BSIM4lkvth0we = replayContext.scalar(0));
      if ((!(model)->BSIM4lk2weGiven))       ((model)->BSIM4lk2we = replayContext.scalar(0));
      if ((!(model)->BSIM4lku0weGiven))       ((model)->BSIM4lku0we = replayContext.scalar(0));
      if ((!(model)->BSIM4wkvth0weGiven))       ((model)->BSIM4wkvth0we = replayContext.scalar(0));
      if ((!(model)->BSIM4wk2weGiven))       ((model)->BSIM4wk2we = replayContext.scalar(0));
      if ((!(model)->BSIM4wku0weGiven))       ((model)->BSIM4wku0we = replayContext.scalar(0));
      if ((!(model)->BSIM4pkvth0weGiven))       ((model)->BSIM4pkvth0we = replayContext.scalar(0));
      if ((!(model)->BSIM4pk2weGiven))       ((model)->BSIM4pk2we = replayContext.scalar(0));
      if ((!(model)->BSIM4pku0weGiven))       ((model)->BSIM4pku0we = replayContext.scalar(0));
      (DMCGeff = replayContext.sub((model)->BSIM4dmcg, (model)->BSIM4dmcgt, 25));
      (DMCIeff = (model)->BSIM4dmci);
      (DMDGeff = replayContext.sub((model)->BSIM4dmdg, (model)->BSIM4dmcgt, 26));
      for ((here = (model)->BSIM4instances); (here != (BSIM4instance *)(((void *)(0)))); (here = (here)->BSIM4nextInstance)) {
        replayContext.iteration();
{
          ((here)->BSIM4states = (*states));
          ((*states) += 29);
          if ((!(here)->BSIM4lGiven))           ((here)->BSIM4l = replayContext.literal(0x1.4f8b588e368f1p-18));
          if ((!(here)->BSIM4wGiven))           ((here)->BSIM4w = replayContext.literal(0x1.4f8b588e368f1p-18));
          if ((!(here)->BSIM4nfGiven))           ((here)->BSIM4nf = replayContext.literal(0x1.0000000000000p+0));
          if ((!(here)->BSIM4minGiven))           ((here)->BSIM4min = 0);
          if ((!(here)->BSIM4icVDSGiven))           ((here)->BSIM4icVDS = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4icVGSGiven))           ((here)->BSIM4icVGS = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4icVBSGiven))           ((here)->BSIM4icVBS = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4drainAreaGiven))           ((here)->BSIM4drainArea = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4drainPerimeterGiven))           ((here)->BSIM4drainPerimeter = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4drainSquaresGiven))           ((here)->BSIM4drainSquares = replayContext.literal(0x1.0000000000000p+0));
          if ((!(here)->BSIM4sourceAreaGiven))           ((here)->BSIM4sourceArea = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4sourcePerimeterGiven))           ((here)->BSIM4sourcePerimeter = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4sourceSquaresGiven))           ((here)->BSIM4sourceSquares = replayContext.literal(0x1.0000000000000p+0));
          if ((!(here)->BSIM4rbdbGiven))           ((here)->BSIM4rbdb = (model)->BSIM4rbdb);
          if ((!(here)->BSIM4rbsbGiven))           ((here)->BSIM4rbsb = (model)->BSIM4rbsb);
          if ((!(here)->BSIM4rbpbGiven))           ((here)->BSIM4rbpb = (model)->BSIM4rbpb);
          if ((!(here)->BSIM4rbpsGiven))           ((here)->BSIM4rbps = (model)->BSIM4rbps);
          if ((!(here)->BSIM4rbpdGiven))           ((here)->BSIM4rbpd = (model)->BSIM4rbpd);
          if ((!(here)->BSIM4delvtoGiven))           ((here)->BSIM4delvto = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4xgwGiven))           ((here)->BSIM4xgw = (model)->BSIM4xgw);
          if ((!(here)->BSIM4ngconGiven))           ((here)->BSIM4ngcon = (model)->BSIM4ngcon);
          if ((!(here)->BSIM4rbodyModGiven))           ((here)->BSIM4rbodyMod = (model)->BSIM4rbodyMod); else           if ((((((here)->BSIM4rbodyMod != 0)) && (((here)->BSIM4rbodyMod != 1))) && (((here)->BSIM4rbodyMod != 2)))) {
            ((here)->BSIM4rbodyMod = (model)->BSIM4rbodyMod);
            cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(31715), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 100, replayContext.scalar((model)->BSIM4rbodyMod), "Warning: rbodyMod has been set to its global value %d.\n", (model)->BSIM4rbodyMod);
          }
          if ((!(here)->BSIM4rgateModGiven))           ((here)->BSIM4rgateMod = (model)->BSIM4rgateMod); else           if (((((((here)->BSIM4rgateMod != 0)) && (((here)->BSIM4rgateMod != 1))) && (((here)->BSIM4rgateMod != 2))) && (((here)->BSIM4rgateMod != 3)))) {
            ((here)->BSIM4rgateMod = (model)->BSIM4rgateMod);
            cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(31724), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 99, replayContext.scalar((model)->BSIM4rgateMod), "Warning: rgateMod has been set to its global value %d.\n", (model)->BSIM4rgateMod);
          }
          if ((!(here)->BSIM4geoModGiven))           ((here)->BSIM4geoMod = (model)->BSIM4geoMod);
          if ((!(here)->BSIM4rgeoModGiven))           ((here)->BSIM4rgeoMod = replayContext.integer(replayContext.literal(0x0.0p+0), 27));
          if ((!(here)->BSIM4trnqsModGiven))           ((here)->BSIM4trnqsMod = (model)->BSIM4trnqsMod); else           if (((((here)->BSIM4trnqsMod != 0)) && (((here)->BSIM4trnqsMod != 1)))) {
            ((here)->BSIM4trnqsMod = (model)->BSIM4trnqsMod);
            cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(31736), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 102, replayContext.scalar((model)->BSIM4trnqsMod), "Warning: trnqsMod has been set to its global value %d.\n", (model)->BSIM4trnqsMod);
          }
          if ((!(here)->BSIM4acnqsModGiven))           ((here)->BSIM4acnqsMod = (model)->BSIM4acnqsMod); else           if (((((here)->BSIM4acnqsMod != 0)) && (((here)->BSIM4acnqsMod != 1)))) {
            ((here)->BSIM4acnqsMod = (model)->BSIM4acnqsMod);
            cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(31744), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 92, replayContext.scalar((model)->BSIM4acnqsMod), "Warning: acnqsMod has been set to its global value %d.\n", (model)->BSIM4acnqsMod);
          }
          if ((!(here)->BSIM4saGiven))           ((here)->BSIM4sa = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4sbGiven))           ((here)->BSIM4sb = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4sdGiven))           ((here)->BSIM4sd = replayContext.mul(replayContext.scalar(2), (model)->BSIM4dmcg, 28));
          if ((!(here)->BSIM4scaGiven))           ((here)->BSIM4sca = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4scbGiven))           ((here)->BSIM4scb = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4sccGiven))           ((here)->BSIM4scc = replayContext.literal(0x0.0p+0));
          if ((!(here)->BSIM4scGiven))           ((here)->BSIM4sc = replayContext.literal(0x0.0p+0));
          (createNode = 0);
          if (((((model)->BSIM4rdsMod != 0)) || ((((model)->BSIM4tnoiMod != 0) && noiseAnalGiven)))) {
            (createNode = 1);
          } else           if (replayContext.compare(Comparison::greater, (model)->BSIM4sheetResistance, replayContext.scalar(0), 29)) {
            if ((static_cast<int>((here)->BSIM4drainSquaresGiven) && replayContext.compare(Comparison::greater, (here)->BSIM4drainSquares, replayContext.scalar(0), 30))) {
              (createNode = 1);
            } else             if (((!(here)->BSIM4drainSquaresGiven) && (((here)->BSIM4rgeoMod != 0)))) {
              cs_bsim45_RdseffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4rgeoMod, (here)->BSIM4min, (here)->BSIM4w, (model)->BSIM4sheetResistance, DMCGeff, DMCIeff, DMDGeff, 0, (&Rtot));
              if (replayContext.compare(Comparison::greater, Rtot, replayContext.scalar(0), 31))               (createNode = 1);
            }
          }
          if (((createNode != 0) && (((here)->BSIM4dNodePrime == 0)))) {
            (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "drain"));
            if (error)             return (error);
            ((here)->BSIM4dNodePrime = (tmp)->number);
          } else {
            ((here)->BSIM4dNodePrime = (here)->BSIM4dNode);
          }
          (createNode = 0);
          if (((((model)->BSIM4rdsMod != 0)) || ((((model)->BSIM4tnoiMod != 0) && noiseAnalGiven)))) {
            (createNode = 1);
          } else           if (replayContext.compare(Comparison::greater, (model)->BSIM4sheetResistance, replayContext.scalar(0), 32)) {
            if ((static_cast<int>((here)->BSIM4sourceSquaresGiven) && replayContext.compare(Comparison::greater, (here)->BSIM4sourceSquares, replayContext.scalar(0), 33))) {
              (createNode = 1);
            } else             if (((!(here)->BSIM4sourceSquaresGiven) && (((here)->BSIM4rgeoMod != 0)))) {
              cs_bsim45_RdseffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4rgeoMod, (here)->BSIM4min, (here)->BSIM4w, (model)->BSIM4sheetResistance, DMCGeff, DMCIeff, DMDGeff, 1, (&Rtot));
              if (replayContext.compare(Comparison::greater, Rtot, replayContext.scalar(0), 34))               (createNode = 1);
            }
          }
          if (((createNode != 0) && ((here)->BSIM4sNodePrime == 0))) {
            (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "source"));
            if (error)             return (error);
            ((here)->BSIM4sNodePrime = (tmp)->number);
          } else           ((here)->BSIM4sNodePrime = (here)->BSIM4sNode);
          if (((((here)->BSIM4rgateMod > 0)) && (((here)->BSIM4gNodePrime == 0)))) {
            (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "gate"));
            if (error)             return (error);
            ((here)->BSIM4gNodePrime = (tmp)->number);
          } else           ((here)->BSIM4gNodePrime = (here)->BSIM4gNodeExt);
          if (((((here)->BSIM4rgateMod == 3)) && (((here)->BSIM4gNodeMid == 0)))) {
            (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "midgate"));
            if (error)             return (error);
            ((here)->BSIM4gNodeMid = (tmp)->number);
          } else           ((here)->BSIM4gNodeMid = (here)->BSIM4gNodeExt);
          if (((((here)->BSIM4rbodyMod == 1)) || (((here)->BSIM4rbodyMod == 2)))) {
            if (((here)->BSIM4dbNode == 0)) {
              (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "dbody"));
              if (error)               return (error);
              ((here)->BSIM4dbNode = (tmp)->number);
            }
            if (((here)->BSIM4bNodePrime == 0)) {
              (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "body"));
              if (error)               return (error);
              ((here)->BSIM4bNodePrime = (tmp)->number);
            }
            if (((here)->BSIM4sbNode == 0)) {
              (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "sbody"));
              if (error)               return (error);
              ((here)->BSIM4sbNode = (tmp)->number);
            }
          } else           ((here)->BSIM4dbNode = ((here)->BSIM4bNodePrime = ((here)->BSIM4sbNode = (here)->BSIM4bNode)));
          if ((((here)->BSIM4trnqsMod) && (((here)->BSIM4qNode == 0)))) {
            (error = CKTmkVolt(replayContext, ckt, (&tmp), (here)->BSIM4name, "charge"));
            if (error)             return (error);
            ((here)->BSIM4qNode = (tmp)->number);
          } else           ((here)->BSIM4qNode = 0);
          if (((((here)->BSIM4DPbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4GPbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4BPdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4BPgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4BPspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4BPbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DdPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNode, (here)->BSIM4dNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4GPgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SsPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNode, (here)->BSIM4sNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DPdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNode, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4GPdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4GPspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNode, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DPspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DPdPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4dNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DPgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPsPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4sNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4QqPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4qNode, (here)->BSIM4qNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4QbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4qNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4QdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4qNode, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4QspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4qNode, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4QgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4qNode, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4DPqPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4qNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4SPqPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4qNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((((here)->BSIM4GPqPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4qNode))) == (Scalar *)(((void *)(0))))) {
            return (2);
          }
          if (((here)->BSIM4rgateMod != 0)) {
            if (((((here)->BSIM4GEgePtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4gNodeExt))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GEgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GPgePtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4gNodeExt))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GEdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GEspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GEbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMgePtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4gNodeExt))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GMbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeMid, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DPgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GPgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodePrime, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4GEgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4gNodeExt, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SPgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BPgmPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4gNodeMid))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
          }
          if (((((here)->BSIM4rbodyMod == 1)) || (((here)->BSIM4rbodyMod == 2)))) {
            if (((((here)->BSIM4DPdbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNodePrime, (here)->BSIM4dbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SPsbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNodePrime, (here)->BSIM4sbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DBdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dbNode, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DBdbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dbNode, (here)->BSIM4dbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DBbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dbNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DBbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dbNode, (here)->BSIM4bNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BPdbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4dbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BPbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4bNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BPsbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNodePrime, (here)->BSIM4sbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SBspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sbNode, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SBbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sbNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SBbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sbNode, (here)->BSIM4bNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SBsbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sbNode, (here)->BSIM4sbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BdbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNode, (here)->BSIM4dbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BsbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNode, (here)->BSIM4sbNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4BbPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4bNode, (here)->BSIM4bNode))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
          }
          if ((model)->BSIM4rdsMod) {
            if (((((here)->BSIM4DgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNode, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DspPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNode, (here)->BSIM4sNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4DbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4dNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SdpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNode, (here)->BSIM4dNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SgpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNode, (here)->BSIM4gNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
            if (((((here)->BSIM4SbpPtr = SMPmakeElt(replayContext, matrix, (here)->BSIM4sNode, (here)->BSIM4bNodePrime))) == (Scalar *)(((void *)(0))))) {
              return (2);
            }
          }
        }
      }
    }
  }
  return (0);
}

int cs_bsim45_DioIjthVjmEval(Replay& replayContext, Scalar Nvtm, Scalar Ijth, Scalar Isb, Scalar XExpBV, Scalar * Vjm) {
  Scalar Tb;
  Scalar Tc;
  Scalar EVjmovNv;
  (Tc = XExpBV);
  (Tb = replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(Ijth, Isb, 35), 36), Tc, 37));
  (EVjmovNv = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(Tb, replayContext.sqrt(replayContext.add(replayContext.mul(Tb, Tb, 38), replayContext.mul(replayContext.literal(0x1.0000000000000p+2), Tc, 39), 40), 41), 42)), 43));
  ((*Vjm) = replayContext.mul(Nvtm, replayContext.log(EVjmovNv, 44), 45));
  return 0;
}

int cs_bsim45_temp(Replay& replayContext, GENmodel * inModel, CKTcircuit * ckt) {
  BSIM4model * model = (BSIM4model *)(inModel);
  BSIM4instance * here;
  struct bsim4SizeDependParam * pSizeDependParamKnot;
  struct bsim4SizeDependParam * pLastKnot;
  struct bsim4SizeDependParam * pParam;
  Scalar tmp;
  Scalar tmp1;
  Scalar tmp2;
  Scalar tmp3;
  Scalar Eg;
  Scalar Eg0;
  Scalar ni;
  Scalar T0;
  Scalar T1;
  Scalar T2;
  Scalar T3;
  Scalar T4;
  Scalar T5;
  Scalar T6;
  Scalar T7;
  Scalar T8;
  Scalar T9;
  Scalar Lnew;
  Scalar Wnew;
  Scalar delTemp;
  Scalar Temp;
  Scalar TRatio;
  Scalar Inv_L;
  Scalar Inv_W;
  Scalar Inv_LW;
  Scalar Dw;
  Scalar Dl;
  Scalar Vtm0;
  Scalar Tnom;
  Scalar dumPs;
  Scalar dumPd;
  Scalar dumAs;
  Scalar dumAd;
  Scalar PowWeffWr;
  Scalar DMCGeff;
  Scalar DMCIeff;
  Scalar DMDGeff;
  Scalar Nvtms;
  Scalar Nvtmd;
  Scalar SourceSatCurrent;
  Scalar DrainSatCurrent;
  Scalar T10;
  Scalar Inv_saref;
  Scalar Inv_sbref;
  Scalar Inv_sa;
  Scalar Inv_sb;
  Scalar rho;
  Scalar Ldrn;
  Scalar dvth0_lod;
  Scalar W_tmp;
  Scalar Inv_ODeff;
  Scalar OD_offset;
  Scalar dk2_lod;
  Scalar deta0_lod;
  Scalar lnl;
  Scalar lnw;
  Scalar lnnf;
  Scalar rbpbx;
  Scalar rbpby;
  Scalar rbsbx;
  Scalar rbsby;
  Scalar rbdbx;
  Scalar rbdby;
  Scalar bodymode;
  Scalar kvsat;
  Scalar wlod;
  Scalar sceff;
  Scalar Wdrn;
  int Size_Not_Found;
  int i;
  for (; (model != (BSIM4model *)(((void *)(0)))); (model = (model)->BSIM4nextModel)) {
    replayContext.iteration();
{
      (Temp = (ckt)->CKTtemp);
      if (replayContext.compare(Comparison::less, (model)->BSIM4SbulkJctPotential, replayContext.literal(0x1.999999999999ap-4), 46)) {
        ((model)->BSIM4SbulkJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40092), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbs is less than 0.1. Pbs is set to 0.1.\n");
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4SsidewallJctPotential, replayContext.literal(0x1.999999999999ap-4), 47)) {
        ((model)->BSIM4SsidewallJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40096), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbsws is less than 0.1. Pbsws is set to 0.1.\n");
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4SGatesidewallJctPotential, replayContext.literal(0x1.999999999999ap-4), 48)) {
        ((model)->BSIM4SGatesidewallJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40100), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbswgs is less than 0.1. Pbswgs is set to 0.1.\n");
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4DbulkJctPotential, replayContext.literal(0x1.999999999999ap-4), 49)) {
        ((model)->BSIM4DbulkJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40105), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbd is less than 0.1. Pbd is set to 0.1.\n");
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4DsidewallJctPotential, replayContext.literal(0x1.999999999999ap-4), 50)) {
        ((model)->BSIM4DsidewallJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40109), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbswd is less than 0.1. Pbswd is set to 0.1.\n");
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4DGatesidewallJctPotential, replayContext.literal(0x1.999999999999ap-4), 51)) {
        ((model)->BSIM4DGatesidewallJctPotential = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40113), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Given pbswgd is less than 0.1. Pbswgd is set to 0.1.\n");
      }
      if ((((static_cast<int>(((model)->BSIM4toxeGiven)) && static_cast<int>(((model)->BSIM4toxpGiven))) && static_cast<int>(((model)->BSIM4dtoxGiven))) && (replayContext.compare(Comparison::notEqual, (model)->BSIM4toxe, (replayContext.add((model)->BSIM4toxp, (model)->BSIM4dtox, 52)), 53))))       cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40118), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: toxe, toxp and dtox all given and toxe != toxp + dtox; dtox ignored.\n"); else       if ((static_cast<int>(((model)->BSIM4toxeGiven)) && ((!(model)->BSIM4toxpGiven))))       ((model)->BSIM4toxp = replayContext.sub((model)->BSIM4toxe, (model)->BSIM4dtox, 54)); else       if ((((!(model)->BSIM4toxeGiven)) && static_cast<int>(((model)->BSIM4toxpGiven))))       ((model)->BSIM4toxe = replayContext.add((model)->BSIM4toxp, (model)->BSIM4dtox, 55));
      ((model)->BSIM4coxe = replayContext.div(replayContext.mul((model)->BSIM4epsrox, replayContext.literal(0x1.37875d0e296eap-37), 56), (model)->BSIM4toxe, 57));
      ((model)->BSIM4coxp = replayContext.div(replayContext.mul((model)->BSIM4epsrox, replayContext.literal(0x1.37875d0e296eap-37), 58), (model)->BSIM4toxp, 59));
      if ((!(model)->BSIM4cgdoGiven)) {
        if ((static_cast<int>((model)->BSIM4dlcGiven) && (replayContext.compare(Comparison::greater, (model)->BSIM4dlc, replayContext.literal(0x0.0p+0), 60))))         ((model)->BSIM4cgdo = replayContext.sub(replayContext.mul((model)->BSIM4dlc, (model)->BSIM4coxe, 61), (model)->BSIM4cgdl, 62)); else         ((model)->BSIM4cgdo = replayContext.mul(replayContext.mul(replayContext.literal(0x1.3333333333333p-1), (model)->BSIM4xj, 63), (model)->BSIM4coxe, 64));
      }
      if ((!(model)->BSIM4cgsoGiven)) {
        if ((static_cast<int>((model)->BSIM4dlcGiven) && (replayContext.compare(Comparison::greater, (model)->BSIM4dlc, replayContext.literal(0x0.0p+0), 65))))         ((model)->BSIM4cgso = replayContext.sub(replayContext.mul((model)->BSIM4dlc, (model)->BSIM4coxe, 66), (model)->BSIM4cgsl, 67)); else         ((model)->BSIM4cgso = replayContext.mul(replayContext.mul(replayContext.literal(0x1.3333333333333p-1), (model)->BSIM4xj, 68), (model)->BSIM4coxe, 69));
      }
      if ((!(model)->BSIM4cgboGiven))       ((model)->BSIM4cgbo = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (model)->BSIM4dwc, 70), (model)->BSIM4coxe, 71));
      ((model)->pSizeDependParamKnot = (struct bsim4SizeDependParam *)(((void *)(0))));
      (pLastKnot = (struct bsim4SizeDependParam *)(((void *)(0))));
      (Tnom = (model)->BSIM4tnom);
      (TRatio = replayContext.div(Temp, Tnom, 72));
      ((model)->BSIM4vcrit = replayContext.mul((replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 73)), 74), replayContext.literal(0x1.7a4e8d3f78991p-63), 75)), replayContext.log(replayContext.div((replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 76)), 77), replayContext.literal(0x1.7a4e8d3f78991p-63), 78)), (replayContext.mul((replayContext.sqrt(replayContext.literal(0x1.0000000000000p+1), 79)), replayContext.literal(0x1.6849b86a12b9bp-47), 80)), 81), 82), 83));
      ((model)->BSIM4factor1 = replayContext.sqrt(replayContext.mul(replayContext.div(replayContext.literal(0x1.c79c799649979p-34), (replayContext.mul((model)->BSIM4epsrox, replayContext.literal(0x1.37875d0e296eap-37), 84)), 85), (model)->BSIM4toxe, 86), 87));
      (Vtm0 = ((model)->BSIM4vtm0 = replayContext.mul(replayContext.literal(0x1.696d446298c41p-14), Tnom, 88)));
      (Eg0 = replayContext.sub(replayContext.literal(0x1.28f5c28f5c28fp+0), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.700cd855970b5p-11), Tnom, 89), Tnom, 90), (replayContext.add(Tnom, replayContext.literal(0x1.1500000000000p+10), 91)), 92), 93));
      (ni = replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.b022388000000p+33), (replayContext.div(Tnom, replayContext.literal(0x1.2c26666666666p+8), 94)), 95), replayContext.sqrt(replayContext.div(Tnom, replayContext.literal(0x1.2c26666666666p+8), 96), 97), 98), replayContext.exp(replayContext.sub(replayContext.literal(0x1.58e7d368c8407p+4), replayContext.div(Eg0, (replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vtm0, 99)), 100), 101), 102), 103));
      ((model)->BSIM4vtm = replayContext.mul(replayContext.literal(0x1.696d446298c41p-14), Temp, 104));
      (Eg = replayContext.sub(replayContext.literal(0x1.28f5c28f5c28fp+0), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.700cd855970b5p-11), Temp, 105), Temp, 106), (replayContext.add(Temp, replayContext.literal(0x1.1500000000000p+10), 107)), 108), 109));
      if (replayContext.compare(Comparison::notEqual, Temp, Tnom, 110)) {
        (T0 = replayContext.sub(replayContext.div(Eg0, Vtm0, 111), replayContext.div(Eg, (model)->BSIM4vtm, 112), 113));
        (T1 = replayContext.log(replayContext.div(Temp, Tnom, 114), 115));
        (T2 = replayContext.add(T0, replayContext.mul((model)->BSIM4SjctTempExponent, T1, 116), 117));
        (T3 = replayContext.exp(replayContext.div(T2, (model)->BSIM4SjctEmissionCoeff, 118), 119));
        ((model)->BSIM4SjctTempSatCurDensity = replayContext.mul((model)->BSIM4SjctSatCurDensity, T3, 120));
        ((model)->BSIM4SjctSidewallTempSatCurDensity = replayContext.mul((model)->BSIM4SjctSidewallSatCurDensity, T3, 121));
        ((model)->BSIM4SjctGateSidewallTempSatCurDensity = replayContext.mul((model)->BSIM4SjctGateSidewallSatCurDensity, T3, 122));
        (T2 = replayContext.add(T0, replayContext.mul((model)->BSIM4DjctTempExponent, T1, 123), 124));
        (T3 = replayContext.exp(replayContext.div(T2, (model)->BSIM4DjctEmissionCoeff, 125), 126));
        ((model)->BSIM4DjctTempSatCurDensity = replayContext.mul((model)->BSIM4DjctSatCurDensity, T3, 127));
        ((model)->BSIM4DjctSidewallTempSatCurDensity = replayContext.mul((model)->BSIM4DjctSidewallSatCurDensity, T3, 128));
        ((model)->BSIM4DjctGateSidewallTempSatCurDensity = replayContext.mul((model)->BSIM4DjctGateSidewallSatCurDensity, T3, 129));
      } else {
        ((model)->BSIM4SjctTempSatCurDensity = (model)->BSIM4SjctSatCurDensity);
        ((model)->BSIM4SjctSidewallTempSatCurDensity = (model)->BSIM4SjctSidewallSatCurDensity);
        ((model)->BSIM4SjctGateSidewallTempSatCurDensity = (model)->BSIM4SjctGateSidewallSatCurDensity);
        ((model)->BSIM4DjctTempSatCurDensity = (model)->BSIM4DjctSatCurDensity);
        ((model)->BSIM4DjctSidewallTempSatCurDensity = (model)->BSIM4DjctSidewallSatCurDensity);
        ((model)->BSIM4DjctGateSidewallTempSatCurDensity = (model)->BSIM4DjctGateSidewallSatCurDensity);
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4SjctTempSatCurDensity, replayContext.literal(0x0.0p+0), 130))       ((model)->BSIM4SjctTempSatCurDensity = replayContext.literal(0x0.0p+0));
      if (replayContext.compare(Comparison::less, (model)->BSIM4SjctSidewallTempSatCurDensity, replayContext.literal(0x0.0p+0), 131))       ((model)->BSIM4SjctSidewallTempSatCurDensity = replayContext.literal(0x0.0p+0));
      if (replayContext.compare(Comparison::less, (model)->BSIM4SjctGateSidewallTempSatCurDensity, replayContext.literal(0x0.0p+0), 132))       ((model)->BSIM4SjctGateSidewallTempSatCurDensity = replayContext.literal(0x0.0p+0));
      if (replayContext.compare(Comparison::less, (model)->BSIM4DjctTempSatCurDensity, replayContext.literal(0x0.0p+0), 133))       ((model)->BSIM4DjctTempSatCurDensity = replayContext.literal(0x0.0p+0));
      if (replayContext.compare(Comparison::less, (model)->BSIM4DjctSidewallTempSatCurDensity, replayContext.literal(0x0.0p+0), 134))       ((model)->BSIM4DjctSidewallTempSatCurDensity = replayContext.literal(0x0.0p+0));
      if (replayContext.compare(Comparison::less, (model)->BSIM4DjctGateSidewallTempSatCurDensity, replayContext.literal(0x0.0p+0), 135))       ((model)->BSIM4DjctGateSidewallTempSatCurDensity = replayContext.literal(0x0.0p+0));
      (delTemp = replayContext.sub((ckt)->CKTtemp, (model)->BSIM4tnom, 136));
      (T0 = replayContext.mul((model)->BSIM4tcj, delTemp, 137));
      if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 138), 139)) {
        ((model)->BSIM4SunitAreaTempJctCap = replayContext.mul((model)->BSIM4SunitAreaJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 140)), 141));
        ((model)->BSIM4DunitAreaTempJctCap = replayContext.mul((model)->BSIM4DunitAreaJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 142)), 143));
      } else {
        if (replayContext.compare(Comparison::greater, (model)->BSIM4SunitAreaJctCap, replayContext.literal(0x0.0p+0), 144)) {
          ((model)->BSIM4SunitAreaTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40217), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjs to be negative. Cjs is clamped to zero.\n");
        }
        if (replayContext.compare(Comparison::greater, (model)->BSIM4DunitAreaJctCap, replayContext.literal(0x0.0p+0), 145)) {
          ((model)->BSIM4DunitAreaTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40221), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjd to be negative. Cjd is clamped to zero.\n");
        }
      }
      (T0 = replayContext.mul((model)->BSIM4tcjsw, delTemp, 146));
      if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 147), 148)) {
        ((model)->BSIM4SunitLengthSidewallTempJctCap = replayContext.mul((model)->BSIM4SunitLengthSidewallJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 149)), 150));
        ((model)->BSIM4DunitLengthSidewallTempJctCap = replayContext.mul((model)->BSIM4DunitLengthSidewallJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 151)), 152));
      } else {
        if (replayContext.compare(Comparison::greater, (model)->BSIM4SunitLengthSidewallJctCap, replayContext.literal(0x0.0p+0), 153)) {
          ((model)->BSIM4SunitLengthSidewallTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40232), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjsws to be negative. Cjsws is clamped to zero.\n");
        }
        if (replayContext.compare(Comparison::greater, (model)->BSIM4DunitLengthSidewallJctCap, replayContext.literal(0x0.0p+0), 154)) {
          ((model)->BSIM4DunitLengthSidewallTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40236), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjswd to be negative. Cjswd is clamped to zero.\n");
        }
      }
      (T0 = replayContext.mul((model)->BSIM4tcjswg, delTemp, 155));
      if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 156), 157)) {
        ((model)->BSIM4SunitLengthGateSidewallTempJctCap = replayContext.mul((model)->BSIM4SunitLengthGateSidewallJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 158)), 159));
        ((model)->BSIM4DunitLengthGateSidewallTempJctCap = replayContext.mul((model)->BSIM4DunitLengthGateSidewallJctCap, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 160)), 161));
      } else {
        if (replayContext.compare(Comparison::greater, (model)->BSIM4SunitLengthGateSidewallJctCap, replayContext.literal(0x0.0p+0), 162)) {
          ((model)->BSIM4SunitLengthGateSidewallTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40247), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjswgs to be negative. Cjswgs is clamped to zero.\n");
        }
        if (replayContext.compare(Comparison::greater, (model)->BSIM4DunitLengthGateSidewallJctCap, replayContext.literal(0x0.0p+0), 163)) {
          ((model)->BSIM4DunitLengthGateSidewallTempJctCap = replayContext.literal(0x0.0p+0));
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40251), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused cjswgd to be negative. Cjswgd is clamped to zero.\n");
        }
      }
      ((model)->BSIM4PhiBS = replayContext.sub((model)->BSIM4SbulkJctPotential, replayContext.mul((model)->BSIM4tpb, delTemp, 164), 165));
      if (replayContext.compare(Comparison::less, (model)->BSIM4PhiBS, replayContext.literal(0x1.47ae147ae147bp-7), 166)) {
        ((model)->BSIM4PhiBS = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40259), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbs to be less than 0.01. Pbs is clamped to 0.01.\n");
      }
      ((model)->BSIM4PhiBD = replayContext.sub((model)->BSIM4DbulkJctPotential, replayContext.mul((model)->BSIM4tpb, delTemp, 167), 168));
      if (replayContext.compare(Comparison::less, (model)->BSIM4PhiBD, replayContext.literal(0x1.47ae147ae147bp-7), 169)) {
        ((model)->BSIM4PhiBD = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40265), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbd to be less than 0.01. Pbd is clamped to 0.01.\n");
      }
      ((model)->BSIM4PhiBSWS = replayContext.sub((model)->BSIM4SsidewallJctPotential, replayContext.mul((model)->BSIM4tpbsw, delTemp, 170), 171));
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4PhiBSWS, replayContext.literal(0x1.47ae147ae147bp-7), 172)) {
        ((model)->BSIM4PhiBSWS = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40272), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbsws to be less than 0.01. Pbsws is clamped to 0.01.\n");
      }
      ((model)->BSIM4PhiBSWD = replayContext.sub((model)->BSIM4DsidewallJctPotential, replayContext.mul((model)->BSIM4tpbsw, delTemp, 173), 174));
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4PhiBSWD, replayContext.literal(0x1.47ae147ae147bp-7), 175)) {
        ((model)->BSIM4PhiBSWD = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40278), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbswd to be less than 0.01. Pbswd is clamped to 0.01.\n");
      }
      ((model)->BSIM4PhiBSWGS = replayContext.sub((model)->BSIM4SGatesidewallJctPotential, replayContext.mul((model)->BSIM4tpbswg, delTemp, 176), 177));
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4PhiBSWGS, replayContext.literal(0x1.47ae147ae147bp-7), 178)) {
        ((model)->BSIM4PhiBSWGS = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40285), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbswgs to be less than 0.01. Pbswgs is clamped to 0.01.\n");
      }
      ((model)->BSIM4PhiBSWGD = replayContext.sub((model)->BSIM4DGatesidewallJctPotential, replayContext.mul((model)->BSIM4tpbswg, delTemp, 179), 180));
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4PhiBSWGD, replayContext.literal(0x1.47ae147ae147bp-7), 181)) {
        ((model)->BSIM4PhiBSWGD = replayContext.literal(0x1.47ae147ae147bp-7));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40291), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Temperature effect has caused pbswgd to be less than 0.01. Pbswgd is clamped to 0.01.\n");
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4ijthdfwd, replayContext.literal(0x0.0p+0), 182)) {
        ((model)->BSIM4ijthdfwd = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40297), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 198, (model)->BSIM4ijthdfwd, "Ijthdfwd reset to %g.\n", (model)->BSIM4ijthdfwd);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4ijthsfwd, replayContext.literal(0x0.0p+0), 183)) {
        ((model)->BSIM4ijthsfwd = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40301), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 225, (model)->BSIM4ijthsfwd, "Ijthsfwd reset to %g.\n", (model)->BSIM4ijthsfwd);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4ijthdrev, replayContext.literal(0x0.0p+0), 184)) {
        ((model)->BSIM4ijthdrev = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40305), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 236, (model)->BSIM4ijthdrev, "Ijthdrev reset to %g.\n", (model)->BSIM4ijthdrev);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4ijthsrev, replayContext.literal(0x0.0p+0), 185)) {
        ((model)->BSIM4ijthsrev = replayContext.literal(0x1.999999999999ap-4));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40309), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 235, (model)->BSIM4ijthsrev, "Ijthsrev reset to %g.\n", (model)->BSIM4ijthsrev);
      }
      if (((replayContext.compare(Comparison::lessEqual, (model)->BSIM4xjbvd, replayContext.literal(0x0.0p+0), 186)) && (((model)->BSIM4dioMod == 2)))) {
        ((model)->BSIM4xjbvd = replayContext.literal(0x1.0000000000000p+0));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40314), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 226, (model)->BSIM4xjbvd, "Xjbvd reset to %g.\n", (model)->BSIM4xjbvd);
      } else       if (((replayContext.compare(Comparison::less, (model)->BSIM4xjbvd, replayContext.literal(0x0.0p+0), 187)) && (((model)->BSIM4dioMod == 0)))) {
        ((model)->BSIM4xjbvd = replayContext.literal(0x1.0000000000000p+0));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40318), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 226, (model)->BSIM4xjbvd, "Xjbvd reset to %g.\n", (model)->BSIM4xjbvd);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4bvd, replayContext.literal(0x0.0p+0), 188)) {
        ((model)->BSIM4bvd = replayContext.literal(0x1.4000000000000p+3));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40323), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 228, (model)->BSIM4bvd, "BVD reset to %g.\n", (model)->BSIM4bvd);
      }
      if (((replayContext.compare(Comparison::lessEqual, (model)->BSIM4xjbvs, replayContext.literal(0x0.0p+0), 189)) && (((model)->BSIM4dioMod == 2)))) {
        ((model)->BSIM4xjbvs = replayContext.literal(0x1.0000000000000p+0));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40328), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 227, (model)->BSIM4xjbvs, "Xjbvs reset to %g.\n", (model)->BSIM4xjbvs);
      } else       if (((replayContext.compare(Comparison::less, (model)->BSIM4xjbvs, replayContext.literal(0x0.0p+0), 190)) && (((model)->BSIM4dioMod == 0)))) {
        ((model)->BSIM4xjbvs = replayContext.literal(0x1.0000000000000p+0));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40332), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 227, (model)->BSIM4xjbvs, "Xjbvs reset to %g.\n", (model)->BSIM4xjbvs);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4bvs, replayContext.literal(0x0.0p+0), 191)) {
        ((model)->BSIM4bvs = replayContext.literal(0x1.4000000000000p+3));
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(40337), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 229, (model)->BSIM4bvs, "BVS reset to %g.\n", (model)->BSIM4bvs);
      }
      for ((here = (model)->BSIM4instances); (here != (BSIM4instance *)(((void *)(0)))); (here = (here)->BSIM4nextInstance)) {
        replayContext.iteration();
{
          (pSizeDependParamKnot = (model)->pSizeDependParamKnot);
          (Size_Not_Found = 1);
          while ((((pSizeDependParamKnot != (struct bsim4SizeDependParam *)(((void *)(0))))) && Size_Not_Found)) {
            replayContext.iteration();
{
              if ((((replayContext.compare(Comparison::equal, (here)->BSIM4l, (pSizeDependParamKnot)->Length, 192)) && (replayContext.compare(Comparison::equal, (here)->BSIM4w, (pSizeDependParamKnot)->Width, 193))) && (replayContext.compare(Comparison::equal, (here)->BSIM4nf, (pSizeDependParamKnot)->NFinger, 194)))) {
                (Size_Not_Found = 0);
                ((here)->pParam = pSizeDependParamKnot);
                (pParam = (here)->pParam);
              } else {
                (pLastKnot = pSizeDependParamKnot);
                (pSizeDependParamKnot = (pSizeDependParamKnot)->pNext);
              }
            }
          }
          (Ldrn = (here)->BSIM4l);
          (Wdrn = replayContext.div((here)->BSIM4w, (here)->BSIM4nf, 195));
          if (Size_Not_Found) {
            (pParam = (struct bsim4SizeDependParam *)(cs_bsim45_allocate_geometry(replayContext, ckt, sizeof(struct bsim4SizeDependParam))));
            if ((pLastKnot == (struct bsim4SizeDependParam *)(((void *)(0)))))             ((model)->pSizeDependParamKnot = pParam); else             ((pLastKnot)->pNext = pParam);
            ((pParam)->pNext = (struct bsim4SizeDependParam *)(((void *)(0))));
            ((here)->pParam = pParam);
            ((pParam)->Length = (here)->BSIM4l);
            ((pParam)->Width = (here)->BSIM4w);
            ((pParam)->NFinger = (here)->BSIM4nf);
            (Lnew = replayContext.add((here)->BSIM4l, (model)->BSIM4xl, 196));
            (Wnew = replayContext.add(replayContext.div((here)->BSIM4w, (here)->BSIM4nf, 197), (model)->BSIM4xw, 198));
            (T0 = replayContext.power(Lnew, (model)->BSIM4Lln, 199));
            (T1 = replayContext.power(Wnew, (model)->BSIM4Lwn, 200));
            (tmp1 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4Ll, T0, 201), replayContext.div((model)->BSIM4Lw, T1, 202), 203), replayContext.div((model)->BSIM4Lwl, (replayContext.mul(T0, T1, 204)), 205), 206));
            ((pParam)->BSIM4dl = replayContext.add((model)->BSIM4Lint, tmp1, 207));
            (tmp2 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4Llc, T0, 208), replayContext.div((model)->BSIM4Lwc, T1, 209), 210), replayContext.div((model)->BSIM4Lwlc, (replayContext.mul(T0, T1, 211)), 212), 213));
            ((pParam)->BSIM4dlc = replayContext.add((model)->BSIM4dlc, tmp2, 214));
            (T2 = replayContext.power(Lnew, (model)->BSIM4Wln, 215));
            (T3 = replayContext.power(Wnew, (model)->BSIM4Wwn, 216));
            (tmp1 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4Wl, T2, 217), replayContext.div((model)->BSIM4Ww, T3, 218), 219), replayContext.div((model)->BSIM4Wwl, (replayContext.mul(T2, T3, 220)), 221), 222));
            ((pParam)->BSIM4dw = replayContext.add((model)->BSIM4Wint, tmp1, 223));
            (tmp2 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4Wlc, T2, 224), replayContext.div((model)->BSIM4Wwc, T3, 225), 226), replayContext.div((model)->BSIM4Wwlc, (replayContext.mul(T2, T3, 227)), 228), 229));
            ((pParam)->BSIM4dwc = replayContext.add((model)->BSIM4dwc, tmp2, 230));
            ((pParam)->BSIM4dwj = replayContext.add((model)->BSIM4dwj, tmp2, 231));
            ((pParam)->BSIM4leff = replayContext.sub(Lnew, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4dl, 232), 233));
            if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4leff, replayContext.literal(0x0.0p+0), 234)) {
              IFuid namarray[2];
              ((namarray)[0] = (model)->BSIM4modName);
              ((namarray)[1] = (here)->BSIM4name);
              cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(40404), "BSIM4: mosfet %s, model %s: Effective channel length <= 0", namarray);
              return (1);
            }
            ((pParam)->BSIM4weff = replayContext.sub(Wnew, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4dw, 235), 236));
            if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4weff, replayContext.literal(0x0.0p+0), 237)) {
              IFuid namarray[2];
              ((namarray)[0] = (model)->BSIM4modName);
              ((namarray)[1] = (here)->BSIM4name);
              cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(40415), "BSIM4: mosfet %s, model %s: Effective channel width <= 0", namarray);
              return (1);
            }
            ((pParam)->BSIM4leffCV = replayContext.sub(Lnew, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4dlc, 238), 239));
            if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4leffCV, replayContext.literal(0x0.0p+0), 240)) {
              IFuid namarray[2];
              ((namarray)[0] = (model)->BSIM4modName);
              ((namarray)[1] = (here)->BSIM4name);
              cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(40426), "BSIM4: mosfet %s, model %s: Effective channel length for C-V <= 0", namarray);
              return (1);
            }
            ((pParam)->BSIM4weffCV = replayContext.sub(Wnew, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4dwc, 241), 242));
            if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4weffCV, replayContext.literal(0x0.0p+0), 243)) {
              IFuid namarray[2];
              ((namarray)[0] = (model)->BSIM4modName);
              ((namarray)[1] = (here)->BSIM4name);
              cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(40437), "BSIM4: mosfet %s, model %s: Effective channel width for C-V <= 0", namarray);
              return (1);
            }
            ((pParam)->BSIM4weffCJ = replayContext.sub(Wnew, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4dwj, 244), 245));
            if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4weffCJ, replayContext.literal(0x0.0p+0), 246)) {
              IFuid namarray[2];
              ((namarray)[0] = (model)->BSIM4modName);
              ((namarray)[1] = (here)->BSIM4name);
              cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(40448), "BSIM4: mosfet %s, model %s: Effective channel width for S/D junctions <= 0", namarray);
              return (1);
            }
            if (((model)->BSIM4binUnit == 1)) {
              (Inv_L = replayContext.div(replayContext.literal(0x1.0c6f7a0b5ed8dp-20), (pParam)->BSIM4leff, 247));
              (Inv_W = replayContext.div(replayContext.literal(0x1.0c6f7a0b5ed8dp-20), (pParam)->BSIM4weff, 248));
              (Inv_LW = replayContext.div(replayContext.literal(0x1.19799812dea11p-40), (replayContext.mul((pParam)->BSIM4leff, (pParam)->BSIM4weff, 249)), 250));
            } else {
              (Inv_L = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (pParam)->BSIM4leff, 251));
              (Inv_W = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (pParam)->BSIM4weff, 252));
              (Inv_LW = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.mul((pParam)->BSIM4leff, (pParam)->BSIM4weff, 253)), 254));
            }
            ((pParam)->BSIM4cdsc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cdsc, replayContext.mul((model)->BSIM4lcdsc, Inv_L, 255), 256), replayContext.mul((model)->BSIM4wcdsc, Inv_W, 257), 258), replayContext.mul((model)->BSIM4pcdsc, Inv_LW, 259), 260));
            ((pParam)->BSIM4cdscb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cdscb, replayContext.mul((model)->BSIM4lcdscb, Inv_L, 261), 262), replayContext.mul((model)->BSIM4wcdscb, Inv_W, 263), 264), replayContext.mul((model)->BSIM4pcdscb, Inv_LW, 265), 266));
            ((pParam)->BSIM4cdscd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cdscd, replayContext.mul((model)->BSIM4lcdscd, Inv_L, 267), 268), replayContext.mul((model)->BSIM4wcdscd, Inv_W, 269), 270), replayContext.mul((model)->BSIM4pcdscd, Inv_LW, 271), 272));
            ((pParam)->BSIM4cit = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cit, replayContext.mul((model)->BSIM4lcit, Inv_L, 273), 274), replayContext.mul((model)->BSIM4wcit, Inv_W, 275), 276), replayContext.mul((model)->BSIM4pcit, Inv_LW, 277), 278));
            ((pParam)->BSIM4nfactor = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nfactor, replayContext.mul((model)->BSIM4lnfactor, Inv_L, 279), 280), replayContext.mul((model)->BSIM4wnfactor, Inv_W, 281), 282), replayContext.mul((model)->BSIM4pnfactor, Inv_LW, 283), 284));
            ((pParam)->BSIM4xj = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4xj, replayContext.mul((model)->BSIM4lxj, Inv_L, 285), 286), replayContext.mul((model)->BSIM4wxj, Inv_W, 287), 288), replayContext.mul((model)->BSIM4pxj, Inv_LW, 289), 290));
            ((pParam)->BSIM4vsat = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vsat, replayContext.mul((model)->BSIM4lvsat, Inv_L, 291), 292), replayContext.mul((model)->BSIM4wvsat, Inv_W, 293), 294), replayContext.mul((model)->BSIM4pvsat, Inv_LW, 295), 296));
            ((pParam)->BSIM4at = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4at, replayContext.mul((model)->BSIM4lat, Inv_L, 297), 298), replayContext.mul((model)->BSIM4wat, Inv_W, 299), 300), replayContext.mul((model)->BSIM4pat, Inv_LW, 301), 302));
            ((pParam)->BSIM4a0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4a0, replayContext.mul((model)->BSIM4la0, Inv_L, 303), 304), replayContext.mul((model)->BSIM4wa0, Inv_W, 305), 306), replayContext.mul((model)->BSIM4pa0, Inv_LW, 307), 308));
            ((pParam)->BSIM4ags = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ags, replayContext.mul((model)->BSIM4lags, Inv_L, 309), 310), replayContext.mul((model)->BSIM4wags, Inv_W, 311), 312), replayContext.mul((model)->BSIM4pags, Inv_LW, 313), 314));
            ((pParam)->BSIM4a1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4a1, replayContext.mul((model)->BSIM4la1, Inv_L, 315), 316), replayContext.mul((model)->BSIM4wa1, Inv_W, 317), 318), replayContext.mul((model)->BSIM4pa1, Inv_LW, 319), 320));
            ((pParam)->BSIM4a2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4a2, replayContext.mul((model)->BSIM4la2, Inv_L, 321), 322), replayContext.mul((model)->BSIM4wa2, Inv_W, 323), 324), replayContext.mul((model)->BSIM4pa2, Inv_LW, 325), 326));
            ((pParam)->BSIM4keta = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4keta, replayContext.mul((model)->BSIM4lketa, Inv_L, 327), 328), replayContext.mul((model)->BSIM4wketa, Inv_W, 329), 330), replayContext.mul((model)->BSIM4pketa, Inv_LW, 331), 332));
            ((pParam)->BSIM4nsub = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nsub, replayContext.mul((model)->BSIM4lnsub, Inv_L, 333), 334), replayContext.mul((model)->BSIM4wnsub, Inv_W, 335), 336), replayContext.mul((model)->BSIM4pnsub, Inv_LW, 337), 338));
            ((pParam)->BSIM4ndep = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ndep, replayContext.mul((model)->BSIM4lndep, Inv_L, 339), 340), replayContext.mul((model)->BSIM4wndep, Inv_W, 341), 342), replayContext.mul((model)->BSIM4pndep, Inv_LW, 343), 344));
            ((pParam)->BSIM4nsd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nsd, replayContext.mul((model)->BSIM4lnsd, Inv_L, 345), 346), replayContext.mul((model)->BSIM4wnsd, Inv_W, 347), 348), replayContext.mul((model)->BSIM4pnsd, Inv_LW, 349), 350));
            ((pParam)->BSIM4phin = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4phin, replayContext.mul((model)->BSIM4lphin, Inv_L, 351), 352), replayContext.mul((model)->BSIM4wphin, Inv_W, 353), 354), replayContext.mul((model)->BSIM4pphin, Inv_LW, 355), 356));
            ((pParam)->BSIM4ngate = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ngate, replayContext.mul((model)->BSIM4lngate, Inv_L, 357), 358), replayContext.mul((model)->BSIM4wngate, Inv_W, 359), 360), replayContext.mul((model)->BSIM4pngate, Inv_LW, 361), 362));
            ((pParam)->BSIM4gamma1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4gamma1, replayContext.mul((model)->BSIM4lgamma1, Inv_L, 363), 364), replayContext.mul((model)->BSIM4wgamma1, Inv_W, 365), 366), replayContext.mul((model)->BSIM4pgamma1, Inv_LW, 367), 368));
            ((pParam)->BSIM4gamma2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4gamma2, replayContext.mul((model)->BSIM4lgamma2, Inv_L, 369), 370), replayContext.mul((model)->BSIM4wgamma2, Inv_W, 371), 372), replayContext.mul((model)->BSIM4pgamma2, Inv_LW, 373), 374));
            ((pParam)->BSIM4vbx = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vbx, replayContext.mul((model)->BSIM4lvbx, Inv_L, 375), 376), replayContext.mul((model)->BSIM4wvbx, Inv_W, 377), 378), replayContext.mul((model)->BSIM4pvbx, Inv_LW, 379), 380));
            ((pParam)->BSIM4vbm = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vbm, replayContext.mul((model)->BSIM4lvbm, Inv_L, 381), 382), replayContext.mul((model)->BSIM4wvbm, Inv_W, 383), 384), replayContext.mul((model)->BSIM4pvbm, Inv_LW, 385), 386));
            ((pParam)->BSIM4xt = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4xt, replayContext.mul((model)->BSIM4lxt, Inv_L, 387), 388), replayContext.mul((model)->BSIM4wxt, Inv_W, 389), 390), replayContext.mul((model)->BSIM4pxt, Inv_LW, 391), 392));
            ((pParam)->BSIM4vfb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vfb, replayContext.mul((model)->BSIM4lvfb, Inv_L, 393), 394), replayContext.mul((model)->BSIM4wvfb, Inv_W, 395), 396), replayContext.mul((model)->BSIM4pvfb, Inv_LW, 397), 398));
            ((pParam)->BSIM4k1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4k1, replayContext.mul((model)->BSIM4lk1, Inv_L, 399), 400), replayContext.mul((model)->BSIM4wk1, Inv_W, 401), 402), replayContext.mul((model)->BSIM4pk1, Inv_LW, 403), 404));
            ((pParam)->BSIM4kt1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4kt1, replayContext.mul((model)->BSIM4lkt1, Inv_L, 405), 406), replayContext.mul((model)->BSIM4wkt1, Inv_W, 407), 408), replayContext.mul((model)->BSIM4pkt1, Inv_LW, 409), 410));
            ((pParam)->BSIM4kt1l = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4kt1l, replayContext.mul((model)->BSIM4lkt1l, Inv_L, 411), 412), replayContext.mul((model)->BSIM4wkt1l, Inv_W, 413), 414), replayContext.mul((model)->BSIM4pkt1l, Inv_LW, 415), 416));
            ((pParam)->BSIM4k2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4k2, replayContext.mul((model)->BSIM4lk2, Inv_L, 417), 418), replayContext.mul((model)->BSIM4wk2, Inv_W, 419), 420), replayContext.mul((model)->BSIM4pk2, Inv_LW, 421), 422));
            ((pParam)->BSIM4kt2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4kt2, replayContext.mul((model)->BSIM4lkt2, Inv_L, 423), 424), replayContext.mul((model)->BSIM4wkt2, Inv_W, 425), 426), replayContext.mul((model)->BSIM4pkt2, Inv_LW, 427), 428));
            ((pParam)->BSIM4k3 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4k3, replayContext.mul((model)->BSIM4lk3, Inv_L, 429), 430), replayContext.mul((model)->BSIM4wk3, Inv_W, 431), 432), replayContext.mul((model)->BSIM4pk3, Inv_LW, 433), 434));
            ((pParam)->BSIM4k3b = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4k3b, replayContext.mul((model)->BSIM4lk3b, Inv_L, 435), 436), replayContext.mul((model)->BSIM4wk3b, Inv_W, 437), 438), replayContext.mul((model)->BSIM4pk3b, Inv_LW, 439), 440));
            ((pParam)->BSIM4w0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4w0, replayContext.mul((model)->BSIM4lw0, Inv_L, 441), 442), replayContext.mul((model)->BSIM4ww0, Inv_W, 443), 444), replayContext.mul((model)->BSIM4pw0, Inv_LW, 445), 446));
            ((pParam)->BSIM4lpe0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4lpe0, replayContext.mul((model)->BSIM4llpe0, Inv_L, 447), 448), replayContext.mul((model)->BSIM4wlpe0, Inv_W, 449), 450), replayContext.mul((model)->BSIM4plpe0, Inv_LW, 451), 452));
            ((pParam)->BSIM4lpeb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4lpeb, replayContext.mul((model)->BSIM4llpeb, Inv_L, 453), 454), replayContext.mul((model)->BSIM4wlpeb, Inv_W, 455), 456), replayContext.mul((model)->BSIM4plpeb, Inv_LW, 457), 458));
            ((pParam)->BSIM4dvtp0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvtp0, replayContext.mul((model)->BSIM4ldvtp0, Inv_L, 459), 460), replayContext.mul((model)->BSIM4wdvtp0, Inv_W, 461), 462), replayContext.mul((model)->BSIM4pdvtp0, Inv_LW, 463), 464));
            ((pParam)->BSIM4dvtp1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvtp1, replayContext.mul((model)->BSIM4ldvtp1, Inv_L, 465), 466), replayContext.mul((model)->BSIM4wdvtp1, Inv_W, 467), 468), replayContext.mul((model)->BSIM4pdvtp1, Inv_LW, 469), 470));
            ((pParam)->BSIM4dvt0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt0, replayContext.mul((model)->BSIM4ldvt0, Inv_L, 471), 472), replayContext.mul((model)->BSIM4wdvt0, Inv_W, 473), 474), replayContext.mul((model)->BSIM4pdvt0, Inv_LW, 475), 476));
            ((pParam)->BSIM4dvt1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt1, replayContext.mul((model)->BSIM4ldvt1, Inv_L, 477), 478), replayContext.mul((model)->BSIM4wdvt1, Inv_W, 479), 480), replayContext.mul((model)->BSIM4pdvt1, Inv_LW, 481), 482));
            ((pParam)->BSIM4dvt2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt2, replayContext.mul((model)->BSIM4ldvt2, Inv_L, 483), 484), replayContext.mul((model)->BSIM4wdvt2, Inv_W, 485), 486), replayContext.mul((model)->BSIM4pdvt2, Inv_LW, 487), 488));
            ((pParam)->BSIM4dvt0w = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt0w, replayContext.mul((model)->BSIM4ldvt0w, Inv_L, 489), 490), replayContext.mul((model)->BSIM4wdvt0w, Inv_W, 491), 492), replayContext.mul((model)->BSIM4pdvt0w, Inv_LW, 493), 494));
            ((pParam)->BSIM4dvt1w = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt1w, replayContext.mul((model)->BSIM4ldvt1w, Inv_L, 495), 496), replayContext.mul((model)->BSIM4wdvt1w, Inv_W, 497), 498), replayContext.mul((model)->BSIM4pdvt1w, Inv_LW, 499), 500));
            ((pParam)->BSIM4dvt2w = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dvt2w, replayContext.mul((model)->BSIM4ldvt2w, Inv_L, 501), 502), replayContext.mul((model)->BSIM4wdvt2w, Inv_W, 503), 504), replayContext.mul((model)->BSIM4pdvt2w, Inv_LW, 505), 506));
            ((pParam)->BSIM4drout = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4drout, replayContext.mul((model)->BSIM4ldrout, Inv_L, 507), 508), replayContext.mul((model)->BSIM4wdrout, Inv_W, 509), 510), replayContext.mul((model)->BSIM4pdrout, Inv_LW, 511), 512));
            ((pParam)->BSIM4dsub = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dsub, replayContext.mul((model)->BSIM4ldsub, Inv_L, 513), 514), replayContext.mul((model)->BSIM4wdsub, Inv_W, 515), 516), replayContext.mul((model)->BSIM4pdsub, Inv_LW, 517), 518));
            ((pParam)->BSIM4vth0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vth0, replayContext.mul((model)->BSIM4lvth0, Inv_L, 519), 520), replayContext.mul((model)->BSIM4wvth0, Inv_W, 521), 522), replayContext.mul((model)->BSIM4pvth0, Inv_LW, 523), 524));
            ((pParam)->BSIM4ua = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ua, replayContext.mul((model)->BSIM4lua, Inv_L, 525), 526), replayContext.mul((model)->BSIM4wua, Inv_W, 527), 528), replayContext.mul((model)->BSIM4pua, Inv_LW, 529), 530));
            ((pParam)->BSIM4ua1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ua1, replayContext.mul((model)->BSIM4lua1, Inv_L, 531), 532), replayContext.mul((model)->BSIM4wua1, Inv_W, 533), 534), replayContext.mul((model)->BSIM4pua1, Inv_LW, 535), 536));
            ((pParam)->BSIM4ub = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ub, replayContext.mul((model)->BSIM4lub, Inv_L, 537), 538), replayContext.mul((model)->BSIM4wub, Inv_W, 539), 540), replayContext.mul((model)->BSIM4pub, Inv_LW, 541), 542));
            ((pParam)->BSIM4ub1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ub1, replayContext.mul((model)->BSIM4lub1, Inv_L, 543), 544), replayContext.mul((model)->BSIM4wub1, Inv_W, 545), 546), replayContext.mul((model)->BSIM4pub1, Inv_LW, 547), 548));
            ((pParam)->BSIM4uc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4uc, replayContext.mul((model)->BSIM4luc, Inv_L, 549), 550), replayContext.mul((model)->BSIM4wuc, Inv_W, 551), 552), replayContext.mul((model)->BSIM4puc, Inv_LW, 553), 554));
            ((pParam)->BSIM4uc1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4uc1, replayContext.mul((model)->BSIM4luc1, Inv_L, 555), 556), replayContext.mul((model)->BSIM4wuc1, Inv_W, 557), 558), replayContext.mul((model)->BSIM4puc1, Inv_LW, 559), 560));
            ((pParam)->BSIM4ud = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ud, replayContext.mul((model)->BSIM4lud, Inv_L, 561), 562), replayContext.mul((model)->BSIM4wud, Inv_W, 563), 564), replayContext.mul((model)->BSIM4pud, Inv_LW, 565), 566));
            ((pParam)->BSIM4ud1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ud1, replayContext.mul((model)->BSIM4lud1, Inv_L, 567), 568), replayContext.mul((model)->BSIM4wud1, Inv_W, 569), 570), replayContext.mul((model)->BSIM4pud1, Inv_LW, 571), 572));
            ((pParam)->BSIM4up = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4up, replayContext.mul((model)->BSIM4lup, Inv_L, 573), 574), replayContext.mul((model)->BSIM4wup, Inv_W, 575), 576), replayContext.mul((model)->BSIM4pup, Inv_LW, 577), 578));
            ((pParam)->BSIM4lp = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4lp, replayContext.mul((model)->BSIM4llp, Inv_L, 579), 580), replayContext.mul((model)->BSIM4wlp, Inv_W, 581), 582), replayContext.mul((model)->BSIM4plp, Inv_LW, 583), 584));
            ((pParam)->BSIM4eu = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4eu, replayContext.mul((model)->BSIM4leu, Inv_L, 585), 586), replayContext.mul((model)->BSIM4weu, Inv_W, 587), 588), replayContext.mul((model)->BSIM4peu, Inv_LW, 589), 590));
            ((pParam)->BSIM4u0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4u0, replayContext.mul((model)->BSIM4lu0, Inv_L, 591), 592), replayContext.mul((model)->BSIM4wu0, Inv_W, 593), 594), replayContext.mul((model)->BSIM4pu0, Inv_LW, 595), 596));
            ((pParam)->BSIM4ute = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ute, replayContext.mul((model)->BSIM4lute, Inv_L, 597), 598), replayContext.mul((model)->BSIM4wute, Inv_W, 599), 600), replayContext.mul((model)->BSIM4pute, Inv_LW, 601), 602));
            ((pParam)->BSIM4voff = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4voff, replayContext.mul((model)->BSIM4lvoff, Inv_L, 603), 604), replayContext.mul((model)->BSIM4wvoff, Inv_W, 605), 606), replayContext.mul((model)->BSIM4pvoff, Inv_LW, 607), 608));
            ((pParam)->BSIM4tvoff = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4tvoff, replayContext.mul((model)->BSIM4ltvoff, Inv_L, 609), 610), replayContext.mul((model)->BSIM4wtvoff, Inv_W, 611), 612), replayContext.mul((model)->BSIM4ptvoff, Inv_LW, 613), 614));
            ((pParam)->BSIM4minv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4minv, replayContext.mul((model)->BSIM4lminv, Inv_L, 615), 616), replayContext.mul((model)->BSIM4wminv, Inv_W, 617), 618), replayContext.mul((model)->BSIM4pminv, Inv_LW, 619), 620));
            ((pParam)->BSIM4fprout = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4fprout, replayContext.mul((model)->BSIM4lfprout, Inv_L, 621), 622), replayContext.mul((model)->BSIM4wfprout, Inv_W, 623), 624), replayContext.mul((model)->BSIM4pfprout, Inv_LW, 625), 626));
            ((pParam)->BSIM4pdits = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pdits, replayContext.mul((model)->BSIM4lpdits, Inv_L, 627), 628), replayContext.mul((model)->BSIM4wpdits, Inv_W, 629), 630), replayContext.mul((model)->BSIM4ppdits, Inv_LW, 631), 632));
            ((pParam)->BSIM4pditsd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pditsd, replayContext.mul((model)->BSIM4lpditsd, Inv_L, 633), 634), replayContext.mul((model)->BSIM4wpditsd, Inv_W, 635), 636), replayContext.mul((model)->BSIM4ppditsd, Inv_LW, 637), 638));
            ((pParam)->BSIM4delta = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4delta, replayContext.mul((model)->BSIM4ldelta, Inv_L, 639), 640), replayContext.mul((model)->BSIM4wdelta, Inv_W, 641), 642), replayContext.mul((model)->BSIM4pdelta, Inv_LW, 643), 644));
            ((pParam)->BSIM4rdsw = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4rdsw, replayContext.mul((model)->BSIM4lrdsw, Inv_L, 645), 646), replayContext.mul((model)->BSIM4wrdsw, Inv_W, 647), 648), replayContext.mul((model)->BSIM4prdsw, Inv_LW, 649), 650));
            ((pParam)->BSIM4rdw = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4rdw, replayContext.mul((model)->BSIM4lrdw, Inv_L, 651), 652), replayContext.mul((model)->BSIM4wrdw, Inv_W, 653), 654), replayContext.mul((model)->BSIM4prdw, Inv_LW, 655), 656));
            ((pParam)->BSIM4rsw = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4rsw, replayContext.mul((model)->BSIM4lrsw, Inv_L, 657), 658), replayContext.mul((model)->BSIM4wrsw, Inv_W, 659), 660), replayContext.mul((model)->BSIM4prsw, Inv_LW, 661), 662));
            ((pParam)->BSIM4prwg = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4prwg, replayContext.mul((model)->BSIM4lprwg, Inv_L, 663), 664), replayContext.mul((model)->BSIM4wprwg, Inv_W, 665), 666), replayContext.mul((model)->BSIM4pprwg, Inv_LW, 667), 668));
            ((pParam)->BSIM4prwb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4prwb, replayContext.mul((model)->BSIM4lprwb, Inv_L, 669), 670), replayContext.mul((model)->BSIM4wprwb, Inv_W, 671), 672), replayContext.mul((model)->BSIM4pprwb, Inv_LW, 673), 674));
            ((pParam)->BSIM4prt = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4prt, replayContext.mul((model)->BSIM4lprt, Inv_L, 675), 676), replayContext.mul((model)->BSIM4wprt, Inv_W, 677), 678), replayContext.mul((model)->BSIM4pprt, Inv_LW, 679), 680));
            ((pParam)->BSIM4eta0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4eta0, replayContext.mul((model)->BSIM4leta0, Inv_L, 681), 682), replayContext.mul((model)->BSIM4weta0, Inv_W, 683), 684), replayContext.mul((model)->BSIM4peta0, Inv_LW, 685), 686));
            ((pParam)->BSIM4etab = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4etab, replayContext.mul((model)->BSIM4letab, Inv_L, 687), 688), replayContext.mul((model)->BSIM4wetab, Inv_W, 689), 690), replayContext.mul((model)->BSIM4petab, Inv_LW, 691), 692));
            ((pParam)->BSIM4pclm = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pclm, replayContext.mul((model)->BSIM4lpclm, Inv_L, 693), 694), replayContext.mul((model)->BSIM4wpclm, Inv_W, 695), 696), replayContext.mul((model)->BSIM4ppclm, Inv_LW, 697), 698));
            ((pParam)->BSIM4pdibl1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pdibl1, replayContext.mul((model)->BSIM4lpdibl1, Inv_L, 699), 700), replayContext.mul((model)->BSIM4wpdibl1, Inv_W, 701), 702), replayContext.mul((model)->BSIM4ppdibl1, Inv_LW, 703), 704));
            ((pParam)->BSIM4pdibl2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pdibl2, replayContext.mul((model)->BSIM4lpdibl2, Inv_L, 705), 706), replayContext.mul((model)->BSIM4wpdibl2, Inv_W, 707), 708), replayContext.mul((model)->BSIM4ppdibl2, Inv_LW, 709), 710));
            ((pParam)->BSIM4pdiblb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pdiblb, replayContext.mul((model)->BSIM4lpdiblb, Inv_L, 711), 712), replayContext.mul((model)->BSIM4wpdiblb, Inv_W, 713), 714), replayContext.mul((model)->BSIM4ppdiblb, Inv_LW, 715), 716));
            ((pParam)->BSIM4pscbe1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pscbe1, replayContext.mul((model)->BSIM4lpscbe1, Inv_L, 717), 718), replayContext.mul((model)->BSIM4wpscbe1, Inv_W, 719), 720), replayContext.mul((model)->BSIM4ppscbe1, Inv_LW, 721), 722));
            ((pParam)->BSIM4pscbe2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pscbe2, replayContext.mul((model)->BSIM4lpscbe2, Inv_L, 723), 724), replayContext.mul((model)->BSIM4wpscbe2, Inv_W, 725), 726), replayContext.mul((model)->BSIM4ppscbe2, Inv_LW, 727), 728));
            ((pParam)->BSIM4pvag = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pvag, replayContext.mul((model)->BSIM4lpvag, Inv_L, 729), 730), replayContext.mul((model)->BSIM4wpvag, Inv_W, 731), 732), replayContext.mul((model)->BSIM4ppvag, Inv_LW, 733), 734));
            ((pParam)->BSIM4wr = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4wr, replayContext.mul((model)->BSIM4lwr, Inv_L, 735), 736), replayContext.mul((model)->BSIM4wwr, Inv_W, 737), 738), replayContext.mul((model)->BSIM4pwr, Inv_LW, 739), 740));
            ((pParam)->BSIM4dwg = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dwg, replayContext.mul((model)->BSIM4ldwg, Inv_L, 741), 742), replayContext.mul((model)->BSIM4wdwg, Inv_W, 743), 744), replayContext.mul((model)->BSIM4pdwg, Inv_LW, 745), 746));
            ((pParam)->BSIM4dwb = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4dwb, replayContext.mul((model)->BSIM4ldwb, Inv_L, 747), 748), replayContext.mul((model)->BSIM4wdwb, Inv_W, 749), 750), replayContext.mul((model)->BSIM4pdwb, Inv_LW, 751), 752));
            ((pParam)->BSIM4b0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4b0, replayContext.mul((model)->BSIM4lb0, Inv_L, 753), 754), replayContext.mul((model)->BSIM4wb0, Inv_W, 755), 756), replayContext.mul((model)->BSIM4pb0, Inv_LW, 757), 758));
            ((pParam)->BSIM4b1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4b1, replayContext.mul((model)->BSIM4lb1, Inv_L, 759), 760), replayContext.mul((model)->BSIM4wb1, Inv_W, 761), 762), replayContext.mul((model)->BSIM4pb1, Inv_LW, 763), 764));
            ((pParam)->BSIM4alpha0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4alpha0, replayContext.mul((model)->BSIM4lalpha0, Inv_L, 765), 766), replayContext.mul((model)->BSIM4walpha0, Inv_W, 767), 768), replayContext.mul((model)->BSIM4palpha0, Inv_LW, 769), 770));
            ((pParam)->BSIM4alpha1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4alpha1, replayContext.mul((model)->BSIM4lalpha1, Inv_L, 771), 772), replayContext.mul((model)->BSIM4walpha1, Inv_W, 773), 774), replayContext.mul((model)->BSIM4palpha1, Inv_LW, 775), 776));
            ((pParam)->BSIM4beta0 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4beta0, replayContext.mul((model)->BSIM4lbeta0, Inv_L, 777), 778), replayContext.mul((model)->BSIM4wbeta0, Inv_W, 779), 780), replayContext.mul((model)->BSIM4pbeta0, Inv_LW, 781), 782));
            ((pParam)->BSIM4agidl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4agidl, replayContext.mul((model)->BSIM4lagidl, Inv_L, 783), 784), replayContext.mul((model)->BSIM4wagidl, Inv_W, 785), 786), replayContext.mul((model)->BSIM4pagidl, Inv_LW, 787), 788));
            ((pParam)->BSIM4bgidl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4bgidl, replayContext.mul((model)->BSIM4lbgidl, Inv_L, 789), 790), replayContext.mul((model)->BSIM4wbgidl, Inv_W, 791), 792), replayContext.mul((model)->BSIM4pbgidl, Inv_LW, 793), 794));
            ((pParam)->BSIM4cgidl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cgidl, replayContext.mul((model)->BSIM4lcgidl, Inv_L, 795), 796), replayContext.mul((model)->BSIM4wcgidl, Inv_W, 797), 798), replayContext.mul((model)->BSIM4pcgidl, Inv_LW, 799), 800));
            ((pParam)->BSIM4egidl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4egidl, replayContext.mul((model)->BSIM4legidl, Inv_L, 801), 802), replayContext.mul((model)->BSIM4wegidl, Inv_W, 803), 804), replayContext.mul((model)->BSIM4pegidl, Inv_LW, 805), 806));
            ((pParam)->BSIM4aigc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4aigc, replayContext.mul((model)->BSIM4laigc, Inv_L, 807), 808), replayContext.mul((model)->BSIM4waigc, Inv_W, 809), 810), replayContext.mul((model)->BSIM4paigc, Inv_LW, 811), 812));
            ((pParam)->BSIM4bigc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4bigc, replayContext.mul((model)->BSIM4lbigc, Inv_L, 813), 814), replayContext.mul((model)->BSIM4wbigc, Inv_W, 815), 816), replayContext.mul((model)->BSIM4pbigc, Inv_LW, 817), 818));
            ((pParam)->BSIM4cigc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cigc, replayContext.mul((model)->BSIM4lcigc, Inv_L, 819), 820), replayContext.mul((model)->BSIM4wcigc, Inv_W, 821), 822), replayContext.mul((model)->BSIM4pcigc, Inv_LW, 823), 824));
            ((pParam)->BSIM4aigsd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4aigsd, replayContext.mul((model)->BSIM4laigsd, Inv_L, 825), 826), replayContext.mul((model)->BSIM4waigsd, Inv_W, 827), 828), replayContext.mul((model)->BSIM4paigsd, Inv_LW, 829), 830));
            ((pParam)->BSIM4bigsd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4bigsd, replayContext.mul((model)->BSIM4lbigsd, Inv_L, 831), 832), replayContext.mul((model)->BSIM4wbigsd, Inv_W, 833), 834), replayContext.mul((model)->BSIM4pbigsd, Inv_LW, 835), 836));
            ((pParam)->BSIM4cigsd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cigsd, replayContext.mul((model)->BSIM4lcigsd, Inv_L, 837), 838), replayContext.mul((model)->BSIM4wcigsd, Inv_W, 839), 840), replayContext.mul((model)->BSIM4pcigsd, Inv_LW, 841), 842));
            ((pParam)->BSIM4aigbacc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4aigbacc, replayContext.mul((model)->BSIM4laigbacc, Inv_L, 843), 844), replayContext.mul((model)->BSIM4waigbacc, Inv_W, 845), 846), replayContext.mul((model)->BSIM4paigbacc, Inv_LW, 847), 848));
            ((pParam)->BSIM4bigbacc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4bigbacc, replayContext.mul((model)->BSIM4lbigbacc, Inv_L, 849), 850), replayContext.mul((model)->BSIM4wbigbacc, Inv_W, 851), 852), replayContext.mul((model)->BSIM4pbigbacc, Inv_LW, 853), 854));
            ((pParam)->BSIM4cigbacc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cigbacc, replayContext.mul((model)->BSIM4lcigbacc, Inv_L, 855), 856), replayContext.mul((model)->BSIM4wcigbacc, Inv_W, 857), 858), replayContext.mul((model)->BSIM4pcigbacc, Inv_LW, 859), 860));
            ((pParam)->BSIM4aigbinv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4aigbinv, replayContext.mul((model)->BSIM4laigbinv, Inv_L, 861), 862), replayContext.mul((model)->BSIM4waigbinv, Inv_W, 863), 864), replayContext.mul((model)->BSIM4paigbinv, Inv_LW, 865), 866));
            ((pParam)->BSIM4bigbinv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4bigbinv, replayContext.mul((model)->BSIM4lbigbinv, Inv_L, 867), 868), replayContext.mul((model)->BSIM4wbigbinv, Inv_W, 869), 870), replayContext.mul((model)->BSIM4pbigbinv, Inv_LW, 871), 872));
            ((pParam)->BSIM4cigbinv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cigbinv, replayContext.mul((model)->BSIM4lcigbinv, Inv_L, 873), 874), replayContext.mul((model)->BSIM4wcigbinv, Inv_W, 875), 876), replayContext.mul((model)->BSIM4pcigbinv, Inv_LW, 877), 878));
            ((pParam)->BSIM4nigc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nigc, replayContext.mul((model)->BSIM4lnigc, Inv_L, 879), 880), replayContext.mul((model)->BSIM4wnigc, Inv_W, 881), 882), replayContext.mul((model)->BSIM4pnigc, Inv_LW, 883), 884));
            ((pParam)->BSIM4nigbacc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nigbacc, replayContext.mul((model)->BSIM4lnigbacc, Inv_L, 885), 886), replayContext.mul((model)->BSIM4wnigbacc, Inv_W, 887), 888), replayContext.mul((model)->BSIM4pnigbacc, Inv_LW, 889), 890));
            ((pParam)->BSIM4nigbinv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4nigbinv, replayContext.mul((model)->BSIM4lnigbinv, Inv_L, 891), 892), replayContext.mul((model)->BSIM4wnigbinv, Inv_W, 893), 894), replayContext.mul((model)->BSIM4pnigbinv, Inv_LW, 895), 896));
            ((pParam)->BSIM4ntox = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ntox, replayContext.mul((model)->BSIM4lntox, Inv_L, 897), 898), replayContext.mul((model)->BSIM4wntox, Inv_W, 899), 900), replayContext.mul((model)->BSIM4pntox, Inv_LW, 901), 902));
            ((pParam)->BSIM4eigbinv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4eigbinv, replayContext.mul((model)->BSIM4leigbinv, Inv_L, 903), 904), replayContext.mul((model)->BSIM4weigbinv, Inv_W, 905), 906), replayContext.mul((model)->BSIM4peigbinv, Inv_LW, 907), 908));
            ((pParam)->BSIM4pigcd = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4pigcd, replayContext.mul((model)->BSIM4lpigcd, Inv_L, 909), 910), replayContext.mul((model)->BSIM4wpigcd, Inv_W, 911), 912), replayContext.mul((model)->BSIM4ppigcd, Inv_LW, 913), 914));
            ((pParam)->BSIM4poxedge = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4poxedge, replayContext.mul((model)->BSIM4lpoxedge, Inv_L, 915), 916), replayContext.mul((model)->BSIM4wpoxedge, Inv_W, 917), 918), replayContext.mul((model)->BSIM4ppoxedge, Inv_LW, 919), 920));
            ((pParam)->BSIM4xrcrg1 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4xrcrg1, replayContext.mul((model)->BSIM4lxrcrg1, Inv_L, 921), 922), replayContext.mul((model)->BSIM4wxrcrg1, Inv_W, 923), 924), replayContext.mul((model)->BSIM4pxrcrg1, Inv_LW, 925), 926));
            ((pParam)->BSIM4xrcrg2 = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4xrcrg2, replayContext.mul((model)->BSIM4lxrcrg2, Inv_L, 927), 928), replayContext.mul((model)->BSIM4wxrcrg2, Inv_W, 929), 930), replayContext.mul((model)->BSIM4pxrcrg2, Inv_LW, 931), 932));
            ((pParam)->BSIM4lambda = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4lambda, replayContext.mul((model)->BSIM4llambda, Inv_L, 933), 934), replayContext.mul((model)->BSIM4wlambda, Inv_W, 935), 936), replayContext.mul((model)->BSIM4plambda, Inv_LW, 937), 938));
            ((pParam)->BSIM4vtl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vtl, replayContext.mul((model)->BSIM4lvtl, Inv_L, 939), 940), replayContext.mul((model)->BSIM4wvtl, Inv_W, 941), 942), replayContext.mul((model)->BSIM4pvtl, Inv_LW, 943), 944));
            ((pParam)->BSIM4xn = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4xn, replayContext.mul((model)->BSIM4lxn, Inv_L, 945), 946), replayContext.mul((model)->BSIM4wxn, Inv_W, 947), 948), replayContext.mul((model)->BSIM4pxn, Inv_LW, 949), 950));
            ((pParam)->BSIM4vfbsdoff = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vfbsdoff, replayContext.mul((model)->BSIM4lvfbsdoff, Inv_L, 951), 952), replayContext.mul((model)->BSIM4wvfbsdoff, Inv_W, 953), 954), replayContext.mul((model)->BSIM4pvfbsdoff, Inv_LW, 955), 956));
            ((pParam)->BSIM4tvfbsdoff = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4tvfbsdoff, replayContext.mul((model)->BSIM4ltvfbsdoff, Inv_L, 957), 958), replayContext.mul((model)->BSIM4wtvfbsdoff, Inv_W, 959), 960), replayContext.mul((model)->BSIM4ptvfbsdoff, Inv_LW, 961), 962));
            ((pParam)->BSIM4cgsl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cgsl, replayContext.mul((model)->BSIM4lcgsl, Inv_L, 963), 964), replayContext.mul((model)->BSIM4wcgsl, Inv_W, 965), 966), replayContext.mul((model)->BSIM4pcgsl, Inv_LW, 967), 968));
            ((pParam)->BSIM4cgdl = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cgdl, replayContext.mul((model)->BSIM4lcgdl, Inv_L, 969), 970), replayContext.mul((model)->BSIM4wcgdl, Inv_W, 971), 972), replayContext.mul((model)->BSIM4pcgdl, Inv_LW, 973), 974));
            ((pParam)->BSIM4ckappas = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ckappas, replayContext.mul((model)->BSIM4lckappas, Inv_L, 975), 976), replayContext.mul((model)->BSIM4wckappas, Inv_W, 977), 978), replayContext.mul((model)->BSIM4pckappas, Inv_LW, 979), 980));
            ((pParam)->BSIM4ckappad = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ckappad, replayContext.mul((model)->BSIM4lckappad, Inv_L, 981), 982), replayContext.mul((model)->BSIM4wckappad, Inv_W, 983), 984), replayContext.mul((model)->BSIM4pckappad, Inv_LW, 985), 986));
            ((pParam)->BSIM4cf = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cf, replayContext.mul((model)->BSIM4lcf, Inv_L, 987), 988), replayContext.mul((model)->BSIM4wcf, Inv_W, 989), 990), replayContext.mul((model)->BSIM4pcf, Inv_LW, 991), 992));
            ((pParam)->BSIM4clc = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4clc, replayContext.mul((model)->BSIM4lclc, Inv_L, 993), 994), replayContext.mul((model)->BSIM4wclc, Inv_W, 995), 996), replayContext.mul((model)->BSIM4pclc, Inv_LW, 997), 998));
            ((pParam)->BSIM4cle = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4cle, replayContext.mul((model)->BSIM4lcle, Inv_L, 999), 1000), replayContext.mul((model)->BSIM4wcle, Inv_W, 1001), 1002), replayContext.mul((model)->BSIM4pcle, Inv_LW, 1003), 1004));
            ((pParam)->BSIM4vfbcv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4vfbcv, replayContext.mul((model)->BSIM4lvfbcv, Inv_L, 1005), 1006), replayContext.mul((model)->BSIM4wvfbcv, Inv_W, 1007), 1008), replayContext.mul((model)->BSIM4pvfbcv, Inv_LW, 1009), 1010));
            ((pParam)->BSIM4acde = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4acde, replayContext.mul((model)->BSIM4lacde, Inv_L, 1011), 1012), replayContext.mul((model)->BSIM4wacde, Inv_W, 1013), 1014), replayContext.mul((model)->BSIM4pacde, Inv_LW, 1015), 1016));
            ((pParam)->BSIM4moin = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4moin, replayContext.mul((model)->BSIM4lmoin, Inv_L, 1017), 1018), replayContext.mul((model)->BSIM4wmoin, Inv_W, 1019), 1020), replayContext.mul((model)->BSIM4pmoin, Inv_LW, 1021), 1022));
            ((pParam)->BSIM4noff = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4noff, replayContext.mul((model)->BSIM4lnoff, Inv_L, 1023), 1024), replayContext.mul((model)->BSIM4wnoff, Inv_W, 1025), 1026), replayContext.mul((model)->BSIM4pnoff, Inv_LW, 1027), 1028));
            ((pParam)->BSIM4voffcv = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4voffcv, replayContext.mul((model)->BSIM4lvoffcv, Inv_L, 1029), 1030), replayContext.mul((model)->BSIM4wvoffcv, Inv_W, 1031), 1032), replayContext.mul((model)->BSIM4pvoffcv, Inv_LW, 1033), 1034));
            ((pParam)->BSIM4kvth0we = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4kvth0we, replayContext.mul((model)->BSIM4lkvth0we, Inv_L, 1035), 1036), replayContext.mul((model)->BSIM4wkvth0we, Inv_W, 1037), 1038), replayContext.mul((model)->BSIM4pkvth0we, Inv_LW, 1039), 1040));
            ((pParam)->BSIM4k2we = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4k2we, replayContext.mul((model)->BSIM4lk2we, Inv_L, 1041), 1042), replayContext.mul((model)->BSIM4wk2we, Inv_W, 1043), 1044), replayContext.mul((model)->BSIM4pk2we, Inv_LW, 1045), 1046));
            ((pParam)->BSIM4ku0we = replayContext.add(replayContext.add(replayContext.add((model)->BSIM4ku0we, replayContext.mul((model)->BSIM4lku0we, Inv_L, 1047), 1048), replayContext.mul((model)->BSIM4wku0we, Inv_W, 1049), 1050), replayContext.mul((model)->BSIM4pku0we, Inv_LW, 1051), 1052));
            ((pParam)->BSIM4abulkCVfactor = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.power((replayContext.div((pParam)->BSIM4clc, (pParam)->BSIM4leffCV, 1053)), (pParam)->BSIM4cle, 1054), 1055));
            (T0 = (replayContext.sub(TRatio, replayContext.literal(0x1.0000000000000p+0), 1056)));
            (PowWeffWr = replayContext.mul(replayContext.power(replayContext.mul((pParam)->BSIM4weffCJ, replayContext.literal(0x1.e848000000000p+19), 1057), (pParam)->BSIM4wr, 1058), (here)->BSIM4nf, 1059));
            (T1 = (T2 = (T3 = (T4 = replayContext.literal(0x0.0p+0)))));
            if (((model)->BSIM4tempMod == 0)) {
              ((pParam)->BSIM4ua = replayContext.add((pParam)->BSIM4ua, replayContext.mul((pParam)->BSIM4ua1, T0, 1060), 1061));
              ((pParam)->BSIM4ub = replayContext.add((pParam)->BSIM4ub, replayContext.mul((pParam)->BSIM4ub1, T0, 1062), 1063));
              ((pParam)->BSIM4uc = replayContext.add((pParam)->BSIM4uc, replayContext.mul((pParam)->BSIM4uc1, T0, 1064), 1065));
              ((pParam)->BSIM4ud = replayContext.add((pParam)->BSIM4ud, replayContext.mul((pParam)->BSIM4ud1, T0, 1066), 1067));
              ((pParam)->BSIM4vsattemp = replayContext.sub((pParam)->BSIM4vsat, replayContext.mul((pParam)->BSIM4at, T0, 1068), 1069));
              (T10 = replayContext.mul((pParam)->BSIM4prt, T0, 1070));
              if ((model)->BSIM4rdsMod) {
                (T1 = replayContext.add((pParam)->BSIM4rdw, T10, 1071));
                (T2 = replayContext.add((model)->BSIM4rdwmin, T10, 1072));
                (T3 = replayContext.add((pParam)->BSIM4rsw, T10, 1073));
                (T4 = replayContext.add((model)->BSIM4rswmin, T10, 1074));
              }
              ((pParam)->BSIM4rds0 = replayContext.div(replayContext.mul((replayContext.add((pParam)->BSIM4rdsw, T10, 1075)), (here)->BSIM4nf, 1076), PowWeffWr, 1077));
              ((pParam)->BSIM4rdswmin = replayContext.div(replayContext.mul((replayContext.add((model)->BSIM4rdswmin, T10, 1078)), (here)->BSIM4nf, 1079), PowWeffWr, 1080));
            } else {
              ((pParam)->BSIM4ua = replayContext.mul((pParam)->BSIM4ua, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4ua1, delTemp, 1081), 1082)), 1083));
              ((pParam)->BSIM4ub = replayContext.mul((pParam)->BSIM4ub, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4ub1, delTemp, 1084), 1085)), 1086));
              ((pParam)->BSIM4uc = replayContext.mul((pParam)->BSIM4uc, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4uc1, delTemp, 1087), 1088)), 1089));
              ((pParam)->BSIM4ud = replayContext.mul((pParam)->BSIM4ud, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4ud1, delTemp, 1090), 1091)), 1092));
              ((pParam)->BSIM4vsattemp = replayContext.mul((pParam)->BSIM4vsat, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4at, delTemp, 1093), 1094)), 1095));
              (T10 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4prt, delTemp, 1096), 1097));
              if ((model)->BSIM4rdsMod) {
                (T1 = replayContext.mul((pParam)->BSIM4rdw, T10, 1098));
                (T2 = replayContext.mul((model)->BSIM4rdwmin, T10, 1099));
                (T3 = replayContext.mul((pParam)->BSIM4rsw, T10, 1100));
                (T4 = replayContext.mul((model)->BSIM4rswmin, T10, 1101));
              }
              ((pParam)->BSIM4rds0 = replayContext.div(replayContext.mul(replayContext.mul((pParam)->BSIM4rdsw, T10, 1102), (here)->BSIM4nf, 1103), PowWeffWr, 1104));
              ((pParam)->BSIM4rdswmin = replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4rdswmin, T10, 1105), (here)->BSIM4nf, 1106), PowWeffWr, 1107));
            }
            if (replayContext.compare(Comparison::less, T1, replayContext.literal(0x0.0p+0), 1108)) {
              (T1 = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41055), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Rdw at current temperature is negative; set to 0.\n");
            }
            if (replayContext.compare(Comparison::less, T2, replayContext.literal(0x0.0p+0), 1109)) {
              (T2 = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41059), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Rdwmin at current temperature is negative; set to 0.\n");
            }
            ((pParam)->BSIM4rd0 = replayContext.div(T1, PowWeffWr, 1110));
            ((pParam)->BSIM4rdwmin = replayContext.div(T2, PowWeffWr, 1111));
            if (replayContext.compare(Comparison::less, T3, replayContext.literal(0x0.0p+0), 1112)) {
              (T3 = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41065), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Rsw at current temperature is negative; set to 0.\n");
            }
            if (replayContext.compare(Comparison::less, T4, replayContext.literal(0x0.0p+0), 1113)) {
              (T4 = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41069), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Rswmin at current temperature is negative; set to 0.\n");
            }
            ((pParam)->BSIM4rs0 = replayContext.div(T3, PowWeffWr, 1114));
            ((pParam)->BSIM4rswmin = replayContext.div(T4, PowWeffWr, 1115));
            if (replayContext.compare(Comparison::greater, (pParam)->BSIM4u0, replayContext.literal(0x1.0000000000000p+0), 1116))             ((pParam)->BSIM4u0 = replayContext.div((pParam)->BSIM4u0, replayContext.literal(0x1.3880000000000p+13), 1117));
            (T5 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4up, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4leff, 1118), (pParam)->BSIM4lp, 1119), 1120), 1121), 1122));
            ((pParam)->BSIM4u0temp = replayContext.mul(replayContext.mul((pParam)->BSIM4u0, T5, 1123), replayContext.power(TRatio, (pParam)->BSIM4ute, 1124), 1125));
            if (replayContext.compare(Comparison::less, (pParam)->BSIM4eu, replayContext.literal(0x0.0p+0), 1126)) {
              ((pParam)->BSIM4eu = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41083), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: eu has been negative; reset to 0.0.\n");
            }
            ((pParam)->BSIM4vfbsdoff = replayContext.mul((pParam)->BSIM4vfbsdoff, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4tvfbsdoff, delTemp, 1127), 1128)), 1129));
            ((pParam)->BSIM4voff = replayContext.mul((pParam)->BSIM4voff, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4tvoff, delTemp, 1130), 1131)), 1132));
            if ((static_cast<int>(((model)->BSIM4vtlGiven)) && (replayContext.compare(Comparison::greater, (model)->BSIM4vtl, replayContext.literal(0x0.0p+0), 1133)))) {
              if (replayContext.compare(Comparison::less, (model)->BSIM4lc, replayContext.literal(0x0.0p+0), 1134))               ((pParam)->BSIM4lc = replayContext.literal(0x0.0p+0)); else               ((pParam)->BSIM4lc = (model)->BSIM4lc);
              (T0 = replayContext.div((pParam)->BSIM4leff, (replayContext.add(replayContext.mul((pParam)->BSIM4xn, (pParam)->BSIM4leff, 1135), (pParam)->BSIM4lc, 1136)), 1137));
              ((pParam)->BSIM4tfactor = replayContext.div((replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T0, 1138)), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 1139)), 1140));
            }
            ((pParam)->BSIM4cgdo = replayContext.mul((replayContext.add((model)->BSIM4cgdo, (pParam)->BSIM4cf, 1141)), (pParam)->BSIM4weffCV, 1142));
            ((pParam)->BSIM4cgso = replayContext.mul((replayContext.add((model)->BSIM4cgso, (pParam)->BSIM4cf, 1143)), (pParam)->BSIM4weffCV, 1144));
            ((pParam)->BSIM4cgbo = replayContext.mul(replayContext.mul((model)->BSIM4cgbo, (pParam)->BSIM4leffCV, 1145), (here)->BSIM4nf, 1146));
            if (((!(model)->BSIM4ndepGiven) && static_cast<int>((model)->BSIM4gamma1Given))) {
              (T0 = replayContext.mul((pParam)->BSIM4gamma1, (model)->BSIM4coxe, 1147));
              ((pParam)->BSIM4ndep = replayContext.mul(replayContext.mul(replayContext.literal(0x1.98446541fe05ep+74), T0, 1148), T0, 1149));
            }
            ((pParam)->BSIM4phi = replayContext.add(replayContext.add(replayContext.mul(Vtm0, replayContext.log(replayContext.div((pParam)->BSIM4ndep, ni, 1150), 1151), 1152), (pParam)->BSIM4phin, 1153), replayContext.literal(0x1.999999999999ap-2), 1154));
            ((pParam)->BSIM4sqrtPhi = replayContext.sqrt((pParam)->BSIM4phi, 1155));
            ((pParam)->BSIM4phis3 = replayContext.mul((pParam)->BSIM4sqrtPhi, (pParam)->BSIM4phi, 1156));
            ((pParam)->BSIM4Xdep0 = replayContext.mul(replayContext.sqrt(replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), replayContext.literal(0x1.c79c799649979p-34), 1157), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.7a4e7164efbbcp-63), (pParam)->BSIM4ndep, 1158), replayContext.literal(0x1.e848000000000p+19), 1159)), 1160), 1161), (pParam)->BSIM4sqrtPhi, 1162));
            ((pParam)->BSIM4sqrtXdep0 = replayContext.sqrt((pParam)->BSIM4Xdep0, 1163));
            ((pParam)->BSIM4litl = replayContext.sqrt(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (pParam)->BSIM4xj, 1164), (model)->BSIM4toxe, 1165), 1166));
            ((pParam)->BSIM4vbi = replayContext.mul(Vtm0, replayContext.log(replayContext.div(replayContext.mul((pParam)->BSIM4nsd, (pParam)->BSIM4ndep, 1167), (replayContext.mul(ni, ni, 1168)), 1169), 1170), 1171));
            if (replayContext.compare(Comparison::greater, (pParam)->BSIM4ngate, replayContext.literal(0x0.0p+0), 1172)) {
              ((pParam)->BSIM4vfbsd = replayContext.mul(Vtm0, replayContext.log(replayContext.div((pParam)->BSIM4ngate, (pParam)->BSIM4nsd, 1173), 1174), 1175));
            } else             ((pParam)->BSIM4vfbsd = replayContext.literal(0x0.0p+0));
            ((pParam)->BSIM4cdep0 = replayContext.sqrt(replayContext.div(replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.7a4e7164efbbcp-63), replayContext.literal(0x1.c79c799649979p-34), 1176), (pParam)->BSIM4ndep, 1177), replayContext.literal(0x1.e848000000000p+19), 1178), replayContext.literal(0x1.0000000000000p+1), 1179), (pParam)->BSIM4phi, 1180), 1181));
            ((pParam)->BSIM4ToxRatio = replayContext.div(replayContext.div(replayContext.exp(replayContext.mul((pParam)->BSIM4ntox, replayContext.log(replayContext.div((model)->BSIM4toxref, (model)->BSIM4toxe, 1182), 1183), 1184), 1185), (model)->BSIM4toxe, 1186), (model)->BSIM4toxe, 1187));
            ((pParam)->BSIM4ToxRatioEdge = replayContext.div(replayContext.div(replayContext.div(replayContext.div(replayContext.exp(replayContext.mul((pParam)->BSIM4ntox, replayContext.log(replayContext.div((model)->BSIM4toxref, (replayContext.mul((model)->BSIM4toxe, (pParam)->BSIM4poxedge, 1188)), 1189), 1190), 1191), 1192), (model)->BSIM4toxe, 1193), (model)->BSIM4toxe, 1194), (pParam)->BSIM4poxedge, 1195), (pParam)->BSIM4poxedge, 1196));
            ((pParam)->BSIM4Aechvb = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.0af30bb3d557fp-21) : replayContext.literal(0x1.6fcbda863e0ffp-22)));
            ((pParam)->BSIM4Bechvb = ((((model)->BSIM4type == 1)) ? replayContext.literal(0x1.5b3aabf680000p+39) : replayContext.literal(0x1.0f95d68080000p+40)));
            ((pParam)->BSIM4AechvbEdge = replayContext.mul(replayContext.mul(replayContext.mul((pParam)->BSIM4Aechvb, (pParam)->BSIM4weff, 1197), (model)->BSIM4dlcig, 1198), (pParam)->BSIM4ToxRatioEdge, 1199));
            ((pParam)->BSIM4BechvbEdge = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4Bechvb, 1200), (model)->BSIM4toxe, 1201), (pParam)->BSIM4poxedge, 1202));
            ((pParam)->BSIM4Aechvb = replayContext.mul((pParam)->BSIM4Aechvb, replayContext.mul(replayContext.mul((pParam)->BSIM4weff, (pParam)->BSIM4leff, 1203), (pParam)->BSIM4ToxRatio, 1204), 1205));
            ((pParam)->BSIM4Bechvb = replayContext.mul((pParam)->BSIM4Bechvb, replayContext.sub(replayContext.literal(0), (model)->BSIM4toxe, 1206), 1207));
            ((pParam)->BSIM4mstar = replayContext.add(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.atanZero((pParam)->BSIM4minv, 1208), replayContext.literal(0x1.921fb54524550p+1), 1209), 1210));
            ((pParam)->BSIM4voffcbn = replayContext.add((pParam)->BSIM4voff, replayContext.div((model)->BSIM4voffl, (pParam)->BSIM4leff, 1211), 1212));
            ((pParam)->BSIM4ldeb = replayContext.div(replayContext.sqrt(replayContext.div(replayContext.mul(replayContext.literal(0x1.c79c799649979p-34), Vtm0, 1213), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.7a4e7164efbbcp-63), (pParam)->BSIM4ndep, 1214), replayContext.literal(0x1.e848000000000p+19), 1215)), 1216), 1217), replayContext.literal(0x1.8000000000000p+1), 1218));
            ((pParam)->BSIM4acde = replayContext.mul((pParam)->BSIM4acde, replayContext.power((replayContext.div((pParam)->BSIM4ndep, replayContext.literal(0x1.1c37937e08000p+54), 1219)), replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-2), 1220), 1221), 1222));
            if ((static_cast<int>((model)->BSIM4k1Given) || static_cast<int>((model)->BSIM4k2Given))) {
              if ((!(model)->BSIM4k1Given)) {
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41164), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: k1 should be specified with k2.\n");
                ((pParam)->BSIM4k1 = replayContext.literal(0x1.0f5c28f5c28f6p-1));
              }
              if ((!(model)->BSIM4k2Given)) {
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41168), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: k2 should be specified with k1.\n");
                ((pParam)->BSIM4k2 = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.30be0ded288cep-6), 1223));
              }
              if ((model)->BSIM4nsubGiven)               cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41172), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: nsub is ignored because k1 or k2 is given.\n");
              if ((model)->BSIM4xtGiven)               cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41174), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: xt is ignored because k1 or k2 is given.\n");
              if ((model)->BSIM4vbxGiven)               cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41176), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: vbx is ignored because k1 or k2 is given.\n");
              if ((model)->BSIM4gamma1Given)               cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41178), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: gamma1 is ignored because k1 or k2 is given.\n");
              if ((model)->BSIM4gamma2Given)               cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41180), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: gamma2 is ignored because k1 or k2 is given.\n");
            } else {
              if ((!(model)->BSIM4vbxGiven))               ((pParam)->BSIM4vbx = replayContext.sub((pParam)->BSIM4phi, replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.9586ba6ed1440p-11), (pParam)->BSIM4ndep, 1224), (pParam)->BSIM4xt, 1225), (pParam)->BSIM4xt, 1226), 1227));
              if (replayContext.compare(Comparison::greater, (pParam)->BSIM4vbx, replayContext.literal(0x0.0p+0), 1228))               ((pParam)->BSIM4vbx = replayContext.sub(replayContext.literal(0), (pParam)->BSIM4vbx, 1229));
              if (replayContext.compare(Comparison::greater, (pParam)->BSIM4vbm, replayContext.literal(0x0.0p+0), 1230))               ((pParam)->BSIM4vbm = replayContext.sub(replayContext.literal(0), (pParam)->BSIM4vbm, 1231));
              if ((!(model)->BSIM4gamma1Given))               ((pParam)->BSIM4gamma1 = replayContext.div(replayContext.mul(replayContext.literal(0x1.94d4d5a9fcbd9p-38), replayContext.sqrt((pParam)->BSIM4ndep, 1232), 1233), (model)->BSIM4coxe, 1234));
              if ((!(model)->BSIM4gamma2Given))               ((pParam)->BSIM4gamma2 = replayContext.div(replayContext.mul(replayContext.literal(0x1.94d4d5a9fcbd9p-38), replayContext.sqrt((pParam)->BSIM4nsub, 1235), 1236), (model)->BSIM4coxe, 1237));
              (T0 = replayContext.sub((pParam)->BSIM4gamma1, (pParam)->BSIM4gamma2, 1238));
              (T1 = replayContext.sub(replayContext.sqrt(replayContext.sub((pParam)->BSIM4phi, (pParam)->BSIM4vbx, 1239), 1240), (pParam)->BSIM4sqrtPhi, 1241));
              (T2 = replayContext.sub(replayContext.sqrt(replayContext.mul((pParam)->BSIM4phi, (replayContext.sub((pParam)->BSIM4phi, (pParam)->BSIM4vbm, 1242)), 1243), 1244), (pParam)->BSIM4phi, 1245));
              ((pParam)->BSIM4k2 = replayContext.div(replayContext.mul(T0, T1, 1246), (replayContext.add(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T2, 1247), (pParam)->BSIM4vbm, 1248)), 1249));
              ((pParam)->BSIM4k1 = replayContext.sub((pParam)->BSIM4gamma2, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4k2, 1250), replayContext.sqrt(replayContext.sub((pParam)->BSIM4phi, (pParam)->BSIM4vbm, 1251), 1252), 1253), 1254));
            }
            if ((!(model)->BSIM4vfbGiven)) {
              if ((model)->BSIM4vth0Given) {
                ((pParam)->BSIM4vfb = replayContext.sub(replayContext.sub(replayContext.mul(replayContext.scalar((model)->BSIM4type), (pParam)->BSIM4vth0, 1255), (pParam)->BSIM4phi, 1256), replayContext.mul((pParam)->BSIM4k1, (pParam)->BSIM4sqrtPhi, 1257), 1258));
              } else {
                ((pParam)->BSIM4vfb = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 1259));
              }
            }
            if ((!(model)->BSIM4vth0Given)) {
              ((pParam)->BSIM4vth0 = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.add(replayContext.add((pParam)->BSIM4vfb, (pParam)->BSIM4phi, 1260), replayContext.mul((pParam)->BSIM4k1, (pParam)->BSIM4sqrtPhi, 1261), 1262)), 1263));
            }
            ((pParam)->BSIM4k1ox = replayContext.div(replayContext.mul((pParam)->BSIM4k1, (model)->BSIM4toxe, 1264), (model)->BSIM4toxm, 1265));
            (tmp = replayContext.sqrt(replayContext.mul(replayContext.mul(replayContext.div(replayContext.literal(0x1.c79c799649979p-34), (replayContext.mul((model)->BSIM4epsrox, replayContext.literal(0x1.37875d0e296eap-37), 1266)), 1267), (model)->BSIM4toxe, 1268), (pParam)->BSIM4Xdep0, 1269), 1270));
            (T0 = replayContext.div(replayContext.mul((pParam)->BSIM4dsub, (pParam)->BSIM4leff, 1271), tmp, 1272));
            if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 1273)) {
              (T1 = replayContext.exp(T0, 1274));
              (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 1275));
              (T3 = replayContext.mul(T2, T2, 1276));
              (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 1277), replayContext.literal(0x1.ee001eeac3af4p-50), 1278), 1279));
              ((pParam)->BSIM4theta0vb0 = replayContext.div(T1, T4, 1280));
            } else             ((pParam)->BSIM4theta0vb0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 1281)), 1282));
            (T0 = replayContext.div(replayContext.mul((pParam)->BSIM4drout, (pParam)->BSIM4leff, 1283), tmp, 1284));
            if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 1285)) {
              (T1 = replayContext.exp(T0, 1286));
              (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 1287));
              (T3 = replayContext.mul(T2, T2, 1288));
              (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 1289), replayContext.literal(0x1.ee001eeac3af4p-50), 1290), 1291));
              (T5 = replayContext.div(T1, T4, 1292));
            } else             (T5 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 1293)), 1294));
            ((pParam)->BSIM4thetaRout = replayContext.add(replayContext.mul((pParam)->BSIM4pdibl1, T5, 1295), (pParam)->BSIM4pdibl2, 1296));
            (tmp = replayContext.sqrt((pParam)->BSIM4Xdep0, 1297));
            (tmp1 = replayContext.sub((pParam)->BSIM4vbi, (pParam)->BSIM4phi, 1298));
            (tmp2 = replayContext.mul((model)->BSIM4factor1, tmp, 1299));
            (T0 = replayContext.div(replayContext.mul(replayContext.mul((pParam)->BSIM4dvt1w, (pParam)->BSIM4weff, 1300), (pParam)->BSIM4leff, 1301), tmp2, 1302));
            if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 1303)) {
              (T1 = replayContext.exp(T0, 1304));
              (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 1305));
              (T3 = replayContext.mul(T2, T2, 1306));
              (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 1307), replayContext.literal(0x1.ee001eeac3af4p-50), 1308), 1309));
              (T8 = replayContext.div(T1, T4, 1310));
            } else             (T8 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 1311)), 1312));
            (T0 = replayContext.mul((pParam)->BSIM4dvt0w, T8, 1313));
            (T8 = replayContext.mul(T0, tmp1, 1314));
            (T0 = replayContext.div(replayContext.mul((pParam)->BSIM4dvt1, (pParam)->BSIM4leff, 1315), tmp2, 1316));
            if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 1317)) {
              (T1 = replayContext.exp(T0, 1318));
              (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 1319));
              (T3 = replayContext.mul(T2, T2, 1320));
              (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 1321), replayContext.literal(0x1.ee001eeac3af4p-50), 1322), 1323));
              (T9 = replayContext.div(T1, T4, 1324));
            } else             (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 1325)), 1326));
            (T9 = replayContext.mul(replayContext.mul((pParam)->BSIM4dvt0, T9, 1327), tmp1, 1328));
            (T4 = replayContext.div(replayContext.mul((model)->BSIM4toxe, (pParam)->BSIM4phi, 1329), (replayContext.add((pParam)->BSIM4weff, (pParam)->BSIM4w0, 1330)), 1331));
            (T0 = replayContext.sqrt(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div((pParam)->BSIM4lpe0, (pParam)->BSIM4leff, 1332), 1333), 1334));
            if (((((model)->BSIM4tempMod == 1)) || (((model)->BSIM4tempMod == 0))))             (T3 = replayContext.mul((replayContext.add((pParam)->BSIM4kt1, replayContext.div((pParam)->BSIM4kt1l, (pParam)->BSIM4leff, 1335), 1336)), (replayContext.sub(TRatio, replayContext.literal(0x1.0000000000000p+0), 1337)), 1338));
            if (((model)->BSIM4tempMod == 2))             (T3 = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4kt1, 1339), (replayContext.sub(TRatio, replayContext.literal(0x1.0000000000000p+0), 1340)), 1341));
            (T5 = replayContext.add(replayContext.mul(replayContext.mul((pParam)->BSIM4k1ox, (replayContext.sub(T0, replayContext.literal(0x1.0000000000000p+0), 1342)), 1343), (pParam)->BSIM4sqrtPhi, 1344), T3, 1345));
            ((pParam)->BSIM4vfbzbfactor = replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(replayContext.sub(replayContext.sub(replayContext.literal(0), T8, 1346), T9, 1347), replayContext.mul((pParam)->BSIM4k3, T4, 1348), 1349), T5, 1350), (pParam)->BSIM4phi, 1351), replayContext.mul((pParam)->BSIM4k1, (pParam)->BSIM4sqrtPhi, 1352), 1353));
            (wlod = (model)->BSIM4wlod);
            if (replayContext.compare(Comparison::less, (model)->BSIM4wlod, replayContext.literal(0x0.0p+0), 1354)) {
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41306), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 811, (model)->BSIM4wlod, "Warning: WLOD = %g is less than 0. 0.0 is used\n", (model)->BSIM4wlod);
              (wlod = replayContext.literal(0x0.0p+0));
            }
            (T0 = replayContext.power(Lnew, (model)->BSIM4llodku0, 1355));
            (W_tmp = replayContext.add(Wnew, wlod, 1356));
            (T1 = replayContext.power(W_tmp, (model)->BSIM4wlodku0, 1357));
            (tmp1 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4lku0, T0, 1358), replayContext.div((model)->BSIM4wku0, T1, 1359), 1360), replayContext.div((model)->BSIM4pku0, (replayContext.mul(T0, T1, 1361)), 1362), 1363));
            ((pParam)->BSIM4ku0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), tmp1, 1364));
            (T0 = replayContext.power(Lnew, (model)->BSIM4llodvth, 1365));
            (T1 = replayContext.power(W_tmp, (model)->BSIM4wlodvth, 1366));
            (tmp1 = replayContext.add(replayContext.add(replayContext.div((model)->BSIM4lkvth0, T0, 1367), replayContext.div((model)->BSIM4wkvth0, T1, 1368), 1369), replayContext.div((model)->BSIM4pkvth0, (replayContext.mul(T0, T1, 1370)), 1371), 1372));
            ((pParam)->BSIM4kvth0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), tmp1, 1373));
            ((pParam)->BSIM4kvth0 = replayContext.sqrt(replayContext.add(replayContext.mul((pParam)->BSIM4kvth0, (pParam)->BSIM4kvth0, 1374), replayContext.literal(0x1.12e0be826d695p-30), 1375), 1376));
            (T0 = (replayContext.sub(TRatio, replayContext.literal(0x1.0000000000000p+0), 1377)));
            ((pParam)->BSIM4ku0temp = replayContext.add(replayContext.mul((pParam)->BSIM4ku0, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((model)->BSIM4tku0, T0, 1378), 1379)), 1380), replayContext.literal(0x1.12e0be826d695p-30), 1381));
            (Inv_saref = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add((model)->BSIM4saref, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Ldrn, 1382), 1383)), 1384));
            (Inv_sbref = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add((model)->BSIM4sbref, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Ldrn, 1385), 1386)), 1387));
            ((pParam)->BSIM4inv_od_ref = replayContext.add(Inv_saref, Inv_sbref, 1388));
            ((pParam)->BSIM4rho_ref = replayContext.mul(replayContext.div((model)->BSIM4ku0, (pParam)->BSIM4ku0temp, 1389), (pParam)->BSIM4inv_od_ref, 1390));
          }
          if ((((replayContext.compare(Comparison::greater, (here)->BSIM4sa, replayContext.literal(0x0.0p+0), 1391)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sb, replayContext.literal(0x0.0p+0), 1392))) && (((replayContext.compare(Comparison::equal, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 1393)) || (((replayContext.compare(Comparison::greater, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 1394)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sd, replayContext.literal(0x0.0p+0), 1395)))))))) {
            (Inv_sa = replayContext.scalar(0));
            (Inv_sb = replayContext.scalar(0));
            (kvsat = (model)->BSIM4kvsat);
            if (replayContext.compare(Comparison::less, (model)->BSIM4kvsat, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 1396), 1397)) {
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41341), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 798, (model)->BSIM4kvsat, "Warning: KVSAT = %g is too small; -1.0 is used.\n", (model)->BSIM4kvsat);
              (kvsat = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 1398));
            }
            if (replayContext.compare(Comparison::greater, (model)->BSIM4kvsat, replayContext.literal(0x1.0000000000000p+0), 1399)) {
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41345), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 798, (model)->BSIM4kvsat, "Warning: KVSAT = %g is too big; 1.0 is used.\n", (model)->BSIM4kvsat);
              (kvsat = replayContext.literal(0x1.0000000000000p+0));
            }
            for ((i = 0); replayContext.compare(Comparison::less, replayContext.scalar(i), (here)->BSIM4nf, 1400); (i++)) {
              replayContext.iteration();
{
                (T0 = replayContext.div(replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4nf, 1401), (replayContext.add(replayContext.add((here)->BSIM4sa, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Ldrn, 1402), 1403), replayContext.mul(replayContext.scalar(i), (replayContext.add((here)->BSIM4sd, Ldrn, 1404)), 1405), 1406)), 1407));
                (T1 = replayContext.div(replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4nf, 1408), (replayContext.add(replayContext.add((here)->BSIM4sb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Ldrn, 1409), 1410), replayContext.mul(replayContext.scalar(i), (replayContext.add((here)->BSIM4sd, Ldrn, 1411)), 1412), 1413)), 1414));
                (Inv_sa = replayContext.add(Inv_sa, T0, 1415));
                (Inv_sb = replayContext.add(Inv_sb, T1, 1416));
              }
            }
            (Inv_ODeff = replayContext.add(Inv_sa, Inv_sb, 1417));
            (rho = replayContext.mul(replayContext.div((model)->BSIM4ku0, (pParam)->BSIM4ku0temp, 1418), Inv_ODeff, 1419));
            (T0 = replayContext.div((replayContext.add(replayContext.literal(0x1.0000000000000p+0), rho, 1420)), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), (pParam)->BSIM4rho_ref, 1421)), 1422));
            ((here)->BSIM4u0temp = replayContext.mul((pParam)->BSIM4u0temp, T0, 1423));
            (T1 = replayContext.div((replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(kvsat, rho, 1424), 1425)), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(kvsat, (pParam)->BSIM4rho_ref, 1426), 1427)), 1428));
            ((here)->BSIM4vsattemp = replayContext.mul((pParam)->BSIM4vsattemp, T1, 1429));
            (OD_offset = replayContext.sub(Inv_ODeff, (pParam)->BSIM4inv_od_ref, 1430));
            (dvth0_lod = replayContext.mul(replayContext.div((model)->BSIM4kvth0, (pParam)->BSIM4kvth0, 1431), OD_offset, 1432));
            (dk2_lod = replayContext.mul(replayContext.div((model)->BSIM4stk2, replayContext.power((pParam)->BSIM4kvth0, (model)->BSIM4lodk2, 1433), 1434), OD_offset, 1435));
            (deta0_lod = replayContext.mul(replayContext.div((model)->BSIM4steta0, replayContext.power((pParam)->BSIM4kvth0, (model)->BSIM4lodeta0, 1436), 1437), OD_offset, 1438));
            ((here)->BSIM4vth0 = replayContext.add((pParam)->BSIM4vth0, dvth0_lod, 1439));
            ((here)->BSIM4eta0 = replayContext.add((pParam)->BSIM4eta0, deta0_lod, 1440));
            ((here)->BSIM4k2 = replayContext.add((pParam)->BSIM4k2, dk2_lod, 1441));
          } else {
            ((here)->BSIM4u0temp = (pParam)->BSIM4u0temp);
            ((here)->BSIM4vth0 = (pParam)->BSIM4vth0);
            ((here)->BSIM4vsattemp = (pParam)->BSIM4vsattemp);
            ((here)->BSIM4eta0 = (pParam)->BSIM4eta0);
            ((here)->BSIM4k2 = (pParam)->BSIM4k2);
          }
          if (replayContext.compare(Comparison::notEqual, (model)->BSIM4wpemod, replayContext.literal(0), 1442)) {
            if (((((!(here)->BSIM4scaGiven)) && ((!(here)->BSIM4scbGiven))) && ((!(here)->BSIM4sccGiven)))) {
              if ((static_cast<int>(((here)->BSIM4scGiven)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sc, replayContext.literal(0x0.0p+0), 1443)))) {
                (T1 = replayContext.add((here)->BSIM4sc, Wdrn, 1444));
                (T2 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (model)->BSIM4scref, 1445));
                ((here)->BSIM4sca = replayContext.div(replayContext.mul((model)->BSIM4scref, (model)->BSIM4scref, 1446), (replayContext.mul((here)->BSIM4sc, T1, 1447)), 1448));
                ((here)->BSIM4scb = replayContext.div((replayContext.sub(replayContext.mul((replayContext.add(replayContext.mul(replayContext.literal(0x1.999999999999ap-4), (here)->BSIM4sc, 1449), replayContext.mul(replayContext.literal(0x1.47ae147ae147bp-7), (model)->BSIM4scref, 1450), 1451)), replayContext.exp(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.4000000000000p+3), 1452), (here)->BSIM4sc, 1453), T2, 1454), 1455), 1456), replayContext.mul((replayContext.add(replayContext.mul(replayContext.literal(0x1.999999999999ap-4), T1, 1457), replayContext.mul(replayContext.literal(0x1.47ae147ae147bp-7), (model)->BSIM4scref, 1458), 1459)), replayContext.exp(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.4000000000000p+3), 1460), T1, 1461), T2, 1462), 1463), 1464), 1465)), Wdrn, 1466));
                ((here)->BSIM4scc = replayContext.div((replayContext.sub(replayContext.mul((replayContext.add(replayContext.mul(replayContext.literal(0x1.999999999999ap-5), (here)->BSIM4sc, 1467), replayContext.mul(replayContext.literal(0x1.47ae147ae147bp-9), (model)->BSIM4scref, 1468), 1469)), replayContext.exp(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.4000000000000p+4), 1470), (here)->BSIM4sc, 1471), T2, 1472), 1473), 1474), replayContext.mul((replayContext.add(replayContext.mul(replayContext.literal(0x1.999999999999ap-5), T1, 1475), replayContext.mul(replayContext.literal(0x1.47ae147ae147bp-9), (model)->BSIM4scref, 1476), 1477)), replayContext.exp(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.4000000000000p+4), 1478), T1, 1479), T2, 1480), 1481), 1482), 1483)), Wdrn, 1484));
              } else {
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41398), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: No WPE as none of SCA, SCB, SCC, SC is given and/or SC not positive.\n");
              }
            }
            (sceff = replayContext.add(replayContext.add((here)->BSIM4sca, replayContext.mul((model)->BSIM4web, (here)->BSIM4scb, 1485), 1486), replayContext.mul((model)->BSIM4wec, (here)->BSIM4scc, 1487), 1488));
            ((here)->BSIM4vth0 = replayContext.add((here)->BSIM4vth0, replayContext.mul((pParam)->BSIM4kvth0we, sceff, 1489), 1490));
            ((here)->BSIM4k2 = replayContext.add((here)->BSIM4k2, replayContext.mul((pParam)->BSIM4k2we, sceff, 1491), 1492));
            (T3 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4ku0we, sceff, 1493), 1494));
            if (replayContext.compare(Comparison::lessEqual, T3, replayContext.literal(0x0.0p+0), 1495)) {
              (T3 = replayContext.literal(0x0.0p+0));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41408), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: ku0we = %g is negatively too high. Negative mobility! \n");
            }
            ((here)->BSIM4u0temp = replayContext.mul((here)->BSIM4u0temp, T3, 1496));
          }
          ((here)->BSIM4vth0 = replayContext.add((here)->BSIM4vth0, (here)->BSIM4delvto, 1497));
          ((here)->BSIM4vfb = replayContext.add((pParam)->BSIM4vfb, replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4delvto, 1498), 1499));
          (T3 = replayContext.sub(replayContext.sub(replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 1500), (here)->BSIM4vfb, 1501), (pParam)->BSIM4phi, 1502));
          (T4 = replayContext.add(T3, T3, 1503));
          (T5 = replayContext.mul(replayContext.literal(0x1.4000000000000p+1), T3, 1504));
          ((here)->BSIM4vtfbphi1 = ((((model)->BSIM4type == 1)) ? T4 : T5));
          if (replayContext.compare(Comparison::less, (here)->BSIM4vtfbphi1, replayContext.literal(0x0.0p+0), 1505))           ((here)->BSIM4vtfbphi1 = replayContext.literal(0x0.0p+0));
          ((here)->BSIM4vtfbphi2 = replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T3, 1506));
          if (replayContext.compare(Comparison::less, (here)->BSIM4vtfbphi2, replayContext.literal(0x0.0p+0), 1507))           ((here)->BSIM4vtfbphi2 = replayContext.literal(0x0.0p+0));
          if (replayContext.compare(Comparison::less, (here)->BSIM4k2, replayContext.literal(0x0.0p+0), 1508)) {
            (T0 = replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1, 1509), (here)->BSIM4k2, 1510));
            ((here)->BSIM4vbsc = replayContext.mul(replayContext.literal(0x1.ccccccccccccdp-1), (replayContext.sub((pParam)->BSIM4phi, replayContext.mul(T0, T0, 1511), 1512)), 1513));
            if (replayContext.compare(Comparison::greater, (here)->BSIM4vbsc, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.8000000000000p+1), 1514), 1515))             ((here)->BSIM4vbsc = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.8000000000000p+1), 1516)); else             if (replayContext.compare(Comparison::less, (here)->BSIM4vbsc, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.e000000000000p+4), 1517), 1518))             ((here)->BSIM4vbsc = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.e000000000000p+4), 1519));
          } else           ((here)->BSIM4vbsc = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.e000000000000p+4), 1520));
          if (replayContext.compare(Comparison::greater, (here)->BSIM4vbsc, (pParam)->BSIM4vbm, 1521))           ((here)->BSIM4vbsc = (pParam)->BSIM4vbm);
          ((here)->BSIM4k2ox = replayContext.div(replayContext.mul((here)->BSIM4k2, (model)->BSIM4toxe, 1522), (model)->BSIM4toxm, 1523));
          ((here)->BSIM4vfbzb = replayContext.add((pParam)->BSIM4vfbzbfactor, replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 1524), 1525));
          ((here)->BSIM4cgso = (pParam)->BSIM4cgso);
          ((here)->BSIM4cgdo = (pParam)->BSIM4cgdo);
          (lnl = replayContext.log(replayContext.mul((pParam)->BSIM4leff, replayContext.literal(0x1.e848000000000p+19), 1526), 1527));
          (lnw = replayContext.log(replayContext.mul((pParam)->BSIM4weff, replayContext.literal(0x1.e848000000000p+19), 1528), 1529));
          (lnnf = replayContext.log((here)->BSIM4nf, 1530));
          (bodymode = replayContext.scalar(5));
          if ((((!(model)->BSIM4rbps0Given)) || ((!(model)->BSIM4rbpd0Given))))           (bodymode = replayContext.scalar(1)); else           if (((((!(model)->BSIM4rbsbx0Given) && (!(model)->BSIM4rbsby0Given))) || (((!(model)->BSIM4rbdbx0Given) && (!(model)->BSIM4rbdby0Given)))))           (bodymode = replayContext.scalar(3));
          if (((here)->BSIM4rbodyMod == 2)) {
            if (replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(5), 1531)) {
              (rbsbx = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbsbx0, 1532), replayContext.mul((model)->BSIM4rbsdbxl, lnl, 1533), 1534), replayContext.mul((model)->BSIM4rbsdbxw, lnw, 1535), 1536), replayContext.mul((model)->BSIM4rbsdbxnf, lnnf, 1537), 1538), 1539));
              (rbsby = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbsby0, 1540), replayContext.mul((model)->BSIM4rbsdbyl, lnl, 1541), 1542), replayContext.mul((model)->BSIM4rbsdbyw, lnw, 1543), 1544), replayContext.mul((model)->BSIM4rbsdbynf, lnnf, 1545), 1546), 1547));
              ((here)->BSIM4rbsb = replayContext.div(replayContext.mul(rbsbx, rbsby, 1548), (replayContext.add(rbsbx, rbsby, 1549)), 1550));
              (rbdbx = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbdbx0, 1551), replayContext.mul((model)->BSIM4rbsdbxl, lnl, 1552), 1553), replayContext.mul((model)->BSIM4rbsdbxw, lnw, 1554), 1555), replayContext.mul((model)->BSIM4rbsdbxnf, lnnf, 1556), 1557), 1558));
              (rbdby = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbdby0, 1559), replayContext.mul((model)->BSIM4rbsdbyl, lnl, 1560), 1561), replayContext.mul((model)->BSIM4rbsdbyw, lnw, 1562), 1563), replayContext.mul((model)->BSIM4rbsdbynf, lnnf, 1564), 1565), 1566));
              ((here)->BSIM4rbdb = replayContext.div(replayContext.mul(rbdbx, rbdby, 1567), (replayContext.add(rbdbx, rbdby, 1568)), 1569));
            }
            if (((replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(3), 1570)) || (replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(5), 1571)))) {
              ((here)->BSIM4rbps = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbps0, 1572), replayContext.mul((model)->BSIM4rbpsl, lnl, 1573), 1574), replayContext.mul((model)->BSIM4rbpsw, lnw, 1575), 1576), replayContext.mul((model)->BSIM4rbpsnf, lnnf, 1577), 1578), 1579));
              ((here)->BSIM4rbpd = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbpd0, 1580), replayContext.mul((model)->BSIM4rbpdl, lnl, 1581), 1582), replayContext.mul((model)->BSIM4rbpdw, lnw, 1583), 1584), replayContext.mul((model)->BSIM4rbpdnf, lnnf, 1585), 1586), 1587));
            }
            (rbpbx = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbpbx0, 1588), replayContext.mul((model)->BSIM4rbpbxl, lnl, 1589), 1590), replayContext.mul((model)->BSIM4rbpbxw, lnw, 1591), 1592), replayContext.mul((model)->BSIM4rbpbxnf, lnnf, 1593), 1594), 1595));
            (rbpby = replayContext.exp(replayContext.add(replayContext.add(replayContext.add(replayContext.log((model)->BSIM4rbpby0, 1596), replayContext.mul((model)->BSIM4rbpbyl, lnl, 1597), 1598), replayContext.mul((model)->BSIM4rbpbyw, lnw, 1599), 1600), replayContext.mul((model)->BSIM4rbpbynf, lnnf, 1601), 1602), 1603));
            ((here)->BSIM4rbpb = replayContext.div(replayContext.mul(rbpbx, rbpby, 1604), (replayContext.add(rbpbx, rbpby, 1605)), 1606));
          }
          if (((((here)->BSIM4rbodyMod == 1)) || (((((here)->BSIM4rbodyMod == 2)) && (replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(5), 1607)))))) {
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbdb, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1608))             ((here)->BSIM4grbdb = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbdb = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbdb, 1609), 1610));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbpb, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1611))             ((here)->BSIM4grbpb = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbpb = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbpb, 1612), 1613));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbps, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1614))             ((here)->BSIM4grbps = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbps = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbps, 1615), 1616));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbsb, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1617))             ((here)->BSIM4grbsb = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbsb = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbsb, 1618), 1619));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbpd, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1620))             ((here)->BSIM4grbpd = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbpd = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbpd, 1621), 1622));
          }
          if (((((here)->BSIM4rbodyMod == 2)) && (replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(3), 1623)))) {
            ((here)->BSIM4grbdb = ((here)->BSIM4grbsb = (model)->BSIM4gbmin));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbpb, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1624))             ((here)->BSIM4grbpb = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbpb = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbpb, 1625), 1626));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbps, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1627))             ((here)->BSIM4grbps = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbps = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbps, 1628), 1629));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbpd, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1630))             ((here)->BSIM4grbpd = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbpd = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbpd, 1631), 1632));
          }
          if (((((here)->BSIM4rbodyMod == 2)) && (replayContext.compare(Comparison::equal, bodymode, replayContext.scalar(1), 1633)))) {
            ((here)->BSIM4grbdb = ((here)->BSIM4grbsb = (model)->BSIM4gbmin));
            ((here)->BSIM4grbps = ((here)->BSIM4grbpd = replayContext.literal(0x1.f400000000000p+9)));
            if (replayContext.compare(Comparison::less, (here)->BSIM4rbpb, replayContext.literal(0x1.0624dd2f1a9fcp-10), 1634))             ((here)->BSIM4grbpb = replayContext.literal(0x1.f400000000000p+9)); else             ((here)->BSIM4grbpb = replayContext.add((model)->BSIM4gbmin, replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4rbpb, 1635), 1636));
          }
          ((here)->BSIM4grgeltd = replayContext.div(replayContext.mul((model)->BSIM4rshg, (replayContext.add((here)->BSIM4xgw, replayContext.div(replayContext.div((pParam)->BSIM4weffCJ, replayContext.literal(0x1.8000000000000p+1), 1637), (here)->BSIM4ngcon, 1638), 1639)), 1640), (replayContext.mul(replayContext.mul((here)->BSIM4ngcon, (here)->BSIM4nf, 1641), (replayContext.sub(Lnew, (model)->BSIM4xgl, 1642)), 1643)), 1644));
          if (replayContext.compare(Comparison::greater, (here)->BSIM4grgeltd, replayContext.literal(0x0.0p+0), 1645))           ((here)->BSIM4grgeltd = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4grgeltd, 1646)); else {
            ((here)->BSIM4grgeltd = replayContext.literal(0x1.f400000000000p+9));
            if (((here)->BSIM4rgateMod != 0))             cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41563), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: The gate conductance reset to 1.0e3 mho.\n");
          }
          (DMCGeff = replayContext.sub((model)->BSIM4dmcg, (model)->BSIM4dmcgt, 1647));
          (DMCIeff = (model)->BSIM4dmci);
          (DMDGeff = replayContext.sub((model)->BSIM4dmdg, (model)->BSIM4dmcgt, 1648));
          if ((here)->BSIM4sourcePerimeterGiven) {
            if (((model)->BSIM4perMod == 0))             ((here)->BSIM4Pseff = (here)->BSIM4sourcePerimeter); else             ((here)->BSIM4Pseff = replayContext.sub((here)->BSIM4sourcePerimeter, replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 1649), 1650));
          } else           cs_bsim45_PAeffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, DMCGeff, DMCIeff, DMDGeff, (&((here)->BSIM4Pseff)), (&dumPd), (&dumAs), (&dumAd));
          if ((here)->BSIM4drainPerimeterGiven) {
            if (((model)->BSIM4perMod == 0))             ((here)->BSIM4Pdeff = (here)->BSIM4drainPerimeter); else             ((here)->BSIM4Pdeff = replayContext.sub((here)->BSIM4drainPerimeter, replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 1651), 1652));
          } else           cs_bsim45_PAeffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, DMCGeff, DMCIeff, DMDGeff, (&dumPs), (&((here)->BSIM4Pdeff)), (&dumAs), (&dumAd));
          if ((here)->BSIM4sourceAreaGiven)           ((here)->BSIM4Aseff = (here)->BSIM4sourceArea); else           cs_bsim45_PAeffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, DMCGeff, DMCIeff, DMDGeff, (&dumPs), (&dumPd), (&((here)->BSIM4Aseff)), (&dumAd));
          if ((here)->BSIM4drainAreaGiven)           ((here)->BSIM4Adeff = (here)->BSIM4drainArea); else           cs_bsim45_PAeffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, DMCGeff, DMCIeff, DMDGeff, (&dumPs), (&dumPd), (&dumAs), (&((here)->BSIM4Adeff)));
          if (((here)->BSIM4sNodePrime != (here)->BSIM4sNode)) {
            ((here)->BSIM4sourceConductance = replayContext.literal(0x0.0p+0));
            if ((here)->BSIM4sourceSquaresGiven) {
              ((here)->BSIM4sourceConductance = replayContext.mul((model)->BSIM4sheetResistance, (here)->BSIM4sourceSquares, 1653));
            } else             if (((here)->BSIM4rgeoMod > 0)) {
              cs_bsim45_RdseffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4rgeoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, (model)->BSIM4sheetResistance, DMCGeff, DMCIeff, DMDGeff, 1, (&((here)->BSIM4sourceConductance)));
            } else {
              ((here)->BSIM4sourceConductance = replayContext.literal(0x0.0p+0));
            }
            if (replayContext.compare(Comparison::greater, (here)->BSIM4sourceConductance, replayContext.literal(0x0.0p+0), 1654))             ((here)->BSIM4sourceConductance = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4sourceConductance, 1655)); else {
              ((here)->BSIM4sourceConductance = replayContext.literal(0x1.f400000000000p+9));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41633), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Source conductance reset to 1.0e3 mho.\n");
            }
          } else {
            ((here)->BSIM4sourceConductance = replayContext.literal(0x0.0p+0));
          }
          if (((here)->BSIM4dNodePrime != (here)->BSIM4dNode)) {
            ((here)->BSIM4drainConductance = replayContext.literal(0x0.0p+0));
            if ((here)->BSIM4drainSquaresGiven) {
              ((here)->BSIM4drainConductance = replayContext.mul((model)->BSIM4sheetResistance, (here)->BSIM4drainSquares, 1656));
            } else             if (((here)->BSIM4rgeoMod > 0)) {
              cs_bsim45_RdseffGeo(replayContext, ckt, (here)->BSIM4nf, (here)->BSIM4geoMod, (here)->BSIM4rgeoMod, (here)->BSIM4min, (pParam)->BSIM4weffCJ, (model)->BSIM4sheetResistance, DMCGeff, DMCIeff, DMDGeff, 0, (&((here)->BSIM4drainConductance)));
            } else {
              ((here)->BSIM4drainConductance = replayContext.literal(0x0.0p+0));
            }
            if (replayContext.compare(Comparison::greater, (here)->BSIM4drainConductance, replayContext.literal(0x0.0p+0), 1657))             ((here)->BSIM4drainConductance = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (here)->BSIM4drainConductance, 1658)); else {
              ((here)->BSIM4drainConductance = replayContext.literal(0x1.f400000000000p+9));
              cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41664), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Drain conductance reset to 1.0e3 mho.\n");
            }
          } else {
            ((here)->BSIM4drainConductance = replayContext.literal(0x0.0p+0));
          }
          (Nvtms = replayContext.mul((model)->BSIM4vtm, (model)->BSIM4SjctEmissionCoeff, 1659));
          if (((replayContext.compare(Comparison::lessEqual, (here)->BSIM4Aseff, replayContext.literal(0x0.0p+0), 1660)) && (replayContext.compare(Comparison::lessEqual, (here)->BSIM4Pseff, replayContext.literal(0x0.0p+0), 1661)))) {
            (SourceSatCurrent = replayContext.literal(0x1.6849b86a12b9bp-47));
          } else {
            (SourceSatCurrent = replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4Aseff, (model)->BSIM4SjctTempSatCurDensity, 1662), replayContext.mul((here)->BSIM4Pseff, (model)->BSIM4SjctSidewallTempSatCurDensity, 1663), 1664), replayContext.mul(replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 1665), (model)->BSIM4SjctGateSidewallTempSatCurDensity, 1666), 1667));
          }
          if (replayContext.compare(Comparison::greater, SourceSatCurrent, replayContext.literal(0x0.0p+0), 1668)) {
            switch ((model)->BSIM4dioMod) {
              case (0):
                if (replayContext.compare(Comparison::greater, (replayContext.div((model)->BSIM4bvs, Nvtms, 1669)), replayContext.literal(0x1.1000000000000p+5), 1670))                 ((here)->BSIM4XExpBVS = replayContext.mul((model)->BSIM4xjbvs, replayContext.literal(0x1.ee001eeac3af4p-50), 1671)); else                 ((here)->BSIM4XExpBVS = replayContext.mul((model)->BSIM4xjbvs, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvs, 1672), Nvtms, 1673), 1674), 1675));
              break;
              case (1):
                cs_bsim45_DioIjthVjmEval(replayContext, Nvtms, (model)->BSIM4ijthsfwd, SourceSatCurrent, replayContext.literal(0x0.0p+0), (&((here)->BSIM4vjsmFwd)));
              ((here)->BSIM4IVjsmFwd = replayContext.mul(SourceSatCurrent, replayContext.exp(replayContext.div((here)->BSIM4vjsmFwd, Nvtms, 1676), 1677), 1678));
              break;
              case (2):
                if (replayContext.compare(Comparison::greater, (replayContext.div((model)->BSIM4bvs, Nvtms, 1679)), replayContext.literal(0x1.1000000000000p+5), 1680)) {
                  ((here)->BSIM4XExpBVS = replayContext.mul((model)->BSIM4xjbvs, replayContext.literal(0x1.ee001eeac3af4p-50), 1681));
                  (tmp = replayContext.literal(0x1.ee001eeac3af4p-50));
                } else {
                  ((here)->BSIM4XExpBVS = replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvs, 1682), Nvtms, 1683), 1684));
                  (tmp = (here)->BSIM4XExpBVS);
                  ((here)->BSIM4XExpBVS = replayContext.mul((here)->BSIM4XExpBVS, (model)->BSIM4xjbvs, 1685));
                }
              cs_bsim45_DioIjthVjmEval(replayContext, Nvtms, (model)->BSIM4ijthsfwd, SourceSatCurrent, (here)->BSIM4XExpBVS, (&((here)->BSIM4vjsmFwd)));
              (T0 = replayContext.exp(replayContext.div((here)->BSIM4vjsmFwd, Nvtms, 1686), 1687));
              ((here)->BSIM4IVjsmFwd = replayContext.mul(SourceSatCurrent, (replayContext.sub(replayContext.add(replayContext.sub(T0, replayContext.div((here)->BSIM4XExpBVS, T0, 1688), 1689), (here)->BSIM4XExpBVS, 1690), replayContext.literal(0x1.0000000000000p+0), 1691)), 1692));
              ((here)->BSIM4SslpFwd = replayContext.div(replayContext.mul(SourceSatCurrent, (replayContext.add(T0, replayContext.div((here)->BSIM4XExpBVS, T0, 1693), 1694)), 1695), Nvtms, 1696));
              (T2 = replayContext.div((model)->BSIM4ijthsrev, SourceSatCurrent, 1697));
              if (replayContext.compare(Comparison::less, T2, replayContext.literal(0x1.0000000000000p+0), 1698)) {
                (T2 = replayContext.literal(0x1.4000000000000p+3));
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41719), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: ijthsrev too small and set to 10 times IsbSat.\n");
              }
              ((here)->BSIM4vjsmRev = replayContext.sub(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvs, 1699), replayContext.mul(Nvtms, replayContext.log(replayContext.div((replayContext.sub(T2, replayContext.literal(0x1.0000000000000p+0), 1700)), (model)->BSIM4xjbvs, 1701), 1702), 1703), 1704));
              (T1 = replayContext.mul((model)->BSIM4xjbvs, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (replayContext.add((model)->BSIM4bvs, (here)->BSIM4vjsmRev, 1705)), 1706), Nvtms, 1707), 1708), 1709));
              ((here)->BSIM4IVjsmRev = replayContext.mul(SourceSatCurrent, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T1, 1710)), 1711));
              ((here)->BSIM4SslpRev = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), SourceSatCurrent, 1712), T1, 1713), Nvtms, 1714));
              break;
              default:
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41729), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 96, replayContext.scalar((model)->BSIM4dioMod), "Specified dioMod = %d not matched\n", (model)->BSIM4dioMod);
            }
          }
          (Nvtmd = replayContext.mul((model)->BSIM4vtm, (model)->BSIM4DjctEmissionCoeff, 1715));
          if (((replayContext.compare(Comparison::lessEqual, (here)->BSIM4Adeff, replayContext.literal(0x0.0p+0), 1716)) && (replayContext.compare(Comparison::lessEqual, (here)->BSIM4Pdeff, replayContext.literal(0x0.0p+0), 1717)))) {
            (DrainSatCurrent = replayContext.literal(0x1.6849b86a12b9bp-47));
          } else {
            (DrainSatCurrent = replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4Adeff, (model)->BSIM4DjctTempSatCurDensity, 1718), replayContext.mul((here)->BSIM4Pdeff, (model)->BSIM4DjctSidewallTempSatCurDensity, 1719), 1720), replayContext.mul(replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 1721), (model)->BSIM4DjctGateSidewallTempSatCurDensity, 1722), 1723));
          }
          if (replayContext.compare(Comparison::greater, DrainSatCurrent, replayContext.literal(0x0.0p+0), 1724)) {
            switch ((model)->BSIM4dioMod) {
              case (0):
                if (replayContext.compare(Comparison::greater, (replayContext.div((model)->BSIM4bvd, Nvtmd, 1725)), replayContext.literal(0x1.1000000000000p+5), 1726))                 ((here)->BSIM4XExpBVD = replayContext.mul((model)->BSIM4xjbvd, replayContext.literal(0x1.ee001eeac3af4p-50), 1727)); else                 ((here)->BSIM4XExpBVD = replayContext.mul((model)->BSIM4xjbvd, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvd, 1728), Nvtmd, 1729), 1730), 1731));
              break;
              case (1):
                cs_bsim45_DioIjthVjmEval(replayContext, Nvtmd, (model)->BSIM4ijthdfwd, DrainSatCurrent, replayContext.literal(0x0.0p+0), (&((here)->BSIM4vjdmFwd)));
              ((here)->BSIM4IVjdmFwd = replayContext.mul(DrainSatCurrent, replayContext.exp(replayContext.div((here)->BSIM4vjdmFwd, Nvtmd, 1732), 1733), 1734));
              break;
              case (2):
                if (replayContext.compare(Comparison::greater, (replayContext.div((model)->BSIM4bvd, Nvtmd, 1735)), replayContext.literal(0x1.1000000000000p+5), 1736)) {
                  ((here)->BSIM4XExpBVD = replayContext.mul((model)->BSIM4xjbvd, replayContext.literal(0x1.ee001eeac3af4p-50), 1737));
                  (tmp = replayContext.literal(0x1.ee001eeac3af4p-50));
                } else {
                  ((here)->BSIM4XExpBVD = replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvd, 1738), Nvtmd, 1739), 1740));
                  (tmp = (here)->BSIM4XExpBVD);
                  ((here)->BSIM4XExpBVD = replayContext.mul((here)->BSIM4XExpBVD, (model)->BSIM4xjbvd, 1741));
                }
              cs_bsim45_DioIjthVjmEval(replayContext, Nvtmd, (model)->BSIM4ijthdfwd, DrainSatCurrent, (here)->BSIM4XExpBVD, (&((here)->BSIM4vjdmFwd)));
              (T0 = replayContext.exp(replayContext.div((here)->BSIM4vjdmFwd, Nvtmd, 1742), 1743));
              ((here)->BSIM4IVjdmFwd = replayContext.mul(DrainSatCurrent, (replayContext.sub(replayContext.add(replayContext.sub(T0, replayContext.div((here)->BSIM4XExpBVD, T0, 1744), 1745), (here)->BSIM4XExpBVD, 1746), replayContext.literal(0x1.0000000000000p+0), 1747)), 1748));
              ((here)->BSIM4DslpFwd = replayContext.div(replayContext.mul(DrainSatCurrent, (replayContext.add(T0, replayContext.div((here)->BSIM4XExpBVD, T0, 1749), 1750)), 1751), Nvtmd, 1752));
              (T2 = replayContext.div((model)->BSIM4ijthdrev, DrainSatCurrent, 1753));
              if (replayContext.compare(Comparison::less, T2, replayContext.literal(0x1.0000000000000p+0), 1754)) {
                (T2 = replayContext.literal(0x1.4000000000000p+3));
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41778), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: ijthdrev too small and set to 10 times IdbSat.\n");
              }
              ((here)->BSIM4vjdmRev = replayContext.sub(replayContext.sub(replayContext.literal(0), (model)->BSIM4bvd, 1755), replayContext.mul(Nvtmd, replayContext.log(replayContext.div((replayContext.sub(T2, replayContext.literal(0x1.0000000000000p+0), 1756)), (model)->BSIM4xjbvd, 1757), 1758), 1759), 1760));
              (T1 = replayContext.mul((model)->BSIM4xjbvd, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (replayContext.add((model)->BSIM4bvd, (here)->BSIM4vjdmRev, 1761)), 1762), Nvtmd, 1763), 1764), 1765));
              ((here)->BSIM4IVjdmRev = replayContext.mul(DrainSatCurrent, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T1, 1766)), 1767));
              ((here)->BSIM4DslpRev = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), DrainSatCurrent, 1768), T1, 1769), Nvtmd, 1770));
              break;
              default:
                cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(41788), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 96, replayContext.scalar((model)->BSIM4dioMod), "Specified dioMod = %d not matched\n", (model)->BSIM4dioMod);
            }
          }
          (T0 = (replayContext.sub(TRatio, replayContext.literal(0x1.0000000000000p+0), 1771)));
          ((model)->BSIM4njtstemp = replayContext.mul((model)->BSIM4njts, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((model)->BSIM4tnjts, T0, 1772), 1773)), 1774));
          ((model)->BSIM4njtsswtemp = replayContext.mul((model)->BSIM4njtssw, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((model)->BSIM4tnjtssw, T0, 1775), 1776)), 1777));
          ((model)->BSIM4njtsswgtemp = replayContext.mul((model)->BSIM4njtsswg, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((model)->BSIM4tnjtsswg, T0, 1778), 1779)), 1780));
          (T7 = replayContext.mul(replayContext.div(Eg0, (model)->BSIM4vtm, 1781), T0, 1782));
          (T9 = replayContext.mul((model)->BSIM4xtss, T7, 1783));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1784)) {
              (T1 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1785), replayContext.literal(0x1.1000000000000p+5), 1786)), 1787));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1788), 1789)) {
              (T1 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T1 = replayContext.exp(T9, 1790));
            }
          }
          ;
          (T9 = replayContext.mul((model)->BSIM4xtsd, T7, 1791));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1792)) {
              (T2 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1793), replayContext.literal(0x1.1000000000000p+5), 1794)), 1795));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1796), 1797)) {
              (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T2 = replayContext.exp(T9, 1798));
            }
          }
          ;
          (T9 = replayContext.mul((model)->BSIM4xtssws, T7, 1799));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1800)) {
              (T3 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1801), replayContext.literal(0x1.1000000000000p+5), 1802)), 1803));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1804), 1805)) {
              (T3 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T3 = replayContext.exp(T9, 1806));
            }
          }
          ;
          (T9 = replayContext.mul((model)->BSIM4xtsswd, T7, 1807));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1808)) {
              (T4 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1809), replayContext.literal(0x1.1000000000000p+5), 1810)), 1811));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1812), 1813)) {
              (T4 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T4 = replayContext.exp(T9, 1814));
            }
          }
          ;
          (T9 = replayContext.mul((model)->BSIM4xtsswgs, T7, 1815));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1816)) {
              (T5 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1817), replayContext.literal(0x1.1000000000000p+5), 1818)), 1819));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1820), 1821)) {
              (T5 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T5 = replayContext.exp(T9, 1822));
            }
          }
          ;
          (T9 = replayContext.mul((model)->BSIM4xtsswgd, T7, 1823));
{
            if (replayContext.compare(Comparison::greater, T9, replayContext.literal(0x1.1000000000000p+5), 1824)) {
              (T6 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T9), 1825), replayContext.literal(0x1.1000000000000p+5), 1826)), 1827));
            } else             if (replayContext.compare(Comparison::less, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 1828), 1829)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
            } else {
              (T6 = replayContext.exp(T9, 1830));
            }
          }
          ;
          (T10 = replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 1831));
          ((here)->BSIM4SjctTempRevSatCur = replayContext.mul(replayContext.mul(T1, (here)->BSIM4Aseff, 1832), (model)->BSIM4jtss, 1833));
          ((here)->BSIM4DjctTempRevSatCur = replayContext.mul(replayContext.mul(T2, (here)->BSIM4Adeff, 1834), (model)->BSIM4jtsd, 1835));
          ((here)->BSIM4SswTempRevSatCur = replayContext.mul(replayContext.mul(T3, (here)->BSIM4Pseff, 1836), (model)->BSIM4jtssws, 1837));
          ((here)->BSIM4DswTempRevSatCur = replayContext.mul(replayContext.mul(T4, (here)->BSIM4Pdeff, 1838), (model)->BSIM4jtsswd, 1839));
          ((here)->BSIM4SswgTempRevSatCur = replayContext.mul(replayContext.mul(T5, T10, 1840), (model)->BSIM4jtsswgs, 1841));
          ((here)->BSIM4DswgTempRevSatCur = replayContext.mul(replayContext.mul(T6, T10, 1842), (model)->BSIM4jtsswgd, 1843));
          if (cs_bsim45_checkModel(replayContext, model, here, ckt)) {
            IFuid namarray[2];
            ((namarray)[0] = (model)->BSIM4modName);
            ((namarray)[1] = (here)->BSIM4name);
            cs_bsim45_record_fatal(replayContext, ckt, static_cast<uint32_t>(41824), "Fatal error(s) detected during BSIM4.5.0 parameter checking for %s in model %s", namarray);
            return (1);
          }
        }
      }
    }
  }
  return (0);
}

int cs_bsim45_NumFingerDiff(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int minSD, Scalar * nuIntD, Scalar * nuEndD, Scalar * nuIntS, Scalar * nuEndS) {
  int NF;
  (NF = replayContext.integer(nf, 1844));
  if ((((NF % 2)) != 0)) {
    ((*nuEndD) = ((*nuEndS) = replayContext.literal(0x1.0000000000000p+0)));
    ((*nuIntD) = ((*nuIntS) = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), ((replayContext.compare(Comparison::greater, (replayContext.div((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1845)), replayContext.literal(0x1.0000000000000p+1), 1846)), (replayContext.literal(0x0.0p+0)), 1847) ? (replayContext.div((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1848)), replayContext.literal(0x1.0000000000000p+1), 1849)) : (replayContext.literal(0x0.0p+0)))), 1850)));
  } else {
    if ((minSD == 1)) {
      ((*nuEndD) = replayContext.literal(0x1.0000000000000p+1));
      ((*nuIntD) = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), ((replayContext.compare(Comparison::greater, ((replayContext.sub(replayContext.div(nf, replayContext.literal(0x1.0000000000000p+1), 1851), replayContext.literal(0x1.0000000000000p+0), 1852))), (replayContext.literal(0x0.0p+0)), 1853) ? ((replayContext.sub(replayContext.div(nf, replayContext.literal(0x1.0000000000000p+1), 1854), replayContext.literal(0x1.0000000000000p+0), 1855))) : (replayContext.literal(0x0.0p+0)))), 1856));
      ((*nuEndS) = replayContext.literal(0x0.0p+0));
      ((*nuIntS) = nf);
    } else {
      ((*nuEndD) = replayContext.literal(0x0.0p+0));
      ((*nuIntD) = nf);
      ((*nuEndS) = replayContext.literal(0x1.0000000000000p+1));
      ((*nuIntS) = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), ((replayContext.compare(Comparison::greater, ((replayContext.sub(replayContext.div(nf, replayContext.literal(0x1.0000000000000p+1), 1857), replayContext.literal(0x1.0000000000000p+0), 1858))), (replayContext.literal(0x0.0p+0)), 1859) ? ((replayContext.sub(replayContext.div(nf, replayContext.literal(0x1.0000000000000p+1), 1860), replayContext.literal(0x1.0000000000000p+0), 1861))) : (replayContext.literal(0x0.0p+0)))), 1862));
    }
  }
  return 0;
}

int cs_bsim45_PAeffGeo(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int geo, int minSD, Scalar Weffcj, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar * Ps, Scalar * Pd, Scalar * As, Scalar * Ad) {
  Scalar T0;
  Scalar T1;
  Scalar T2;
  Scalar ADiso;
  Scalar ADsha;
  Scalar ADmer;
  Scalar ASiso;
  Scalar ASsha;
  Scalar ASmer;
  Scalar PDiso;
  Scalar PDsha;
  Scalar PDmer;
  Scalar PSiso;
  Scalar PSsha;
  Scalar PSmer;
  Scalar nuIntD = replayContext.literal(0x0.0p+0);
  Scalar nuEndD = replayContext.literal(0x0.0p+0);
  Scalar nuIntS = replayContext.literal(0x0.0p+0);
  Scalar nuEndS = replayContext.literal(0x0.0p+0);
  if ((geo < 9))   cs_bsim45_NumFingerDiff(replayContext, ckt, nf, minSD, (&nuIntD), (&nuEndD), (&nuIntS), (&nuEndS));
  (T0 = replayContext.add(DMCG, DMCI, 1863));
  (T1 = replayContext.add(DMCG, DMCG, 1864));
  (T2 = replayContext.add(DMDG, DMDG, 1865));
  (PSiso = (PDiso = replayContext.add(replayContext.add(T0, T0, 1866), Weffcj, 1867)));
  (PSsha = (PDsha = T1));
  (PSmer = (PDmer = T2));
  (ASiso = (ADiso = replayContext.mul(T0, Weffcj, 1868)));
  (ASsha = (ADsha = replayContext.mul(DMCG, Weffcj, 1869)));
  (ASmer = (ADmer = replayContext.mul(DMDG, Weffcj, 1870)));
  switch (geo) {
    case (0):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSiso, 1871), replayContext.mul(nuIntS, PSsha, 1872), 1873));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDiso, 1874), replayContext.mul(nuIntD, PDsha, 1875), 1876));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASiso, 1877), replayContext.mul(nuIntS, ASsha, 1878), 1879));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADiso, 1880), replayContext.mul(nuIntD, ADsha, 1881), 1882));
    break;
    case (1):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSiso, 1883), replayContext.mul(nuIntS, PSsha, 1884), 1885));
    ((*Pd) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1886)), PDsha, 1887));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASiso, 1888), replayContext.mul(nuIntS, ASsha, 1889), 1890));
    ((*Ad) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1891)), ADsha, 1892));
    break;
    case (2):
      ((*Ps) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1893)), PSsha, 1894));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDiso, 1895), replayContext.mul(nuIntD, PDsha, 1896), 1897));
    ((*As) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1898)), ASsha, 1899));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADiso, 1900), replayContext.mul(nuIntD, ADsha, 1901), 1902));
    break;
    case (3):
      ((*Ps) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1903)), PSsha, 1904));
    ((*Pd) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1905)), PDsha, 1906));
    ((*As) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1907)), ASsha, 1908));
    ((*Ad) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1909)), ADsha, 1910));
    break;
    case (4):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSiso, 1911), replayContext.mul(nuIntS, PSsha, 1912), 1913));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDmer, 1914), replayContext.mul(nuIntD, PDsha, 1915), 1916));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASiso, 1917), replayContext.mul(nuIntS, ASsha, 1918), 1919));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADmer, 1920), replayContext.mul(nuIntD, ADsha, 1921), 1922));
    break;
    case (5):
      ((*Ps) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1923)), PSsha, 1924));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDmer, 1925), replayContext.mul(nuIntD, PDsha, 1926), 1927));
    ((*As) = replayContext.mul((replayContext.add(nuEndS, nuIntS, 1928)), ASsha, 1929));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADmer, 1930), replayContext.mul(nuIntD, ADsha, 1931), 1932));
    break;
    case (6):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSmer, 1933), replayContext.mul(nuIntS, PSsha, 1934), 1935));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDiso, 1936), replayContext.mul(nuIntD, PDsha, 1937), 1938));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASmer, 1939), replayContext.mul(nuIntS, ASsha, 1940), 1941));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADiso, 1942), replayContext.mul(nuIntD, ADsha, 1943), 1944));
    break;
    case (7):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSmer, 1945), replayContext.mul(nuIntS, PSsha, 1946), 1947));
    ((*Pd) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1948)), PDsha, 1949));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASmer, 1950), replayContext.mul(nuIntS, ASsha, 1951), 1952));
    ((*Ad) = replayContext.mul((replayContext.add(nuEndD, nuIntD, 1953)), ADsha, 1954));
    break;
    case (8):
      ((*Ps) = replayContext.add(replayContext.mul(nuEndS, PSmer, 1955), replayContext.mul(nuIntS, PSsha, 1956), 1957));
    ((*Pd) = replayContext.add(replayContext.mul(nuEndD, PDmer, 1958), replayContext.mul(nuIntD, PDsha, 1959), 1960));
    ((*As) = replayContext.add(replayContext.mul(nuEndS, ASmer, 1961), replayContext.mul(nuIntS, ASsha, 1962), 1963));
    ((*Ad) = replayContext.add(replayContext.mul(nuEndD, ADmer, 1964), replayContext.mul(nuIntD, ADsha, 1965), 1966));
    break;
    case (9):
      ((*Ps) = replayContext.add(PSiso, replayContext.mul((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1967)), PSsha, 1968), 1969));
    ((*Pd) = replayContext.mul(nf, PDsha, 1970));
    ((*As) = replayContext.add(ASiso, replayContext.mul((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1971)), ASsha, 1972), 1973));
    ((*Ad) = replayContext.mul(nf, ADsha, 1974));
    break;
    case (10):
      ((*Ps) = replayContext.mul(nf, PSsha, 1975));
    ((*Pd) = replayContext.add(PDiso, replayContext.mul((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1976)), PDsha, 1977), 1978));
    ((*As) = replayContext.mul(nf, ASsha, 1979));
    ((*Ad) = replayContext.add(ADiso, replayContext.mul((replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+0), 1980)), ADsha, 1981), 1982));
    break;
    default:
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60145), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified GEO = %d not matched\n", geo);
  }
  return 0;
}

int cs_bsim45_RdseffGeo(Replay& replayContext, CKTcircuit * ckt, Scalar nf, int geo, int rgeo, int minSD, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, int Type, Scalar * Rtot) {
  Scalar Rint;
  Scalar Rend = replayContext.literal(0x0.0p+0);
  Scalar nuIntD = replayContext.literal(0x0.0p+0);
  Scalar nuEndD = replayContext.literal(0x0.0p+0);
  Scalar nuIntS = replayContext.literal(0x0.0p+0);
  Scalar nuEndS = replayContext.literal(0x0.0p+0);
  if ((geo < 9)) {
    cs_bsim45_NumFingerDiff(replayContext, ckt, nf, minSD, (&nuIntD), (&nuEndD), (&nuIntS), (&nuEndS));
    if ((Type == 1)) {
      if (replayContext.compare(Comparison::equal, nuIntS, replayContext.literal(0x0.0p+0), 1983))       (Rint = replayContext.literal(0x0.0p+0)); else       (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 1984), (replayContext.mul(Weffcj, nuIntS, 1985)), 1986));
    } else {
      if (replayContext.compare(Comparison::equal, nuIntD, replayContext.literal(0x0.0p+0), 1987))       (Rint = replayContext.literal(0x0.0p+0)); else       (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 1988), (replayContext.mul(Weffcj, nuIntD, 1989)), 1990));
    }
  }
  switch (geo) {
    case (0):
      if ((Type == 1))       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (1):
      if ((Type == 1))       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (2):
      if ((Type == 1))       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (3):
      if ((Type == 1))       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (4):
      if ((Type == 1))       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       (Rend = replayContext.div(replayContext.mul(Rsh, DMDG, 1991), Weffcj, 1992));
    break;
    case (5):
      if ((Type == 1))       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndS, rgeo, 1, (&Rend)); else       (Rend = replayContext.div(replayContext.mul(Rsh, DMDG, 1993), (replayContext.mul(Weffcj, nuEndD, 1994)), 1995));
    break;
    case (6):
      if ((Type == 1))       (Rend = replayContext.div(replayContext.mul(Rsh, DMDG, 1996), Weffcj, 1997)); else       cs_bsim45_RdsEndIso(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (7):
      if ((Type == 1))       (Rend = replayContext.div(replayContext.mul(Rsh, DMDG, 1998), (replayContext.mul(Weffcj, nuEndS, 1999)), 2000)); else       cs_bsim45_RdsEndSha(replayContext, ckt, Weffcj, Rsh, DMCG, DMCI, DMDG, nuEndD, rgeo, 0, (&Rend));
    break;
    case (8):
      (Rend = replayContext.div(replayContext.mul(Rsh, DMDG, 2001), Weffcj, 2002));
    break;
    case (9):
      if ((Type == 1)) {
        (Rend = replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Rsh, 2003), DMCG, 2004), Weffcj, 2005));
        if (replayContext.compare(Comparison::equal, nf, replayContext.literal(0x1.0000000000000p+1), 2006))         (Rint = replayContext.literal(0x0.0p+0)); else         (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 2007), (replayContext.mul(Weffcj, (replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+1), 2008)), 2009)), 2010));
      } else {
        (Rend = replayContext.literal(0x0.0p+0));
        (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 2011), (replayContext.mul(Weffcj, nf, 2012)), 2013));
      }
    break;
    case (10):
      if ((Type == 1)) {
        (Rend = replayContext.literal(0x0.0p+0));
        (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 2014), (replayContext.mul(Weffcj, nf, 2015)), 2016));
      } else {
        (Rend = replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Rsh, 2017), DMCG, 2018), Weffcj, 2019));
        ;
        if (replayContext.compare(Comparison::equal, nf, replayContext.literal(0x1.0000000000000p+1), 2020))         (Rint = replayContext.literal(0x0.0p+0)); else         (Rint = replayContext.div(replayContext.mul(Rsh, DMCG, 2021), (replayContext.mul(Weffcj, (replayContext.sub(nf, replayContext.literal(0x1.0000000000000p+1), 2022)), 2023)), 2024));
      }
    break;
    default:
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60254), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified GEO = %d not matched\n", geo);
  }
  if (replayContext.compare(Comparison::lessEqual, Rint, replayContext.literal(0x0.0p+0), 2025))   ((*Rtot) = Rend); else   if (replayContext.compare(Comparison::lessEqual, Rend, replayContext.literal(0x0.0p+0), 2026))   ((*Rtot) = Rint); else   ((*Rtot) = replayContext.div(replayContext.mul(Rint, Rend, 2027), (replayContext.add(Rint, Rend, 2028)), 2029));
  if (replayContext.compare(Comparison::equal, (*Rtot), replayContext.literal(0x0.0p+0), 2030))   cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60264), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Zero resistance returned from RdseffGeo\n");
  return 0;
}

int cs_bsim45_RdsEndIso(Replay& replayContext, CKTcircuit * ckt, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar nuEnd, int rgeo, int Type, Scalar * Rend) {
  if ((Type == 1)) {
    switch (rgeo) {
      case (1):
        case (2):
          case (5):
            if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2031))             ((*Rend) = replayContext.literal(0x0.0p+0)); else             ((*Rend) = replayContext.div(replayContext.mul(Rsh, DMCG, 2032), (replayContext.mul(Weffcj, nuEnd, 2033)), 2034));
      break;
      case (3):
        case (4):
          case (6):
            if (replayContext.compare(Comparison::equal, (replayContext.add(DMCG, DMCI, 2035)), replayContext.literal(0x0.0p+0), 2036))             cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60289), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "(DMCG + DMCI) can not be equal to zero\n");
      if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2037))       ((*Rend) = replayContext.literal(0x0.0p+0)); else       ((*Rend) = replayContext.div(replayContext.mul(Rsh, Weffcj, 2038), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), nuEnd, 2039), (replayContext.add(DMCG, DMCI, 2040)), 2041)), 2042));
      break;
      default:
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60296), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified RGEO = %d not matched\n", rgeo);
    }
  } else {
    switch (rgeo) {
      case (1):
        case (3):
          case (7):
            if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2043))             ((*Rend) = replayContext.literal(0x0.0p+0)); else             ((*Rend) = replayContext.div(replayContext.mul(Rsh, DMCG, 2044), (replayContext.mul(Weffcj, nuEnd, 2045)), 2046));
      break;
      case (2):
        case (4):
          case (8):
            if (replayContext.compare(Comparison::equal, (replayContext.add(DMCG, DMCI, 2047)), replayContext.literal(0x0.0p+0), 2048))             cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60313), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "(DMCG + DMCI) can not be equal to zero\n");
      if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2049))       ((*Rend) = replayContext.literal(0x0.0p+0)); else       ((*Rend) = replayContext.div(replayContext.mul(Rsh, Weffcj, 2050), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), nuEnd, 2051), (replayContext.add(DMCG, DMCI, 2052)), 2053)), 2054));
      break;
      default:
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60320), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified RGEO = %d not matched\n", rgeo);
    }
  }
  return 0;
}

int cs_bsim45_RdsEndSha(Replay& replayContext, CKTcircuit * ckt, Scalar Weffcj, Scalar Rsh, Scalar DMCG, Scalar DMCI, Scalar DMDG, Scalar nuEnd, int rgeo, int Type, Scalar * Rend) {
  if ((Type == 1)) {
    switch (rgeo) {
      case (1):
        case (2):
          case (5):
            if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2055))             ((*Rend) = replayContext.literal(0x0.0p+0)); else             ((*Rend) = replayContext.div(replayContext.mul(Rsh, DMCG, 2056), (replayContext.mul(Weffcj, nuEnd, 2057)), 2058));
      break;
      case (3):
        case (4):
          case (6):
            if (replayContext.compare(Comparison::equal, DMCG, replayContext.literal(0x0.0p+0), 2059))             cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60347), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "DMCG can not be equal to zero\n");
      if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2060))       ((*Rend) = replayContext.literal(0x0.0p+0)); else       ((*Rend) = replayContext.div(replayContext.mul(Rsh, Weffcj, 2061), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), nuEnd, 2062), DMCG, 2063)), 2064));
      break;
      default:
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60354), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified RGEO = %d not matched\n", rgeo);
    }
  } else {
    switch (rgeo) {
      case (1):
        case (3):
          case (7):
            if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2065))             ((*Rend) = replayContext.literal(0x0.0p+0)); else             ((*Rend) = replayContext.div(replayContext.mul(Rsh, DMCG, 2066), (replayContext.mul(Weffcj, nuEnd, 2067)), 2068));
      break;
      case (2):
        case (4):
          case (8):
            if (replayContext.compare(Comparison::equal, DMCG, replayContext.literal(0x0.0p+0), 2069))             cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60371), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "DMCG can not be equal to zero\n");
      if (replayContext.compare(Comparison::equal, nuEnd, replayContext.literal(0x0.0p+0), 2070))       ((*Rend) = replayContext.literal(0x0.0p+0)); else       ((*Rend) = replayContext.div(replayContext.mul(Rsh, Weffcj, 2071), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), nuEnd, 2072), DMCG, 2073)), 2074));
      break;
      default:
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(60378), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Specified RGEO = %d not matched\n", rgeo);
    }
  }
  return 0;
}

int cs_bsim45_checkModel(Replay& replayContext, BSIM4model * model, BSIM4instance * here, CKTcircuit * ckt) {
  struct bsim4SizeDependParam * pParam;
  int Fatal_Flag = 0;
{
    (pParam = (here)->pParam);
    ;
    ;
    ;
    ;
    ;
    ;
    ;
    ;
    if ((strcmp(replayContext, (model)->BSIM4version, "4.5.0") != 0)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50047), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: This model is BSIM4.5.0; you specified a wrong version number.\n");
      ;
    }
    ;
    ;
    if (((((here)->BSIM4rgateMod == 2)) || (((here)->BSIM4rgateMod == 3)))) {
      if (((((here)->BSIM4trnqsMod == 1)) || (((here)->BSIM4acnqsMod == 1)))) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50055), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: You've selected both Rg and charge deficit NQS; select one only.\n");
        ;
      }
    }
    if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4toxe, replayContext.literal(0x0.0p+0), 2075)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50061), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 105, (model)->BSIM4toxe, "Fatal: Toxe = %g is not positive.\n", (model)->BSIM4toxe);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4toxp, replayContext.literal(0x0.0p+0), 2076)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50067), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 230, (model)->BSIM4toxp, "Fatal: Toxp = %g is not positive.\n", (model)->BSIM4toxp);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4toxm, replayContext.literal(0x0.0p+0), 2077)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50074), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 201, (model)->BSIM4toxm, "Fatal: Toxm = %g is not positive.\n", (model)->BSIM4toxm);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4toxref, replayContext.literal(0x0.0p+0), 2078)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50081), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 272, (model)->BSIM4toxref, "Fatal: Toxref = %g is not positive.\n", (model)->BSIM4toxref);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4lpe0, replayContext.sub(replayContext.literal(0), (pParam)->BSIM4leff, 2079), 2080)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50088), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 137, (pParam)->BSIM4lpe0, "Fatal: Lpe0 = %g is less than -Leff.\n", (pParam)->BSIM4lpe0);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::greater, (model)->BSIM4lintnoi, replayContext.div((pParam)->BSIM4leff, replayContext.scalar(2), 2081), 2082)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50095), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 289, (model)->BSIM4lintnoi, "Fatal: Lintnoi = %g is too large - Leff for noise is negative.\n", (model)->BSIM4lintnoi);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4lpeb, replayContext.sub(replayContext.literal(0), (pParam)->BSIM4leff, 2083), 2084)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50102), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 246, (pParam)->BSIM4lpeb, "Fatal: Lpeb = %g is less than -Leff.\n", (pParam)->BSIM4lpeb);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4ndep, replayContext.literal(0x0.0p+0), 2085)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50109), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 118, (pParam)->BSIM4ndep, "Fatal: Ndep = %g is not positive.\n", (pParam)->BSIM4ndep);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4phi, replayContext.literal(0x0.0p+0), 2086)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50116), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: Phi = %g is not positive. Please check Phin and Ndep\n", (pParam)->BSIM4phi);
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50118), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 250, (pParam)->BSIM4phin, "     Phin = %g  Ndep = %g \n", (pParam)->BSIM4phin, (pParam)->BSIM4ndep);
      ;
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4nsub, replayContext.literal(0x0.0p+0), 2087)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50127), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 117, (pParam)->BSIM4nsub, "Fatal: Nsub = %g is not positive.\n", (pParam)->BSIM4nsub);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4ngate, replayContext.literal(0x0.0p+0), 2088)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50134), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 120, (pParam)->BSIM4ngate, "Fatal: Ngate = %g is not positive.\n", (pParam)->BSIM4ngate);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::greater, (pParam)->BSIM4ngate, replayContext.literal(0x1.08b2a2c280291p+83), 2089)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50141), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 120, (pParam)->BSIM4ngate, "Fatal: Ngate = %g is too high.\n", (pParam)->BSIM4ngate);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4xj, replayContext.literal(0x0.0p+0), 2090)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50148), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 110, (pParam)->BSIM4xj, "Fatal: Xj = %g is not positive.\n", (pParam)->BSIM4xj);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4dvt1, replayContext.literal(0x0.0p+0), 2091)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50155), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 139, (pParam)->BSIM4dvt1, "Fatal: Dvt1 = %g is negative.\n", (pParam)->BSIM4dvt1);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4dvt1w, replayContext.literal(0x0.0p+0), 2092)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50162), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 142, (pParam)->BSIM4dvt1w, "Fatal: Dvt1w = %g is negative.\n", (pParam)->BSIM4dvt1w);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::equal, (pParam)->BSIM4w0, replayContext.sub(replayContext.literal(0), (pParam)->BSIM4weff, 2093), 2094)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50169), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: (W0 + Weff) = 0 causing divided-by-zero.\n");
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4dsub, replayContext.literal(0x0.0p+0), 2095)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50175), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 145, (pParam)->BSIM4dsub, "Fatal: Dsub = %g is negative.\n", (pParam)->BSIM4dsub);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::equal, (pParam)->BSIM4b1, replayContext.sub(replayContext.literal(0), (pParam)->BSIM4weff, 2096), 2097)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50180), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: (B1 + Weff) = 0 causing divided-by-zero.\n");
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (here)->BSIM4u0temp, replayContext.literal(0x0.0p+0), 2098)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50185), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: u0 at current temperature = %g is not positive.\n", (here)->BSIM4u0temp);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4delta, replayContext.literal(0x0.0p+0), 2099)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50192), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 156, (pParam)->BSIM4delta, "Fatal: Delta = %g is less than zero.\n", (pParam)->BSIM4delta);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (here)->BSIM4vsattemp, replayContext.literal(0x0.0p+0), 2100)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50199), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: Vsat at current temperature = %g is not positive.\n", (here)->BSIM4vsattemp);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4pclm, replayContext.literal(0x0.0p+0), 2101)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50206), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 163, (pParam)->BSIM4pclm, "Fatal: Pclm = %g is not positive.\n", (pParam)->BSIM4pclm);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4drout, replayContext.literal(0x0.0p+0), 2102)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50212), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 144, (pParam)->BSIM4drout, "Fatal: Drout = %g is negative.\n", (pParam)->BSIM4drout);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 2103)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50218), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 0, 19, (here)->BSIM4nf, "Fatal: Number of finger = %g is smaller than one.\n", (here)->BSIM4nf);
      ;
      (Fatal_Flag = 1);
    }
    if ((((replayContext.compare(Comparison::greater, (here)->BSIM4sa, replayContext.literal(0x0.0p+0), 2104)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sb, replayContext.literal(0x0.0p+0), 2105))) && (((replayContext.compare(Comparison::equal, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 2106)) || (((replayContext.compare(Comparison::greater, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 2107)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sd, replayContext.literal(0x0.0p+0), 2108)))))))) {
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4saref, replayContext.literal(0x0.0p+0), 2109)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50226), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 795, (model)->BSIM4saref, "Fatal: SAref = %g is not positive.\n", (model)->BSIM4saref);
        ;
        (Fatal_Flag = 1);
      }
      if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4sbref, replayContext.literal(0x0.0p+0), 2110)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50231), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 796, (model)->BSIM4sbref, "Fatal: SBref = %g is not positive.\n", (model)->BSIM4sbref);
        ;
        (Fatal_Flag = 1);
      }
    }
    if (replayContext.compare(Comparison::lessEqual, (replayContext.add((here)->BSIM4l, (model)->BSIM4xl, 2111)), (model)->BSIM4xgl, 2112)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50238), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: The parameter xgl must be smaller than Ldrawn+XL.\n");
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (here)->BSIM4ngcon, replayContext.literal(0x1.0000000000000p+0), 2113)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50243), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), (-1), 0, replayContext.literal(0x0.0p+0), "Fatal: The parameter ngcon cannot be smaller than one.\n");
      ;
      (Fatal_Flag = 1);
    }
    if (((replayContext.compare(Comparison::notEqual, (here)->BSIM4ngcon, replayContext.literal(0x1.0000000000000p+0), 2114)) && (replayContext.compare(Comparison::notEqual, (here)->BSIM4ngcon, replayContext.literal(0x1.0000000000000p+1), 2115)))) {
      ((here)->BSIM4ngcon = replayContext.literal(0x1.0000000000000p+0));
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50249), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Ngcon must be equal to one or two; reset to 1.0.\n");
      ;
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4gbmin, replayContext.literal(0x1.79ca10c924223p-67), 2116)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50254), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 209, (model)->BSIM4gbmin, "Warning: Gbmin = %g is too small.\n", (model)->BSIM4gbmin);
      ;
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4fprout, replayContext.literal(0x0.0p+0), 2117)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50261), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 245, (pParam)->BSIM4fprout, "Fatal: fprout = %g is negative.\n", (pParam)->BSIM4fprout);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4pdits, replayContext.literal(0x0.0p+0), 2118)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50267), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 239, (pParam)->BSIM4pdits, "Fatal: pdits = %g is negative.\n", (pParam)->BSIM4pdits);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4pditsl, replayContext.literal(0x0.0p+0), 2119)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50273), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 241, (model)->BSIM4pditsl, "Fatal: pditsl = %g is negative.\n", (model)->BSIM4pditsl);
      ;
      (Fatal_Flag = 1);
    }
    if ((model)->BSIM4igbMod) {
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4nigbinv, replayContext.literal(0x0.0p+0), 2120)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50282), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 270, (pParam)->BSIM4nigbinv, "Fatal: nigbinv = %g is non-positive.\n", (pParam)->BSIM4nigbinv);
        ;
        (Fatal_Flag = 1);
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4nigbacc, replayContext.literal(0x0.0p+0), 2121)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50288), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 269, (pParam)->BSIM4nigbacc, "Fatal: nigbacc = %g is non-positive.\n", (pParam)->BSIM4nigbacc);
        ;
        (Fatal_Flag = 1);
      }
    }
    if ((model)->BSIM4igcMod) {
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4nigc, replayContext.literal(0x0.0p+0), 2122)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50296), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 268, (pParam)->BSIM4nigc, "Fatal: nigc = %g is non-positive.\n", (pParam)->BSIM4nigc);
        ;
        (Fatal_Flag = 1);
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4poxedge, replayContext.literal(0x0.0p+0), 2123)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50302), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 275, (pParam)->BSIM4poxedge, "Fatal: poxedge = %g is non-positive.\n", (pParam)->BSIM4poxedge);
        ;
        (Fatal_Flag = 1);
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4pigcd, replayContext.literal(0x0.0p+0), 2124)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50308), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 274, (pParam)->BSIM4pigcd, "Fatal: pigcd = %g is non-positive.\n", (pParam)->BSIM4pigcd);
        ;
        (Fatal_Flag = 1);
      }
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4clc, replayContext.literal(0x0.0p+0), 2125)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50317), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 190, (pParam)->BSIM4clc, "Fatal: Clc = %g is negative.\n", (pParam)->BSIM4clc);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4ckappas, replayContext.literal(0x1.47ae147ae147bp-6), 2126)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50324), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 188, (pParam)->BSIM4ckappas, "Warning: ckappas = %g is too small. Set to 0.02\n", (pParam)->BSIM4ckappas);
      ;
      ((pParam)->BSIM4ckappas = replayContext.literal(0x1.47ae147ae147bp-6));
    }
    if (replayContext.compare(Comparison::less, (pParam)->BSIM4ckappad, replayContext.literal(0x1.47ae147ae147bp-6), 2127)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50330), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 257, (pParam)->BSIM4ckappad, "Warning: ckappad = %g is too small. Set to 0.02\n", (pParam)->BSIM4ckappad);
      ;
      ((pParam)->BSIM4ckappad = replayContext.literal(0x1.47ae147ae147bp-6));
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtss, replayContext.literal(0x0.0p+0), 2128)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50337), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 918, (model)->BSIM4vtss, "Fatal: Vtss = %g is negative.\n", (model)->BSIM4vtss);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtsd, replayContext.literal(0x0.0p+0), 2129)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50344), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 919, (model)->BSIM4vtsd, "Fatal: Vtsd = %g is negative.\n", (model)->BSIM4vtsd);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtssws, replayContext.literal(0x0.0p+0), 2130)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50351), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 920, (model)->BSIM4vtssws, "Fatal: Vtssws = %g is negative.\n", (model)->BSIM4vtssws);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtsswd, replayContext.literal(0x0.0p+0), 2131)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50358), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 921, (model)->BSIM4vtsswd, "Fatal: Vtsswd = %g is negative.\n", (model)->BSIM4vtsswd);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtsswgs, replayContext.literal(0x0.0p+0), 2132)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50365), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 922, (model)->BSIM4vtsswgs, "Fatal: Vtsswgs = %g is negative.\n", (model)->BSIM4vtsswgs);
      ;
      (Fatal_Flag = 1);
    }
    if (replayContext.compare(Comparison::less, (model)->BSIM4vtsswgd, replayContext.literal(0x0.0p+0), 2133)) {
      cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50372), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_FATAL), 1, 923, (model)->BSIM4vtsswgd, "Fatal: Vtsswgd = %g is negative.\n", (model)->BSIM4vtsswgd);
      ;
      (Fatal_Flag = 1);
    }
    if (((model)->BSIM4paramChk == 1)) {
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4leff, replayContext.literal(0x1.12e0be826d695p-30), 2134)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50384), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Leff = %g <= 1.0e-9. Recommended Leff >= 1e-8 \n", (pParam)->BSIM4leff);
        ;
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4leffCV, replayContext.literal(0x1.12e0be826d695p-30), 2135)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50391), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Leff for CV = %g <= 1.0e-9. Recommended LeffCV >=1e-8 \n", (pParam)->BSIM4leffCV);
        ;
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4weff, replayContext.literal(0x1.12e0be826d695p-30), 2136)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50398), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Weff = %g <= 1.0e-9. Recommended Weff >=1e-7 \n", (pParam)->BSIM4weff);
        ;
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4weffCV, replayContext.literal(0x1.12e0be826d695p-30), 2137)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50405), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Weff for CV = %g <= 1.0e-9. Recommended WeffCV >= 1e-7 \n", (pParam)->BSIM4weffCV);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4toxe, replayContext.literal(0x1.b7cdfd9d7bdbbp-34), 2138)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50413), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 105, (model)->BSIM4toxe, "Warning: Toxe = %g is less than 1A. Recommended Toxe >= 5A\n", (model)->BSIM4toxe);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4toxp, replayContext.literal(0x1.b7cdfd9d7bdbbp-34), 2139)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50418), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 230, (model)->BSIM4toxp, "Warning: Toxp = %g is less than 1A. Recommended Toxp >= 5A\n", (model)->BSIM4toxp);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4toxm, replayContext.literal(0x1.b7cdfd9d7bdbbp-34), 2140)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50423), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 201, (model)->BSIM4toxm, "Warning: Toxm = %g is less than 1A. Recommended Toxm >= 5A\n", (model)->BSIM4toxm);
        ;
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4ndep, replayContext.literal(0x1.d1a94a2000000p+39), 2141)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50429), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 118, (pParam)->BSIM4ndep, "Warning: Ndep = %g may be too small.\n", (pParam)->BSIM4ndep);
        ;
      } else       if (replayContext.compare(Comparison::greaterEqual, (pParam)->BSIM4ndep, replayContext.literal(0x1.b1ae4d6e2ef50p+69), 2142)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50435), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 118, (pParam)->BSIM4ndep, "Warning: Ndep = %g may be too large.\n", (pParam)->BSIM4ndep);
        ;
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4nsub, replayContext.literal(0x1.6bcc41e900000p+46), 2143)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50442), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 117, (pParam)->BSIM4nsub, "Warning: Nsub = %g may be too small.\n", (pParam)->BSIM4nsub);
        ;
      } else       if (replayContext.compare(Comparison::greaterEqual, (pParam)->BSIM4nsub, replayContext.literal(0x1.b1ae4d6e2ef50p+69), 2144)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50448), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 117, (pParam)->BSIM4nsub, "Warning: Nsub = %g may be too large.\n", (pParam)->BSIM4nsub);
        ;
      }
      if (((replayContext.compare(Comparison::greater, (pParam)->BSIM4ngate, replayContext.literal(0x0.0p+0), 2145)) && (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4ngate, replayContext.literal(0x1.bc16d674ec800p+59), 2146)))) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50456), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 120, (pParam)->BSIM4ngate, "Warning: Ngate = %g is less than 1.E18cm^-3.\n", (pParam)->BSIM4ngate);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4dvt0, replayContext.literal(0x0.0p+0), 2147)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50463), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 138, (pParam)->BSIM4dvt0, "Warning: Dvt0 = %g is negative.\n", (pParam)->BSIM4dvt0);
        ;
      }
      if (replayContext.compare(Comparison::greater, replayContext.abs(replayContext.div(replayContext.literal(0x1.5798ee2308c3ap-27), (replayContext.add((pParam)->BSIM4w0, (pParam)->BSIM4weff, 2148)), 2149), 2150), replayContext.literal(0x1.4000000000000p+3), 2151)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50469), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: (W0 + Weff) may be too small.\n");
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4nfactor, replayContext.literal(0x0.0p+0), 2152)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50475), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 109, (pParam)->BSIM4nfactor, "Warning: Nfactor = %g is negative.\n", (pParam)->BSIM4nfactor);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4cdsc, replayContext.literal(0x0.0p+0), 2153)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50480), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 106, (pParam)->BSIM4cdsc, "Warning: Cdsc = %g is negative.\n", (pParam)->BSIM4cdsc);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4cdscd, replayContext.literal(0x0.0p+0), 2154)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50485), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 181, (pParam)->BSIM4cdscd, "Warning: Cdscd = %g is negative.\n", (pParam)->BSIM4cdscd);
        ;
      }
      if (replayContext.compare(Comparison::less, (here)->BSIM4eta0, replayContext.literal(0x0.0p+0), 2155)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50491), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Eta0 = %g is negative.\n", (here)->BSIM4eta0);
        ;
      }
      if (replayContext.compare(Comparison::greater, replayContext.abs(replayContext.div(replayContext.literal(0x1.5798ee2308c3ap-27), (replayContext.add((pParam)->BSIM4b1, (pParam)->BSIM4weff, 2156)), 2157), 2158), replayContext.literal(0x1.4000000000000p+3), 2159)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50498), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: (B1 + Weff) may be too small.\n");
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4a2, replayContext.literal(0x1.47ae147ae147bp-7), 2160)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50505), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 115, (pParam)->BSIM4a2, "Warning: A2 = %g is too small. Set to 0.01.\n", (pParam)->BSIM4a2);
        ;
        ((pParam)->BSIM4a2 = replayContext.literal(0x1.47ae147ae147bp-7));
      } else       if (replayContext.compare(Comparison::greater, (pParam)->BSIM4a2, replayContext.literal(0x1.0000000000000p+0), 2161)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50511), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 115, (pParam)->BSIM4a2, "Warning: A2 = %g is larger than 1. A2 is set to 1 and A1 is set to 0.\n", (pParam)->BSIM4a2);
        ;
        ((pParam)->BSIM4a2 = replayContext.literal(0x1.0000000000000p+0));
        ((pParam)->BSIM4a1 = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4prwg, replayContext.literal(0x0.0p+0), 2162)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50520), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 179, (pParam)->BSIM4prwg, "Warning: Prwg = %g is negative. Set to zero.\n", (pParam)->BSIM4prwg);
        ;
        ((pParam)->BSIM4prwg = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4rdsw, replayContext.literal(0x0.0p+0), 2163)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50528), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 157, (pParam)->BSIM4rdsw, "Warning: Rdsw = %g is negative. Set to zero.\n", (pParam)->BSIM4rdsw);
        ;
        ((pParam)->BSIM4rdsw = replayContext.literal(0x0.0p+0));
        ((pParam)->BSIM4rds0 = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4rds0, replayContext.literal(0x0.0p+0), 2164)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50537), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Rds at current temperature = %g is negative. Set to zero.\n", (pParam)->BSIM4rds0);
        ;
        ((pParam)->BSIM4rds0 = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4rdswmin, replayContext.literal(0x0.0p+0), 2165)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50545), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 251, (pParam)->BSIM4rdswmin, "Warning: Rdswmin at current temperature = %g is negative. Set to zero.\n", (pParam)->BSIM4rdswmin);
        ;
        ((pParam)->BSIM4rdswmin = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4pscbe2, replayContext.literal(0x0.0p+0), 2166)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50553), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 167, (pParam)->BSIM4pscbe2, "Warning: Pscbe2 = %g is not positive.\n", (pParam)->BSIM4pscbe2);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4vsattemp, replayContext.literal(0x1.f400000000000p+9), 2167)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50559), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Vsat at current temperature = %g may be too small.\n", (pParam)->BSIM4vsattemp);
        ;
      }
      if ((static_cast<int>(((model)->BSIM4lambdaGiven)) && (replayContext.compare(Comparison::greater, (pParam)->BSIM4lambda, replayContext.literal(0x0.0p+0), 2168)))) {
        if (replayContext.compare(Comparison::greater, (pParam)->BSIM4lambda, replayContext.literal(0x1.12e0be826d695p-30), 2169)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50566), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 282, (pParam)->BSIM4lambda, "Warning: Lambda = %g may be too large.\n", (pParam)->BSIM4lambda);
          ;
        }
      }
      if ((static_cast<int>(((model)->BSIM4vtlGiven)) && (replayContext.compare(Comparison::greater, (pParam)->BSIM4vtl, replayContext.literal(0x0.0p+0), 2170)))) {
        if (replayContext.compare(Comparison::less, (pParam)->BSIM4vtl, replayContext.literal(0x1.d4c0000000000p+15), 2171)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50574), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 283, (pParam)->BSIM4vtl, "Warning: Thermal velocity vtl = %g may be too small.\n", (pParam)->BSIM4vtl);
          ;
        }
        if (replayContext.compare(Comparison::less, (pParam)->BSIM4xn, replayContext.literal(0x1.8000000000000p+1), 2172)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50579), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 285, (pParam)->BSIM4xn, "Warning: back scattering coeff xn = %g is too small.\n", (pParam)->BSIM4xn);
          ;
          ((pParam)->BSIM4xn = replayContext.literal(0x1.8000000000000p+1));
        }
        if (replayContext.compare(Comparison::less, (model)->BSIM4lc, replayContext.literal(0x0.0p+0), 2173)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50585), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 284, (model)->BSIM4lc, "Warning: back scattering coeff lc = %g is too small.\n", (model)->BSIM4lc);
          ;
          ((pParam)->BSIM4lc = replayContext.literal(0x0.0p+0));
        }
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4pdibl1, replayContext.literal(0x0.0p+0), 2174)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50592), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 164, (pParam)->BSIM4pdibl1, "Warning: Pdibl1 = %g is negative.\n", (pParam)->BSIM4pdibl1);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4pdibl2, replayContext.literal(0x0.0p+0), 2175)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50597), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 165, (pParam)->BSIM4pdibl2, "Warning: Pdibl2 = %g is negative.\n", (pParam)->BSIM4pdibl2);
        ;
      }
      if ((((replayContext.compare(Comparison::greater, (here)->BSIM4sa, replayContext.literal(0x0.0p+0), 2176)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sb, replayContext.literal(0x0.0p+0), 2177))) && (((replayContext.compare(Comparison::equal, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 2178)) || (((replayContext.compare(Comparison::greater, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 2179)) && (replayContext.compare(Comparison::greater, (here)->BSIM4sd, replayContext.literal(0x0.0p+0), 2180)))))))) {
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4lodk2, replayContext.literal(0x0.0p+0), 2181)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50606), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 813, (model)->BSIM4lodk2, "Warning: LODK2 = %g is not positive.\n", (model)->BSIM4lodk2);
          ;
        }
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4lodeta0, replayContext.literal(0x0.0p+0), 2182)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50610), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 815, (model)->BSIM4lodeta0, "Warning: LODETA0 = %g is not positive.\n", (model)->BSIM4lodeta0);
          ;
        }
      }
      if (((here)->BSIM4rgateMod == 1)) {
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4rshg, replayContext.literal(0x0.0p+0), 2183))         ;
      } else       if (((here)->BSIM4rgateMod == 2)) {
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4rshg, replayContext.literal(0x0.0p+0), 2184))         ; else         if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4xrcrg1, replayContext.literal(0x0.0p+0), 2185))         ;
      }
      if (((here)->BSIM4rgateMod == 3)) {
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4rshg, replayContext.literal(0x0.0p+0), 2186))         ; else         if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4xrcrg1, replayContext.literal(0x0.0p+0), 2187))         ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4noff, replayContext.literal(0x1.999999999999ap-4), 2188)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50635), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 197, (pParam)->BSIM4noff, "Warning: Noff = %g is too small.\n", (pParam)->BSIM4noff);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4voffcv, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 2189), 2190)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50641), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 208, (pParam)->BSIM4voffcv, "Warning: Voffcv = %g is too small.\n", (pParam)->BSIM4voffcv);
        ;
      }
      if (replayContext.compare(Comparison::less, (pParam)->BSIM4moin, replayContext.literal(0x1.4000000000000p+2), 2191)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50647), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 196, (pParam)->BSIM4moin, "Warning: Moin = %g is too small.\n", (pParam)->BSIM4moin);
        ;
      }
      if (replayContext.compare(Comparison::greater, (pParam)->BSIM4moin, replayContext.literal(0x1.9000000000000p+4), 2192)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50652), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 196, (pParam)->BSIM4moin, "Warning: Moin = %g is too large.\n", (pParam)->BSIM4moin);
        ;
      }
      if (((model)->BSIM4capMod == 2)) {
        if (replayContext.compare(Comparison::less, (pParam)->BSIM4acde, replayContext.literal(0x1.999999999999ap-4), 2193)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50658), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 195, (pParam)->BSIM4acde, "Warning:  Acde = %g is too small.\n", (pParam)->BSIM4acde);
          ;
        }
        if (replayContext.compare(Comparison::greater, (pParam)->BSIM4acde, replayContext.literal(0x1.999999999999ap+0), 2194)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50663), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 195, (pParam)->BSIM4acde, "Warning:  Acde = %g is too large.\n", (pParam)->BSIM4acde);
          ;
        }
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4cgdo, replayContext.literal(0x0.0p+0), 2195)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50671), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 833, (model)->BSIM4cgdo, "Warning: cgdo = %g is negative. Set to zero.\n", (model)->BSIM4cgdo);
        ;
        ((model)->BSIM4cgdo = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4cgso, replayContext.literal(0x0.0p+0), 2196)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50676), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 832, (model)->BSIM4cgso, "Warning: cgso = %g is negative. Set to zero.\n", (model)->BSIM4cgso);
        ;
        ((model)->BSIM4cgso = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4cgbo, replayContext.literal(0x0.0p+0), 2197)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50681), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 834, (model)->BSIM4cgbo, "Warning: cgbo = %g is negative. Set to zero.\n", (model)->BSIM4cgbo);
        ;
        ((model)->BSIM4cgbo = replayContext.literal(0x0.0p+0));
      }
      if (((model)->BSIM4tnoiMod == 1)) {
        if (replayContext.compare(Comparison::less, (model)->BSIM4tnoia, replayContext.literal(0x0.0p+0), 2198)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50687), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 242, (model)->BSIM4tnoia, "Warning: tnoia = %g is negative. Set to zero.\n", (model)->BSIM4tnoia);
          ;
          ((model)->BSIM4tnoia = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (model)->BSIM4tnoib, replayContext.literal(0x0.0p+0), 2199)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50692), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 243, (model)->BSIM4tnoib, "Warning: tnoib = %g is negative. Set to zero.\n", (model)->BSIM4tnoib);
          ;
          ((model)->BSIM4tnoib = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (model)->BSIM4rnoia, replayContext.literal(0x0.0p+0), 2200)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50698), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 286, (model)->BSIM4rnoia, "Warning: rnoia = %g is negative. Set to zero.\n", (model)->BSIM4rnoia);
          ;
          ((model)->BSIM4rnoia = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (model)->BSIM4rnoib, replayContext.literal(0x0.0p+0), 2201)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50703), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 287, (model)->BSIM4rnoib, "Warning: rnoib = %g is negative. Set to zero.\n", (model)->BSIM4rnoib);
          ;
          ((model)->BSIM4rnoib = replayContext.literal(0x0.0p+0));
        }
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4SjctEmissionCoeff, replayContext.literal(0x0.0p+0), 2202)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50710), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 873, (model)->BSIM4SjctEmissionCoeff, "Warning: Njs = %g is negative.\n", (model)->BSIM4SjctEmissionCoeff);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4DjctEmissionCoeff, replayContext.literal(0x0.0p+0), 2203)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50716), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 893, (model)->BSIM4DjctEmissionCoeff, "Warning: Njd = %g is negative.\n", (model)->BSIM4DjctEmissionCoeff);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4njtstemp, replayContext.literal(0x0.0p+0), 2204)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50722), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Njts = %g is negative at temperature = %g.\n", (model)->BSIM4njtstemp, (ckt)->CKTtemp);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4njtsswtemp, replayContext.literal(0x0.0p+0), 2205)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50728), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Njtssw = %g is negative at temperature = %g.\n", (model)->BSIM4njtsswtemp, (ckt)->CKTtemp);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4njtsswgtemp, replayContext.literal(0x0.0p+0), 2206)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50734), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), (-1), 0, replayContext.literal(0x0.0p+0), "Warning: Njtsswg = %g is negative at temperature = %g.\n", (model)->BSIM4njtsswgtemp, (ckt)->CKTtemp);
        ;
      }
      if (replayContext.compare(Comparison::less, (model)->BSIM4ntnoi, replayContext.literal(0x0.0p+0), 2207)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50740), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 244, (model)->BSIM4ntnoi, "Warning: ntnoi = %g is negative. Set to zero.\n", (model)->BSIM4ntnoi);
        ;
        ((model)->BSIM4ntnoi = replayContext.literal(0x0.0p+0));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4SbulkJctBotGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2208)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50747), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 839, (model)->BSIM4SbulkJctBotGradingCoeff, "Warning: MJS = %g is too big. Set to 0.99.\n", (model)->BSIM4SbulkJctBotGradingCoeff);
        ;
        ((model)->BSIM4SbulkJctBotGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4SbulkJctSideGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2209)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50752), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 841, (model)->BSIM4SbulkJctSideGradingCoeff, "Warning: MJSWS = %g is too big. Set to 0.99.\n", (model)->BSIM4SbulkJctSideGradingCoeff);
        ;
        ((model)->BSIM4SbulkJctSideGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4SbulkJctGateSideGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2210)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50757), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 876, (model)->BSIM4SbulkJctGateSideGradingCoeff, "Warning: MJSWGS = %g is too big. Set to 0.99.\n", (model)->BSIM4SbulkJctGateSideGradingCoeff);
        ;
        ((model)->BSIM4SbulkJctGateSideGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4DbulkJctBotGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2211)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50763), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 888, (model)->BSIM4DbulkJctBotGradingCoeff, "Warning: MJD = %g is too big. Set to 0.99.\n", (model)->BSIM4DbulkJctBotGradingCoeff);
        ;
        ((model)->BSIM4DbulkJctBotGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4DbulkJctSideGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2212)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50768), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 890, (model)->BSIM4DbulkJctSideGradingCoeff, "Warning: MJSWD = %g is too big. Set to 0.99.\n", (model)->BSIM4DbulkJctSideGradingCoeff);
        ;
        ((model)->BSIM4DbulkJctSideGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::greaterEqual, (model)->BSIM4DbulkJctGateSideGradingCoeff, replayContext.literal(0x1.fae147ae147aep-1), 2213)) {
        cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50773), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 896, (model)->BSIM4DbulkJctGateSideGradingCoeff, "Warning: MJSWGD = %g is too big. Set to 0.99.\n", (model)->BSIM4DbulkJctGateSideGradingCoeff);
        ;
        ((model)->BSIM4DbulkJctGateSideGradingCoeff = replayContext.literal(0x1.fae147ae147aep-1));
      }
      if (replayContext.compare(Comparison::equal, (model)->BSIM4wpemod, replayContext.scalar(1), 2214)) {
        if (replayContext.compare(Comparison::lessEqual, (model)->BSIM4scref, replayContext.literal(0x0.0p+0), 2215)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50780), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 1, 821, (model)->BSIM4scref, "Warning: SCREF = %g is not positive. Set to 1e-6.\n", (model)->BSIM4scref);
          ;
          ((model)->BSIM4scref = replayContext.literal(0x1.0c6f7a0b5ed8dp-20));
        }
        if (replayContext.compare(Comparison::less, (here)->BSIM4sca, replayContext.literal(0x0.0p+0), 2216)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50785), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 0, 34, (here)->BSIM4sca, "Warning: SCA = %g is negative. Set to 0.0.\n", (here)->BSIM4sca);
          ;
          ((here)->BSIM4sca = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (here)->BSIM4scb, replayContext.literal(0x0.0p+0), 2217)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50790), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 0, 35, (here)->BSIM4scb, "Warning: SCB = %g is negative. Set to 0.0.\n", (here)->BSIM4scb);
          ;
          ((here)->BSIM4scb = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (here)->BSIM4scc, replayContext.literal(0x0.0p+0), 2218)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50795), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 0, 36, (here)->BSIM4scc, "Warning: SCC = %g is negative. Set to 0.0.\n", (here)->BSIM4scc);
          ;
          ((here)->BSIM4scc = replayContext.literal(0x0.0p+0));
        }
        if (replayContext.compare(Comparison::less, (here)->BSIM4sc, replayContext.literal(0x0.0p+0), 2219)) {
          cs_bsim45_record_diagnostic(replayContext, ckt, static_cast<uint32_t>(50800), static_cast<CSBSIM45DiagnosticCode>(CS_BSIM45_DIAG_WARNING), 0, 37, (here)->BSIM4sc, "Warning: SC = %g is negative. Set to 0.0.\n", (here)->BSIM4sc);
          ;
          ((here)->BSIM4sc = replayContext.literal(0x0.0p+0));
        }
      }
    }
  }
  return (Fatal_Flag);
}

int cs_bsim45_param(Replay& replayContext, int param, IFvalue * value, GENinstance * inst, IFvalue * select) {
  BSIM4instance * here = (BSIM4instance *)(inst);
  switch (param) {
    case (1):
      ((here)->BSIM4w = (value)->rValue);
    ((here)->BSIM4wGiven = static_cast<unsigned int>(1));
    break;
    case (2):
      ((here)->BSIM4l = (value)->rValue);
    ((here)->BSIM4lGiven = static_cast<unsigned int>(1));
    break;
    case (19):
      ((here)->BSIM4nf = (value)->rValue);
    ((here)->BSIM4nfGiven = static_cast<unsigned int>(1));
    break;
    case (20):
      ((here)->BSIM4min = (value)->iValue);
    ((here)->BSIM4minGiven = static_cast<unsigned int>(1));
    break;
    case (3):
      ((here)->BSIM4sourceArea = (value)->rValue);
    ((here)->BSIM4sourceAreaGiven = static_cast<unsigned int>(1));
    break;
    case (4):
      ((here)->BSIM4drainArea = (value)->rValue);
    ((here)->BSIM4drainAreaGiven = static_cast<unsigned int>(1));
    break;
    case (5):
      ((here)->BSIM4sourcePerimeter = (value)->rValue);
    ((here)->BSIM4sourcePerimeterGiven = static_cast<unsigned int>(1));
    break;
    case (6):
      ((here)->BSIM4drainPerimeter = (value)->rValue);
    ((here)->BSIM4drainPerimeterGiven = static_cast<unsigned int>(1));
    break;
    case (7):
      ((here)->BSIM4sourceSquares = (value)->rValue);
    ((here)->BSIM4sourceSquaresGiven = static_cast<unsigned int>(1));
    break;
    case (8):
      ((here)->BSIM4drainSquares = (value)->rValue);
    ((here)->BSIM4drainSquaresGiven = static_cast<unsigned int>(1));
    break;
    case (9):
      ((here)->BSIM4off = (value)->iValue);
    break;
    case (28):
      ((here)->BSIM4sa = (value)->rValue);
    ((here)->BSIM4saGiven = static_cast<unsigned int>(1));
    break;
    case (29):
      ((here)->BSIM4sb = (value)->rValue);
    ((here)->BSIM4sbGiven = static_cast<unsigned int>(1));
    break;
    case (30):
      ((here)->BSIM4sd = (value)->rValue);
    ((here)->BSIM4sdGiven = static_cast<unsigned int>(1));
    break;
    case (34):
      ((here)->BSIM4sca = (value)->rValue);
    ((here)->BSIM4scaGiven = static_cast<unsigned int>(1));
    break;
    case (35):
      ((here)->BSIM4scb = (value)->rValue);
    ((here)->BSIM4scbGiven = static_cast<unsigned int>(1));
    break;
    case (36):
      ((here)->BSIM4scc = (value)->rValue);
    ((here)->BSIM4sccGiven = static_cast<unsigned int>(1));
    break;
    case (37):
      ((here)->BSIM4sc = (value)->rValue);
    ((here)->BSIM4scGiven = static_cast<unsigned int>(1));
    break;
    case (24):
      ((here)->BSIM4rbsb = (value)->rValue);
    ((here)->BSIM4rbsbGiven = static_cast<unsigned int>(1));
    break;
    case (23):
      ((here)->BSIM4rbdb = (value)->rValue);
    ((here)->BSIM4rbdbGiven = static_cast<unsigned int>(1));
    break;
    case (25):
      ((here)->BSIM4rbpb = (value)->rValue);
    ((here)->BSIM4rbpbGiven = static_cast<unsigned int>(1));
    break;
    case (26):
      ((here)->BSIM4rbps = (value)->rValue);
    ((here)->BSIM4rbpsGiven = static_cast<unsigned int>(1));
    break;
    case (27):
      ((here)->BSIM4rbpd = (value)->rValue);
    ((here)->BSIM4rbpdGiven = static_cast<unsigned int>(1));
    break;
    case (31):
      ((here)->BSIM4delvto = (value)->rValue);
    ((here)->BSIM4delvtoGiven = static_cast<unsigned int>(1));
    break;
    case (32):
      ((here)->BSIM4xgw = (value)->rValue);
    ((here)->BSIM4xgwGiven = static_cast<unsigned int>(1));
    break;
    case (33):
      ((here)->BSIM4ngcon = (value)->rValue);
    ((here)->BSIM4ngconGiven = static_cast<unsigned int>(1));
    break;
    case (14):
      ((here)->BSIM4trnqsMod = (value)->iValue);
    ((here)->BSIM4trnqsModGiven = static_cast<unsigned int>(1));
    break;
    case (22):
      ((here)->BSIM4acnqsMod = (value)->iValue);
    ((here)->BSIM4acnqsModGiven = static_cast<unsigned int>(1));
    break;
    case (15):
      ((here)->BSIM4rbodyMod = (value)->iValue);
    ((here)->BSIM4rbodyModGiven = static_cast<unsigned int>(1));
    break;
    case (16):
      ((here)->BSIM4rgateMod = (value)->iValue);
    ((here)->BSIM4rgateModGiven = static_cast<unsigned int>(1));
    break;
    case (17):
      ((here)->BSIM4geoMod = (value)->iValue);
    ((here)->BSIM4geoModGiven = static_cast<unsigned int>(1));
    break;
    case (18):
      ((here)->BSIM4rgeoMod = (value)->iValue);
    ((here)->BSIM4rgeoModGiven = static_cast<unsigned int>(1));
    break;
    case (11):
      ((here)->BSIM4icVDS = (value)->rValue);
    ((here)->BSIM4icVDSGiven = static_cast<unsigned int>(1));
    break;
    case (12):
      ((here)->BSIM4icVGS = (value)->rValue);
    ((here)->BSIM4icVGSGiven = static_cast<unsigned int>(1));
    break;
    case (13):
      ((here)->BSIM4icVBS = (value)->rValue);
    ((here)->BSIM4icVBSGiven = static_cast<unsigned int>(1));
    break;
    case (10):
      switch (((value)->v).numValue) {
        case (3):
          ((here)->BSIM4icVBS = (*(((((value)->v).vec).rVec + 2))));
        ((here)->BSIM4icVBSGiven = static_cast<unsigned int>(1));
        case (2):
          ((here)->BSIM4icVGS = (*(((((value)->v).vec).rVec + 1))));
        ((here)->BSIM4icVGSGiven = static_cast<unsigned int>(1));
        case (1):
          ((here)->BSIM4icVDS = (*((((value)->v).vec).rVec)));
        ((here)->BSIM4icVDSGiven = static_cast<unsigned int>(1));
        break;
        default:
          return (1);
      }
    break;
    default:
      return (1);
  }
  return (0);
}

int cs_bsim45_mParam(Replay& replayContext, int param, IFvalue * value, GENmodel * inMod) {
  BSIM4model * mod = (BSIM4model *)(inMod);
  switch (param) {
    case (103):
      ((mod)->BSIM4mobMod = (value)->iValue);
    ((mod)->BSIM4mobModGiven = static_cast<unsigned int>(1));
    break;
    case (124):
      ((mod)->BSIM4binUnit = (value)->iValue);
    ((mod)->BSIM4binUnitGiven = static_cast<unsigned int>(1));
    break;
    case (192):
      ((mod)->BSIM4paramChk = (value)->iValue);
    ((mod)->BSIM4paramChkGiven = static_cast<unsigned int>(1));
    break;
    case (101):
      ((mod)->BSIM4capMod = (value)->iValue);
    ((mod)->BSIM4capModGiven = static_cast<unsigned int>(1));
    break;
    case (96):
      ((mod)->BSIM4dioMod = (value)->iValue);
    ((mod)->BSIM4dioModGiven = static_cast<unsigned int>(1));
    break;
    case (94):
      ((mod)->BSIM4rdsMod = (value)->iValue);
    ((mod)->BSIM4rdsModGiven = static_cast<unsigned int>(1));
    break;
    case (102):
      ((mod)->BSIM4trnqsMod = (value)->iValue);
    ((mod)->BSIM4trnqsModGiven = static_cast<unsigned int>(1));
    break;
    case (92):
      ((mod)->BSIM4acnqsMod = (value)->iValue);
    ((mod)->BSIM4acnqsModGiven = static_cast<unsigned int>(1));
    break;
    case (100):
      ((mod)->BSIM4rbodyMod = (value)->iValue);
    ((mod)->BSIM4rbodyModGiven = static_cast<unsigned int>(1));
    break;
    case (99):
      ((mod)->BSIM4rgateMod = (value)->iValue);
    ((mod)->BSIM4rgateModGiven = static_cast<unsigned int>(1));
    break;
    case (97):
      ((mod)->BSIM4perMod = (value)->iValue);
    ((mod)->BSIM4perModGiven = static_cast<unsigned int>(1));
    break;
    case (98):
      ((mod)->BSIM4geoMod = (value)->iValue);
    ((mod)->BSIM4geoModGiven = static_cast<unsigned int>(1));
    break;
    case (93):
      ((mod)->BSIM4fnoiMod = (value)->iValue);
    ((mod)->BSIM4fnoiModGiven = static_cast<unsigned int>(1));
    break;
    case (104):
      ((mod)->BSIM4tnoiMod = (value)->iValue);
    ((mod)->BSIM4tnoiModGiven = static_cast<unsigned int>(1));
    break;
    case (90):
      ((mod)->BSIM4igcMod = (value)->iValue);
    ((mod)->BSIM4igcModGiven = static_cast<unsigned int>(1));
    break;
    case (91):
      ((mod)->BSIM4igbMod = (value)->iValue);
    ((mod)->BSIM4igbModGiven = static_cast<unsigned int>(1));
    break;
    case (89):
      ((mod)->BSIM4tempMod = (value)->iValue);
    ((mod)->BSIM4tempModGiven = static_cast<unsigned int>(1));
    break;
    case (193):
      ((mod)->BSIM4version = (value)->sValue);
    ((mod)->BSIM4versionGiven = static_cast<unsigned int>(1));
    break;
    case (272):
      ((mod)->BSIM4toxref = (value)->rValue);
    ((mod)->BSIM4toxrefGiven = static_cast<unsigned int>(1));
    break;
    case (105):
      ((mod)->BSIM4toxe = (value)->rValue);
    ((mod)->BSIM4toxeGiven = static_cast<unsigned int>(1));
    break;
    case (230):
      ((mod)->BSIM4toxp = (value)->rValue);
    ((mod)->BSIM4toxpGiven = static_cast<unsigned int>(1));
    break;
    case (201):
      ((mod)->BSIM4toxm = (value)->rValue);
    ((mod)->BSIM4toxmGiven = static_cast<unsigned int>(1));
    break;
    case (231):
      ((mod)->BSIM4dtox = (value)->rValue);
    ((mod)->BSIM4dtoxGiven = static_cast<unsigned int>(1));
    break;
    case (276):
      ((mod)->BSIM4epsrox = (value)->rValue);
    ((mod)->BSIM4epsroxGiven = static_cast<unsigned int>(1));
    break;
    case (106):
      ((mod)->BSIM4cdsc = (value)->rValue);
    ((mod)->BSIM4cdscGiven = static_cast<unsigned int>(1));
    break;
    case (107):
      ((mod)->BSIM4cdscb = (value)->rValue);
    ((mod)->BSIM4cdscbGiven = static_cast<unsigned int>(1));
    break;
    case (181):
      ((mod)->BSIM4cdscd = (value)->rValue);
    ((mod)->BSIM4cdscdGiven = static_cast<unsigned int>(1));
    break;
    case (108):
      ((mod)->BSIM4cit = (value)->rValue);
    ((mod)->BSIM4citGiven = static_cast<unsigned int>(1));
    break;
    case (109):
      ((mod)->BSIM4nfactor = (value)->rValue);
    ((mod)->BSIM4nfactorGiven = static_cast<unsigned int>(1));
    break;
    case (110):
      ((mod)->BSIM4xj = (value)->rValue);
    ((mod)->BSIM4xjGiven = static_cast<unsigned int>(1));
    break;
    case (111):
      ((mod)->BSIM4vsat = (value)->rValue);
    ((mod)->BSIM4vsatGiven = static_cast<unsigned int>(1));
    break;
    case (113):
      ((mod)->BSIM4a0 = (value)->rValue);
    ((mod)->BSIM4a0Given = static_cast<unsigned int>(1));
    break;
    case (182):
      ((mod)->BSIM4ags = (value)->rValue);
    ((mod)->BSIM4agsGiven = static_cast<unsigned int>(1));
    break;
    case (114):
      ((mod)->BSIM4a1 = (value)->rValue);
    ((mod)->BSIM4a1Given = static_cast<unsigned int>(1));
    break;
    case (115):
      ((mod)->BSIM4a2 = (value)->rValue);
    ((mod)->BSIM4a2Given = static_cast<unsigned int>(1));
    break;
    case (112):
      ((mod)->BSIM4at = (value)->rValue);
    ((mod)->BSIM4atGiven = static_cast<unsigned int>(1));
    break;
    case (116):
      ((mod)->BSIM4keta = (value)->rValue);
    ((mod)->BSIM4ketaGiven = static_cast<unsigned int>(1));
    break;
    case (117):
      ((mod)->BSIM4nsub = (value)->rValue);
    ((mod)->BSIM4nsubGiven = static_cast<unsigned int>(1));
    break;
    case (118):
      ((mod)->BSIM4ndep = (value)->rValue);
    ((mod)->BSIM4ndepGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4ndep, replayContext.literal(0x1.5af1d78b58c40p+66), 2220))     ((mod)->BSIM4ndep = replayContext.mul((mod)->BSIM4ndep, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2221));
    break;
    case (256):
      ((mod)->BSIM4nsd = (value)->rValue);
    ((mod)->BSIM4nsdGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4nsd, replayContext.literal(0x1.52d02c7e14af6p+76), 2222))     ((mod)->BSIM4nsd = replayContext.mul((mod)->BSIM4nsd, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2223));
    break;
    case (120):
      ((mod)->BSIM4ngate = (value)->rValue);
    ((mod)->BSIM4ngateGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4ngate, replayContext.literal(0x1.52d02c7e14af6p+76), 2224))     ((mod)->BSIM4ngate = replayContext.mul((mod)->BSIM4ngate, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2225));
    break;
    case (121):
      ((mod)->BSIM4gamma1 = (value)->rValue);
    ((mod)->BSIM4gamma1Given = static_cast<unsigned int>(1));
    break;
    case (122):
      ((mod)->BSIM4gamma2 = (value)->rValue);
    ((mod)->BSIM4gamma2Given = static_cast<unsigned int>(1));
    break;
    case (123):
      ((mod)->BSIM4vbx = (value)->rValue);
    ((mod)->BSIM4vbxGiven = static_cast<unsigned int>(1));
    break;
    case (125):
      ((mod)->BSIM4vbm = (value)->rValue);
    ((mod)->BSIM4vbmGiven = static_cast<unsigned int>(1));
    break;
    case (126):
      ((mod)->BSIM4xt = (value)->rValue);
    ((mod)->BSIM4xtGiven = static_cast<unsigned int>(1));
    break;
    case (129):
      ((mod)->BSIM4k1 = (value)->rValue);
    ((mod)->BSIM4k1Given = static_cast<unsigned int>(1));
    break;
    case (130):
      ((mod)->BSIM4kt1 = (value)->rValue);
    ((mod)->BSIM4kt1Given = static_cast<unsigned int>(1));
    break;
    case (131):
      ((mod)->BSIM4kt1l = (value)->rValue);
    ((mod)->BSIM4kt1lGiven = static_cast<unsigned int>(1));
    break;
    case (133):
      ((mod)->BSIM4kt2 = (value)->rValue);
    ((mod)->BSIM4kt2Given = static_cast<unsigned int>(1));
    break;
    case (132):
      ((mod)->BSIM4k2 = (value)->rValue);
    ((mod)->BSIM4k2Given = static_cast<unsigned int>(1));
    break;
    case (134):
      ((mod)->BSIM4k3 = (value)->rValue);
    ((mod)->BSIM4k3Given = static_cast<unsigned int>(1));
    break;
    case (135):
      ((mod)->BSIM4k3b = (value)->rValue);
    ((mod)->BSIM4k3bGiven = static_cast<unsigned int>(1));
    break;
    case (137):
      ((mod)->BSIM4lpe0 = (value)->rValue);
    ((mod)->BSIM4lpe0Given = static_cast<unsigned int>(1));
    break;
    case (246):
      ((mod)->BSIM4lpeb = (value)->rValue);
    ((mod)->BSIM4lpebGiven = static_cast<unsigned int>(1));
    break;
    case (247):
      ((mod)->BSIM4dvtp0 = (value)->rValue);
    ((mod)->BSIM4dvtp0Given = static_cast<unsigned int>(1));
    break;
    case (248):
      ((mod)->BSIM4dvtp1 = (value)->rValue);
    ((mod)->BSIM4dvtp1Given = static_cast<unsigned int>(1));
    break;
    case (136):
      ((mod)->BSIM4w0 = (value)->rValue);
    ((mod)->BSIM4w0Given = static_cast<unsigned int>(1));
    break;
    case (138):
      ((mod)->BSIM4dvt0 = (value)->rValue);
    ((mod)->BSIM4dvt0Given = static_cast<unsigned int>(1));
    break;
    case (139):
      ((mod)->BSIM4dvt1 = (value)->rValue);
    ((mod)->BSIM4dvt1Given = static_cast<unsigned int>(1));
    break;
    case (140):
      ((mod)->BSIM4dvt2 = (value)->rValue);
    ((mod)->BSIM4dvt2Given = static_cast<unsigned int>(1));
    break;
    case (141):
      ((mod)->BSIM4dvt0w = (value)->rValue);
    ((mod)->BSIM4dvt0wGiven = static_cast<unsigned int>(1));
    break;
    case (142):
      ((mod)->BSIM4dvt1w = (value)->rValue);
    ((mod)->BSIM4dvt1wGiven = static_cast<unsigned int>(1));
    break;
    case (143):
      ((mod)->BSIM4dvt2w = (value)->rValue);
    ((mod)->BSIM4dvt2wGiven = static_cast<unsigned int>(1));
    break;
    case (144):
      ((mod)->BSIM4drout = (value)->rValue);
    ((mod)->BSIM4droutGiven = static_cast<unsigned int>(1));
    break;
    case (145):
      ((mod)->BSIM4dsub = (value)->rValue);
    ((mod)->BSIM4dsubGiven = static_cast<unsigned int>(1));
    break;
    case (146):
      ((mod)->BSIM4vth0 = (value)->rValue);
    ((mod)->BSIM4vth0Given = static_cast<unsigned int>(1));
    break;
    case (234):
      ((mod)->BSIM4eu = (value)->rValue);
    ((mod)->BSIM4euGiven = static_cast<unsigned int>(1));
    break;
    case (147):
      ((mod)->BSIM4ua = (value)->rValue);
    ((mod)->BSIM4uaGiven = static_cast<unsigned int>(1));
    break;
    case (148):
      ((mod)->BSIM4ua1 = (value)->rValue);
    ((mod)->BSIM4ua1Given = static_cast<unsigned int>(1));
    break;
    case (149):
      ((mod)->BSIM4ub = (value)->rValue);
    ((mod)->BSIM4ubGiven = static_cast<unsigned int>(1));
    break;
    case (150):
      ((mod)->BSIM4ub1 = (value)->rValue);
    ((mod)->BSIM4ub1Given = static_cast<unsigned int>(1));
    break;
    case (151):
      ((mod)->BSIM4uc = (value)->rValue);
    ((mod)->BSIM4ucGiven = static_cast<unsigned int>(1));
    break;
    case (152):
      ((mod)->BSIM4uc1 = (value)->rValue);
    ((mod)->BSIM4uc1Given = static_cast<unsigned int>(1));
    break;
    case (153):
      ((mod)->BSIM4u0 = (value)->rValue);
    ((mod)->BSIM4u0Given = static_cast<unsigned int>(1));
    break;
    case (154):
      ((mod)->BSIM4ute = (value)->rValue);
    ((mod)->BSIM4uteGiven = static_cast<unsigned int>(1));
    break;
    case (290):
      ((mod)->BSIM4ud = (value)->rValue);
    ((mod)->BSIM4udGiven = static_cast<unsigned int>(1));
    break;
    case (291):
      ((mod)->BSIM4ud1 = (value)->rValue);
    ((mod)->BSIM4ud1Given = static_cast<unsigned int>(1));
    break;
    case (292):
      ((mod)->BSIM4up = (value)->rValue);
    ((mod)->BSIM4upGiven = static_cast<unsigned int>(1));
    break;
    case (293):
      ((mod)->BSIM4lp = (value)->rValue);
    ((mod)->BSIM4lpGiven = static_cast<unsigned int>(1));
    break;
    case (439):
      ((mod)->BSIM4lud = (value)->rValue);
    ((mod)->BSIM4ludGiven = static_cast<unsigned int>(1));
    break;
    case (440):
      ((mod)->BSIM4lud1 = (value)->rValue);
    ((mod)->BSIM4lud1Given = static_cast<unsigned int>(1));
    break;
    case (441):
      ((mod)->BSIM4lup = (value)->rValue);
    ((mod)->BSIM4lupGiven = static_cast<unsigned int>(1));
    break;
    case (442):
      ((mod)->BSIM4llp = (value)->rValue);
    ((mod)->BSIM4llpGiven = static_cast<unsigned int>(1));
    break;
    case (619):
      ((mod)->BSIM4wud = (value)->rValue);
    ((mod)->BSIM4wudGiven = static_cast<unsigned int>(1));
    break;
    case (620):
      ((mod)->BSIM4wud1 = (value)->rValue);
    ((mod)->BSIM4wud1Given = static_cast<unsigned int>(1));
    break;
    case (621):
      ((mod)->BSIM4wup = (value)->rValue);
    ((mod)->BSIM4wupGiven = static_cast<unsigned int>(1));
    break;
    case (622):
      ((mod)->BSIM4wlp = (value)->rValue);
    ((mod)->BSIM4wlpGiven = static_cast<unsigned int>(1));
    break;
    case (924):
      ((mod)->BSIM4pud = (value)->rValue);
    ((mod)->BSIM4pudGiven = static_cast<unsigned int>(1));
    break;
    case (925):
      ((mod)->BSIM4pud1 = (value)->rValue);
    ((mod)->BSIM4pud1Given = static_cast<unsigned int>(1));
    break;
    case (926):
      ((mod)->BSIM4pup = (value)->rValue);
    ((mod)->BSIM4pupGiven = static_cast<unsigned int>(1));
    break;
    case (927):
      ((mod)->BSIM4plp = (value)->rValue);
    ((mod)->BSIM4plpGiven = static_cast<unsigned int>(1));
    break;
    case (155):
      ((mod)->BSIM4voff = (value)->rValue);
    ((mod)->BSIM4voffGiven = static_cast<unsigned int>(1));
    break;
    case (294):
      ((mod)->BSIM4tvoff = (value)->rValue);
    ((mod)->BSIM4tvoffGiven = static_cast<unsigned int>(1));
    break;
    case (238):
      ((mod)->BSIM4voffl = (value)->rValue);
    ((mod)->BSIM4vofflGiven = static_cast<unsigned int>(1));
    break;
    case (237):
      ((mod)->BSIM4minv = (value)->rValue);
    ((mod)->BSIM4minvGiven = static_cast<unsigned int>(1));
    break;
    case (245):
      ((mod)->BSIM4fprout = (value)->rValue);
    ((mod)->BSIM4fproutGiven = static_cast<unsigned int>(1));
    break;
    case (239):
      ((mod)->BSIM4pdits = (value)->rValue);
    ((mod)->BSIM4pditsGiven = static_cast<unsigned int>(1));
    break;
    case (240):
      ((mod)->BSIM4pditsd = (value)->rValue);
    ((mod)->BSIM4pditsdGiven = static_cast<unsigned int>(1));
    break;
    case (241):
      ((mod)->BSIM4pditsl = (value)->rValue);
    ((mod)->BSIM4pditslGiven = static_cast<unsigned int>(1));
    break;
    case (156):
      ((mod)->BSIM4delta = (value)->rValue);
    ((mod)->BSIM4deltaGiven = static_cast<unsigned int>(1));
    break;
    case (157):
      ((mod)->BSIM4rdsw = (value)->rValue);
    ((mod)->BSIM4rdswGiven = static_cast<unsigned int>(1));
    break;
    case (251):
      ((mod)->BSIM4rdswmin = (value)->rValue);
    ((mod)->BSIM4rdswminGiven = static_cast<unsigned int>(1));
    break;
    case (254):
      ((mod)->BSIM4rdwmin = (value)->rValue);
    ((mod)->BSIM4rdwminGiven = static_cast<unsigned int>(1));
    break;
    case (255):
      ((mod)->BSIM4rswmin = (value)->rValue);
    ((mod)->BSIM4rswminGiven = static_cast<unsigned int>(1));
    break;
    case (253):
      ((mod)->BSIM4rdw = (value)->rValue);
    ((mod)->BSIM4rdwGiven = static_cast<unsigned int>(1));
    break;
    case (252):
      ((mod)->BSIM4rsw = (value)->rValue);
    ((mod)->BSIM4rswGiven = static_cast<unsigned int>(1));
    break;
    case (179):
      ((mod)->BSIM4prwg = (value)->rValue);
    ((mod)->BSIM4prwgGiven = static_cast<unsigned int>(1));
    break;
    case (180):
      ((mod)->BSIM4prwb = (value)->rValue);
    ((mod)->BSIM4prwbGiven = static_cast<unsigned int>(1));
    break;
    case (158):
      ((mod)->BSIM4prt = (value)->rValue);
    ((mod)->BSIM4prtGiven = static_cast<unsigned int>(1));
    break;
    case (161):
      ((mod)->BSIM4eta0 = (value)->rValue);
    ((mod)->BSIM4eta0Given = static_cast<unsigned int>(1));
    break;
    case (162):
      ((mod)->BSIM4etab = (value)->rValue);
    ((mod)->BSIM4etabGiven = static_cast<unsigned int>(1));
    break;
    case (163):
      ((mod)->BSIM4pclm = (value)->rValue);
    ((mod)->BSIM4pclmGiven = static_cast<unsigned int>(1));
    break;
    case (164):
      ((mod)->BSIM4pdibl1 = (value)->rValue);
    ((mod)->BSIM4pdibl1Given = static_cast<unsigned int>(1));
    break;
    case (165):
      ((mod)->BSIM4pdibl2 = (value)->rValue);
    ((mod)->BSIM4pdibl2Given = static_cast<unsigned int>(1));
    break;
    case (178):
      ((mod)->BSIM4pdiblb = (value)->rValue);
    ((mod)->BSIM4pdiblbGiven = static_cast<unsigned int>(1));
    break;
    case (166):
      ((mod)->BSIM4pscbe1 = (value)->rValue);
    ((mod)->BSIM4pscbe1Given = static_cast<unsigned int>(1));
    break;
    case (167):
      ((mod)->BSIM4pscbe2 = (value)->rValue);
    ((mod)->BSIM4pscbe2Given = static_cast<unsigned int>(1));
    break;
    case (168):
      ((mod)->BSIM4pvag = (value)->rValue);
    ((mod)->BSIM4pvagGiven = static_cast<unsigned int>(1));
    break;
    case (169):
      ((mod)->BSIM4wr = (value)->rValue);
    ((mod)->BSIM4wrGiven = static_cast<unsigned int>(1));
    break;
    case (170):
      ((mod)->BSIM4dwg = (value)->rValue);
    ((mod)->BSIM4dwgGiven = static_cast<unsigned int>(1));
    break;
    case (171):
      ((mod)->BSIM4dwb = (value)->rValue);
    ((mod)->BSIM4dwbGiven = static_cast<unsigned int>(1));
    break;
    case (172):
      ((mod)->BSIM4b0 = (value)->rValue);
    ((mod)->BSIM4b0Given = static_cast<unsigned int>(1));
    break;
    case (173):
      ((mod)->BSIM4b1 = (value)->rValue);
    ((mod)->BSIM4b1Given = static_cast<unsigned int>(1));
    break;
    case (174):
      ((mod)->BSIM4alpha0 = (value)->rValue);
    ((mod)->BSIM4alpha0Given = static_cast<unsigned int>(1));
    break;
    case (199):
      ((mod)->BSIM4alpha1 = (value)->rValue);
    ((mod)->BSIM4alpha1Given = static_cast<unsigned int>(1));
    break;
    case (222):
      ((mod)->BSIM4agidl = (value)->rValue);
    ((mod)->BSIM4agidlGiven = static_cast<unsigned int>(1));
    break;
    case (223):
      ((mod)->BSIM4bgidl = (value)->rValue);
    ((mod)->BSIM4bgidlGiven = static_cast<unsigned int>(1));
    break;
    case (249):
      ((mod)->BSIM4cgidl = (value)->rValue);
    ((mod)->BSIM4cgidlGiven = static_cast<unsigned int>(1));
    break;
    case (250):
      ((mod)->BSIM4phin = (value)->rValue);
    ((mod)->BSIM4phinGiven = static_cast<unsigned int>(1));
    break;
    case (224):
      ((mod)->BSIM4egidl = (value)->rValue);
    ((mod)->BSIM4egidlGiven = static_cast<unsigned int>(1));
    break;
    case (259):
      ((mod)->BSIM4aigc = (value)->rValue);
    ((mod)->BSIM4aigcGiven = static_cast<unsigned int>(1));
    break;
    case (260):
      ((mod)->BSIM4bigc = (value)->rValue);
    ((mod)->BSIM4bigcGiven = static_cast<unsigned int>(1));
    break;
    case (261):
      ((mod)->BSIM4cigc = (value)->rValue);
    ((mod)->BSIM4cigcGiven = static_cast<unsigned int>(1));
    break;
    case (277):
      ((mod)->BSIM4aigsd = (value)->rValue);
    ((mod)->BSIM4aigsdGiven = static_cast<unsigned int>(1));
    break;
    case (278):
      ((mod)->BSIM4bigsd = (value)->rValue);
    ((mod)->BSIM4bigsdGiven = static_cast<unsigned int>(1));
    break;
    case (279):
      ((mod)->BSIM4cigsd = (value)->rValue);
    ((mod)->BSIM4cigsdGiven = static_cast<unsigned int>(1));
    break;
    case (262):
      ((mod)->BSIM4aigbacc = (value)->rValue);
    ((mod)->BSIM4aigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (263):
      ((mod)->BSIM4bigbacc = (value)->rValue);
    ((mod)->BSIM4bigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (264):
      ((mod)->BSIM4cigbacc = (value)->rValue);
    ((mod)->BSIM4cigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (265):
      ((mod)->BSIM4aigbinv = (value)->rValue);
    ((mod)->BSIM4aigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (266):
      ((mod)->BSIM4bigbinv = (value)->rValue);
    ((mod)->BSIM4bigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (267):
      ((mod)->BSIM4cigbinv = (value)->rValue);
    ((mod)->BSIM4cigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (268):
      ((mod)->BSIM4nigc = (value)->rValue);
    ((mod)->BSIM4nigcGiven = static_cast<unsigned int>(1));
    break;
    case (270):
      ((mod)->BSIM4nigbinv = (value)->rValue);
    ((mod)->BSIM4nigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (269):
      ((mod)->BSIM4nigbacc = (value)->rValue);
    ((mod)->BSIM4nigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (271):
      ((mod)->BSIM4ntox = (value)->rValue);
    ((mod)->BSIM4ntoxGiven = static_cast<unsigned int>(1));
    break;
    case (273):
      ((mod)->BSIM4eigbinv = (value)->rValue);
    ((mod)->BSIM4eigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (274):
      ((mod)->BSIM4pigcd = (value)->rValue);
    ((mod)->BSIM4pigcdGiven = static_cast<unsigned int>(1));
    break;
    case (275):
      ((mod)->BSIM4poxedge = (value)->rValue);
    ((mod)->BSIM4poxedgeGiven = static_cast<unsigned int>(1));
    break;
    case (232):
      ((mod)->BSIM4xrcrg1 = (value)->rValue);
    ((mod)->BSIM4xrcrg1Given = static_cast<unsigned int>(1));
    break;
    case (233):
      ((mod)->BSIM4xrcrg2 = (value)->rValue);
    ((mod)->BSIM4xrcrg2Given = static_cast<unsigned int>(1));
    break;
    case (282):
      ((mod)->BSIM4lambda = (value)->rValue);
    ((mod)->BSIM4lambdaGiven = static_cast<unsigned int>(1));
    break;
    case (283):
      ((mod)->BSIM4vtl = (value)->rValue);
    ((mod)->BSIM4vtlGiven = static_cast<unsigned int>(1));
    break;
    case (285):
      ((mod)->BSIM4xn = (value)->rValue);
    ((mod)->BSIM4xnGiven = static_cast<unsigned int>(1));
    break;
    case (284):
      ((mod)->BSIM4lc = (value)->rValue);
    ((mod)->BSIM4lcGiven = static_cast<unsigned int>(1));
    break;
    case (242):
      ((mod)->BSIM4tnoia = (value)->rValue);
    ((mod)->BSIM4tnoiaGiven = static_cast<unsigned int>(1));
    break;
    case (243):
      ((mod)->BSIM4tnoib = (value)->rValue);
    ((mod)->BSIM4tnoibGiven = static_cast<unsigned int>(1));
    break;
    case (286):
      ((mod)->BSIM4rnoia = (value)->rValue);
    ((mod)->BSIM4rnoiaGiven = static_cast<unsigned int>(1));
    break;
    case (287):
      ((mod)->BSIM4rnoib = (value)->rValue);
    ((mod)->BSIM4rnoibGiven = static_cast<unsigned int>(1));
    break;
    case (244):
      ((mod)->BSIM4ntnoi = (value)->rValue);
    ((mod)->BSIM4ntnoiGiven = static_cast<unsigned int>(1));
    break;
    case (288):
      ((mod)->BSIM4vfbsdoff = (value)->rValue);
    ((mod)->BSIM4vfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (295):
      ((mod)->BSIM4tvfbsdoff = (value)->rValue);
    ((mod)->BSIM4tvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (289):
      ((mod)->BSIM4lintnoi = (value)->rValue);
    ((mod)->BSIM4lintnoiGiven = static_cast<unsigned int>(1));
    break;
    case (795):
      ((mod)->BSIM4saref = (value)->rValue);
    ((mod)->BSIM4sarefGiven = static_cast<unsigned int>(1));
    break;
    case (796):
      ((mod)->BSIM4sbref = (value)->rValue);
    ((mod)->BSIM4sbrefGiven = static_cast<unsigned int>(1));
    break;
    case (811):
      ((mod)->BSIM4wlod = (value)->rValue);
    ((mod)->BSIM4wlodGiven = static_cast<unsigned int>(1));
    break;
    case (797):
      ((mod)->BSIM4ku0 = (value)->rValue);
    ((mod)->BSIM4ku0Given = static_cast<unsigned int>(1));
    break;
    case (798):
      ((mod)->BSIM4kvsat = (value)->rValue);
    ((mod)->BSIM4kvsatGiven = static_cast<unsigned int>(1));
    break;
    case (807):
      ((mod)->BSIM4kvth0 = (value)->rValue);
    ((mod)->BSIM4kvth0Given = static_cast<unsigned int>(1));
    break;
    case (799):
      ((mod)->BSIM4tku0 = (value)->rValue);
    ((mod)->BSIM4tku0Given = static_cast<unsigned int>(1));
    break;
    case (800):
      ((mod)->BSIM4llodku0 = (value)->rValue);
    ((mod)->BSIM4llodku0Given = static_cast<unsigned int>(1));
    break;
    case (801):
      ((mod)->BSIM4wlodku0 = (value)->rValue);
    ((mod)->BSIM4wlodku0Given = static_cast<unsigned int>(1));
    break;
    case (802):
      ((mod)->BSIM4llodvth = (value)->rValue);
    ((mod)->BSIM4llodvthGiven = static_cast<unsigned int>(1));
    break;
    case (803):
      ((mod)->BSIM4wlodvth = (value)->rValue);
    ((mod)->BSIM4wlodvthGiven = static_cast<unsigned int>(1));
    break;
    case (804):
      ((mod)->BSIM4lku0 = (value)->rValue);
    ((mod)->BSIM4lku0Given = static_cast<unsigned int>(1));
    break;
    case (805):
      ((mod)->BSIM4wku0 = (value)->rValue);
    ((mod)->BSIM4wku0Given = static_cast<unsigned int>(1));
    break;
    case (806):
      ((mod)->BSIM4pku0 = (value)->rValue);
    ((mod)->BSIM4pku0Given = static_cast<unsigned int>(1));
    break;
    case (808):
      ((mod)->BSIM4lkvth0 = (value)->rValue);
    ((mod)->BSIM4lkvth0Given = static_cast<unsigned int>(1));
    break;
    case (809):
      ((mod)->BSIM4wkvth0 = (value)->rValue);
    ((mod)->BSIM4wkvth0Given = static_cast<unsigned int>(1));
    break;
    case (810):
      ((mod)->BSIM4pkvth0 = (value)->rValue);
    ((mod)->BSIM4pkvth0Given = static_cast<unsigned int>(1));
    break;
    case (812):
      ((mod)->BSIM4stk2 = (value)->rValue);
    ((mod)->BSIM4stk2Given = static_cast<unsigned int>(1));
    break;
    case (813):
      ((mod)->BSIM4lodk2 = (value)->rValue);
    ((mod)->BSIM4lodk2Given = static_cast<unsigned int>(1));
    break;
    case (814):
      ((mod)->BSIM4steta0 = (value)->rValue);
    ((mod)->BSIM4steta0Given = static_cast<unsigned int>(1));
    break;
    case (815):
      ((mod)->BSIM4lodeta0 = (value)->rValue);
    ((mod)->BSIM4lodeta0Given = static_cast<unsigned int>(1));
    break;
    case (816):
      ((mod)->BSIM4web = (value)->rValue);
    ((mod)->BSIM4webGiven = static_cast<unsigned int>(1));
    break;
    case (817):
      ((mod)->BSIM4wec = (value)->rValue);
    ((mod)->BSIM4wecGiven = static_cast<unsigned int>(1));
    break;
    case (818):
      ((mod)->BSIM4kvth0we = (value)->rValue);
    ((mod)->BSIM4kvth0weGiven = static_cast<unsigned int>(1));
    break;
    case (819):
      ((mod)->BSIM4k2we = (value)->rValue);
    ((mod)->BSIM4k2weGiven = static_cast<unsigned int>(1));
    break;
    case (820):
      ((mod)->BSIM4ku0we = (value)->rValue);
    ((mod)->BSIM4ku0weGiven = static_cast<unsigned int>(1));
    break;
    case (821):
      ((mod)->BSIM4scref = (value)->rValue);
    ((mod)->BSIM4screfGiven = static_cast<unsigned int>(1));
    break;
    case (822):
      ((mod)->BSIM4wpemod = (value)->rValue);
    ((mod)->BSIM4wpemodGiven = static_cast<unsigned int>(1));
    break;
    case (1061):
      ((mod)->BSIM4lkvth0we = (value)->rValue);
    ((mod)->BSIM4lkvth0weGiven = static_cast<unsigned int>(1));
    break;
    case (1062):
      ((mod)->BSIM4lk2we = (value)->rValue);
    ((mod)->BSIM4lk2weGiven = static_cast<unsigned int>(1));
    break;
    case (1063):
      ((mod)->BSIM4lku0we = (value)->rValue);
    ((mod)->BSIM4lku0weGiven = static_cast<unsigned int>(1));
    break;
    case (1064):
      ((mod)->BSIM4wkvth0we = (value)->rValue);
    ((mod)->BSIM4wkvth0weGiven = static_cast<unsigned int>(1));
    break;
    case (1065):
      ((mod)->BSIM4wk2we = (value)->rValue);
    ((mod)->BSIM4wk2weGiven = static_cast<unsigned int>(1));
    break;
    case (1066):
      ((mod)->BSIM4wku0we = (value)->rValue);
    ((mod)->BSIM4wku0weGiven = static_cast<unsigned int>(1));
    break;
    case (1067):
      ((mod)->BSIM4pkvth0we = (value)->rValue);
    ((mod)->BSIM4pkvth0weGiven = static_cast<unsigned int>(1));
    break;
    case (1068):
      ((mod)->BSIM4pk2we = (value)->rValue);
    ((mod)->BSIM4pk2weGiven = static_cast<unsigned int>(1));
    break;
    case (1069):
      ((mod)->BSIM4pku0we = (value)->rValue);
    ((mod)->BSIM4pku0weGiven = static_cast<unsigned int>(1));
    break;
    case (175):
      ((mod)->BSIM4beta0 = (value)->rValue);
    ((mod)->BSIM4beta0Given = static_cast<unsigned int>(1));
    break;
    case (198):
      ((mod)->BSIM4ijthdfwd = (value)->rValue);
    ((mod)->BSIM4ijthdfwdGiven = static_cast<unsigned int>(1));
    break;
    case (225):
      ((mod)->BSIM4ijthsfwd = (value)->rValue);
    ((mod)->BSIM4ijthsfwdGiven = static_cast<unsigned int>(1));
    break;
    case (236):
      ((mod)->BSIM4ijthdrev = (value)->rValue);
    ((mod)->BSIM4ijthdrevGiven = static_cast<unsigned int>(1));
    break;
    case (235):
      ((mod)->BSIM4ijthsrev = (value)->rValue);
    ((mod)->BSIM4ijthsrevGiven = static_cast<unsigned int>(1));
    break;
    case (226):
      ((mod)->BSIM4xjbvd = (value)->rValue);
    ((mod)->BSIM4xjbvdGiven = static_cast<unsigned int>(1));
    break;
    case (227):
      ((mod)->BSIM4xjbvs = (value)->rValue);
    ((mod)->BSIM4xjbvsGiven = static_cast<unsigned int>(1));
    break;
    case (228):
      ((mod)->BSIM4bvd = (value)->rValue);
    ((mod)->BSIM4bvdGiven = static_cast<unsigned int>(1));
    break;
    case (229):
      ((mod)->BSIM4bvs = (value)->rValue);
    ((mod)->BSIM4bvsGiven = static_cast<unsigned int>(1));
    break;
    case (900):
      ((mod)->BSIM4jtss = (value)->rValue);
    ((mod)->BSIM4jtssGiven = static_cast<unsigned int>(1));
    break;
    case (901):
      ((mod)->BSIM4jtsd = (value)->rValue);
    ((mod)->BSIM4jtsdGiven = static_cast<unsigned int>(1));
    break;
    case (902):
      ((mod)->BSIM4jtssws = (value)->rValue);
    ((mod)->BSIM4jtsswsGiven = static_cast<unsigned int>(1));
    break;
    case (903):
      ((mod)->BSIM4jtsswd = (value)->rValue);
    ((mod)->BSIM4jtsswdGiven = static_cast<unsigned int>(1));
    break;
    case (904):
      ((mod)->BSIM4jtsswgs = (value)->rValue);
    ((mod)->BSIM4jtsswgsGiven = static_cast<unsigned int>(1));
    break;
    case (905):
      ((mod)->BSIM4jtsswgd = (value)->rValue);
    ((mod)->BSIM4jtsswgdGiven = static_cast<unsigned int>(1));
    break;
    case (906):
      ((mod)->BSIM4njts = (value)->rValue);
    ((mod)->BSIM4njtsGiven = static_cast<unsigned int>(1));
    break;
    case (907):
      ((mod)->BSIM4njtssw = (value)->rValue);
    ((mod)->BSIM4njtsswGiven = static_cast<unsigned int>(1));
    break;
    case (908):
      ((mod)->BSIM4njtsswg = (value)->rValue);
    ((mod)->BSIM4njtsswgGiven = static_cast<unsigned int>(1));
    break;
    case (909):
      ((mod)->BSIM4xtss = (value)->rValue);
    ((mod)->BSIM4xtssGiven = static_cast<unsigned int>(1));
    break;
    case (910):
      ((mod)->BSIM4xtsd = (value)->rValue);
    ((mod)->BSIM4xtsdGiven = static_cast<unsigned int>(1));
    break;
    case (911):
      ((mod)->BSIM4xtssws = (value)->rValue);
    ((mod)->BSIM4xtsswsGiven = static_cast<unsigned int>(1));
    break;
    case (912):
      ((mod)->BSIM4xtsswd = (value)->rValue);
    ((mod)->BSIM4xtsswdGiven = static_cast<unsigned int>(1));
    break;
    case (913):
      ((mod)->BSIM4xtsswgs = (value)->rValue);
    ((mod)->BSIM4xtsswgsGiven = static_cast<unsigned int>(1));
    break;
    case (914):
      ((mod)->BSIM4xtsswgd = (value)->rValue);
    ((mod)->BSIM4xtsswgdGiven = static_cast<unsigned int>(1));
    break;
    case (915):
      ((mod)->BSIM4tnjts = (value)->rValue);
    ((mod)->BSIM4tnjtsGiven = static_cast<unsigned int>(1));
    break;
    case (916):
      ((mod)->BSIM4tnjtssw = (value)->rValue);
    ((mod)->BSIM4tnjtsswGiven = static_cast<unsigned int>(1));
    break;
    case (917):
      ((mod)->BSIM4tnjtsswg = (value)->rValue);
    ((mod)->BSIM4tnjtsswgGiven = static_cast<unsigned int>(1));
    break;
    case (918):
      ((mod)->BSIM4vtss = (value)->rValue);
    ((mod)->BSIM4vtssGiven = static_cast<unsigned int>(1));
    break;
    case (919):
      ((mod)->BSIM4vtsd = (value)->rValue);
    ((mod)->BSIM4vtsdGiven = static_cast<unsigned int>(1));
    break;
    case (920):
      ((mod)->BSIM4vtssws = (value)->rValue);
    ((mod)->BSIM4vtsswsGiven = static_cast<unsigned int>(1));
    break;
    case (921):
      ((mod)->BSIM4vtsswd = (value)->rValue);
    ((mod)->BSIM4vtsswdGiven = static_cast<unsigned int>(1));
    break;
    case (922):
      ((mod)->BSIM4vtsswgs = (value)->rValue);
    ((mod)->BSIM4vtsswgsGiven = static_cast<unsigned int>(1));
    break;
    case (923):
      ((mod)->BSIM4vtsswgd = (value)->rValue);
    ((mod)->BSIM4vtsswgdGiven = static_cast<unsigned int>(1));
    break;
    case (200):
      ((mod)->BSIM4vfb = (value)->rValue);
    ((mod)->BSIM4vfbGiven = static_cast<unsigned int>(1));
    break;
    case (209):
      ((mod)->BSIM4gbmin = (value)->rValue);
    ((mod)->BSIM4gbminGiven = static_cast<unsigned int>(1));
    break;
    case (210):
      ((mod)->BSIM4rbdb = (value)->rValue);
    ((mod)->BSIM4rbdbGiven = static_cast<unsigned int>(1));
    break;
    case (212):
      ((mod)->BSIM4rbpb = (value)->rValue);
    ((mod)->BSIM4rbpbGiven = static_cast<unsigned int>(1));
    break;
    case (211):
      ((mod)->BSIM4rbsb = (value)->rValue);
    ((mod)->BSIM4rbsbGiven = static_cast<unsigned int>(1));
    break;
    case (213):
      ((mod)->BSIM4rbps = (value)->rValue);
    ((mod)->BSIM4rbpsGiven = static_cast<unsigned int>(1));
    break;
    case (214):
      ((mod)->BSIM4rbpd = (value)->rValue);
    ((mod)->BSIM4rbpdGiven = static_cast<unsigned int>(1));
    break;
    case (1101):
      ((mod)->BSIM4rbps0 = (value)->rValue);
    ((mod)->BSIM4rbps0Given = static_cast<unsigned int>(1));
    break;
    case (1102):
      ((mod)->BSIM4rbpsl = (value)->rValue);
    ((mod)->BSIM4rbpslGiven = static_cast<unsigned int>(1));
    break;
    case (1103):
      ((mod)->BSIM4rbpsw = (value)->rValue);
    ((mod)->BSIM4rbpswGiven = static_cast<unsigned int>(1));
    break;
    case (1104):
      ((mod)->BSIM4rbpsnf = (value)->rValue);
    ((mod)->BSIM4rbpsnfGiven = static_cast<unsigned int>(1));
    break;
    case (1105):
      ((mod)->BSIM4rbpd0 = (value)->rValue);
    ((mod)->BSIM4rbpd0Given = static_cast<unsigned int>(1));
    break;
    case (1106):
      ((mod)->BSIM4rbpdl = (value)->rValue);
    ((mod)->BSIM4rbpdlGiven = static_cast<unsigned int>(1));
    break;
    case (1107):
      ((mod)->BSIM4rbpdw = (value)->rValue);
    ((mod)->BSIM4rbpdwGiven = static_cast<unsigned int>(1));
    break;
    case (1108):
      ((mod)->BSIM4rbpdnf = (value)->rValue);
    ((mod)->BSIM4rbpdnfGiven = static_cast<unsigned int>(1));
    break;
    case (1109):
      ((mod)->BSIM4rbpbx0 = (value)->rValue);
    ((mod)->BSIM4rbpbx0Given = static_cast<unsigned int>(1));
    break;
    case (1110):
      ((mod)->BSIM4rbpbxl = (value)->rValue);
    ((mod)->BSIM4rbpbxlGiven = static_cast<unsigned int>(1));
    break;
    case (1111):
      ((mod)->BSIM4rbpbxw = (value)->rValue);
    ((mod)->BSIM4rbpbxwGiven = static_cast<unsigned int>(1));
    break;
    case (1112):
      ((mod)->BSIM4rbpbxnf = (value)->rValue);
    ((mod)->BSIM4rbpbxnfGiven = static_cast<unsigned int>(1));
    break;
    case (1113):
      ((mod)->BSIM4rbpby0 = (value)->rValue);
    ((mod)->BSIM4rbpby0Given = static_cast<unsigned int>(1));
    break;
    case (1114):
      ((mod)->BSIM4rbpbyl = (value)->rValue);
    ((mod)->BSIM4rbpbylGiven = static_cast<unsigned int>(1));
    break;
    case (1115):
      ((mod)->BSIM4rbpbyw = (value)->rValue);
    ((mod)->BSIM4rbpbywGiven = static_cast<unsigned int>(1));
    break;
    case (1116):
      ((mod)->BSIM4rbpbynf = (value)->rValue);
    ((mod)->BSIM4rbpbynfGiven = static_cast<unsigned int>(1));
    break;
    case (1117):
      ((mod)->BSIM4rbsbx0 = (value)->rValue);
    ((mod)->BSIM4rbsbx0Given = static_cast<unsigned int>(1));
    break;
    case (1118):
      ((mod)->BSIM4rbsby0 = (value)->rValue);
    ((mod)->BSIM4rbsby0Given = static_cast<unsigned int>(1));
    break;
    case (1119):
      ((mod)->BSIM4rbdbx0 = (value)->rValue);
    ((mod)->BSIM4rbdbx0Given = static_cast<unsigned int>(1));
    break;
    case (1120):
      ((mod)->BSIM4rbdby0 = (value)->rValue);
    ((mod)->BSIM4rbdby0Given = static_cast<unsigned int>(1));
    break;
    case (1121):
      ((mod)->BSIM4rbsdbxl = (value)->rValue);
    ((mod)->BSIM4rbsdbxlGiven = static_cast<unsigned int>(1));
    break;
    case (1122):
      ((mod)->BSIM4rbsdbxw = (value)->rValue);
    ((mod)->BSIM4rbsdbxwGiven = static_cast<unsigned int>(1));
    break;
    case (1123):
      ((mod)->BSIM4rbsdbxnf = (value)->rValue);
    ((mod)->BSIM4rbsdbxnfGiven = static_cast<unsigned int>(1));
    break;
    case (1124):
      ((mod)->BSIM4rbsdbyl = (value)->rValue);
    ((mod)->BSIM4rbsdbylGiven = static_cast<unsigned int>(1));
    break;
    case (1125):
      ((mod)->BSIM4rbsdbyw = (value)->rValue);
    ((mod)->BSIM4rbsdbywGiven = static_cast<unsigned int>(1));
    break;
    case (1126):
      ((mod)->BSIM4rbsdbynf = (value)->rValue);
    ((mod)->BSIM4rbsdbynfGiven = static_cast<unsigned int>(1));
    break;
    case (186):
      ((mod)->BSIM4cgsl = (value)->rValue);
    ((mod)->BSIM4cgslGiven = static_cast<unsigned int>(1));
    break;
    case (187):
      ((mod)->BSIM4cgdl = (value)->rValue);
    ((mod)->BSIM4cgdlGiven = static_cast<unsigned int>(1));
    break;
    case (188):
      ((mod)->BSIM4ckappas = (value)->rValue);
    ((mod)->BSIM4ckappasGiven = static_cast<unsigned int>(1));
    break;
    case (257):
      ((mod)->BSIM4ckappad = (value)->rValue);
    ((mod)->BSIM4ckappadGiven = static_cast<unsigned int>(1));
    break;
    case (189):
      ((mod)->BSIM4cf = (value)->rValue);
    ((mod)->BSIM4cfGiven = static_cast<unsigned int>(1));
    break;
    case (190):
      ((mod)->BSIM4clc = (value)->rValue);
    ((mod)->BSIM4clcGiven = static_cast<unsigned int>(1));
    break;
    case (191):
      ((mod)->BSIM4cle = (value)->rValue);
    ((mod)->BSIM4cleGiven = static_cast<unsigned int>(1));
    break;
    case (865):
      ((mod)->BSIM4dwc = (value)->rValue);
    ((mod)->BSIM4dwcGiven = static_cast<unsigned int>(1));
    break;
    case (866):
      ((mod)->BSIM4dlc = (value)->rValue);
    ((mod)->BSIM4dlcGiven = static_cast<unsigned int>(1));
    break;
    case (868):
      ((mod)->BSIM4xw = (value)->rValue);
    ((mod)->BSIM4xwGiven = static_cast<unsigned int>(1));
    break;
    case (867):
      ((mod)->BSIM4xl = (value)->rValue);
    ((mod)->BSIM4xlGiven = static_cast<unsigned int>(1));
    break;
    case (899):
      ((mod)->BSIM4dlcig = (value)->rValue);
    ((mod)->BSIM4dlcigGiven = static_cast<unsigned int>(1));
    break;
    case (885):
      ((mod)->BSIM4dwj = (value)->rValue);
    ((mod)->BSIM4dwjGiven = static_cast<unsigned int>(1));
    break;
    case (194):
      ((mod)->BSIM4vfbcv = (value)->rValue);
    ((mod)->BSIM4vfbcvGiven = static_cast<unsigned int>(1));
    break;
    case (195):
      ((mod)->BSIM4acde = (value)->rValue);
    ((mod)->BSIM4acdeGiven = static_cast<unsigned int>(1));
    break;
    case (196):
      ((mod)->BSIM4moin = (value)->rValue);
    ((mod)->BSIM4moinGiven = static_cast<unsigned int>(1));
    break;
    case (197):
      ((mod)->BSIM4noff = (value)->rValue);
    ((mod)->BSIM4noffGiven = static_cast<unsigned int>(1));
    break;
    case (208):
      ((mod)->BSIM4voffcv = (value)->rValue);
    ((mod)->BSIM4voffcvGiven = static_cast<unsigned int>(1));
    break;
    case (215):
      ((mod)->BSIM4dmcg = (value)->rValue);
    ((mod)->BSIM4dmcgGiven = static_cast<unsigned int>(1));
    break;
    case (216):
      ((mod)->BSIM4dmci = (value)->rValue);
    ((mod)->BSIM4dmciGiven = static_cast<unsigned int>(1));
    break;
    case (217):
      ((mod)->BSIM4dmdg = (value)->rValue);
    ((mod)->BSIM4dmdgGiven = static_cast<unsigned int>(1));
    break;
    case (258):
      ((mod)->BSIM4dmcgt = (value)->rValue);
    ((mod)->BSIM4dmcgtGiven = static_cast<unsigned int>(1));
    break;
    case (218):
      ((mod)->BSIM4xgw = (value)->rValue);
    ((mod)->BSIM4xgwGiven = static_cast<unsigned int>(1));
    break;
    case (219):
      ((mod)->BSIM4xgl = (value)->rValue);
    ((mod)->BSIM4xglGiven = static_cast<unsigned int>(1));
    break;
    case (220):
      ((mod)->BSIM4rshg = (value)->rValue);
    ((mod)->BSIM4rshgGiven = static_cast<unsigned int>(1));
    break;
    case (221):
      ((mod)->BSIM4ngcon = (value)->rValue);
    ((mod)->BSIM4ngconGiven = static_cast<unsigned int>(1));
    break;
    case (202):
      ((mod)->BSIM4tcj = (value)->rValue);
    ((mod)->BSIM4tcjGiven = static_cast<unsigned int>(1));
    break;
    case (205):
      ((mod)->BSIM4tpb = (value)->rValue);
    ((mod)->BSIM4tpbGiven = static_cast<unsigned int>(1));
    break;
    case (203):
      ((mod)->BSIM4tcjsw = (value)->rValue);
    ((mod)->BSIM4tcjswGiven = static_cast<unsigned int>(1));
    break;
    case (206):
      ((mod)->BSIM4tpbsw = (value)->rValue);
    ((mod)->BSIM4tpbswGiven = static_cast<unsigned int>(1));
    break;
    case (204):
      ((mod)->BSIM4tcjswg = (value)->rValue);
    ((mod)->BSIM4tcjswgGiven = static_cast<unsigned int>(1));
    break;
    case (207):
      ((mod)->BSIM4tpbswg = (value)->rValue);
    ((mod)->BSIM4tpbswgGiven = static_cast<unsigned int>(1));
    break;
    case (301):
      ((mod)->BSIM4lcdsc = (value)->rValue);
    ((mod)->BSIM4lcdscGiven = static_cast<unsigned int>(1));
    break;
    case (302):
      ((mod)->BSIM4lcdscb = (value)->rValue);
    ((mod)->BSIM4lcdscbGiven = static_cast<unsigned int>(1));
    break;
    case (377):
      ((mod)->BSIM4lcdscd = (value)->rValue);
    ((mod)->BSIM4lcdscdGiven = static_cast<unsigned int>(1));
    break;
    case (303):
      ((mod)->BSIM4lcit = (value)->rValue);
    ((mod)->BSIM4lcitGiven = static_cast<unsigned int>(1));
    break;
    case (304):
      ((mod)->BSIM4lnfactor = (value)->rValue);
    ((mod)->BSIM4lnfactorGiven = static_cast<unsigned int>(1));
    break;
    case (305):
      ((mod)->BSIM4lxj = (value)->rValue);
    ((mod)->BSIM4lxjGiven = static_cast<unsigned int>(1));
    break;
    case (306):
      ((mod)->BSIM4lvsat = (value)->rValue);
    ((mod)->BSIM4lvsatGiven = static_cast<unsigned int>(1));
    break;
    case (308):
      ((mod)->BSIM4la0 = (value)->rValue);
    ((mod)->BSIM4la0Given = static_cast<unsigned int>(1));
    break;
    case (378):
      ((mod)->BSIM4lags = (value)->rValue);
    ((mod)->BSIM4lagsGiven = static_cast<unsigned int>(1));
    break;
    case (309):
      ((mod)->BSIM4la1 = (value)->rValue);
    ((mod)->BSIM4la1Given = static_cast<unsigned int>(1));
    break;
    case (310):
      ((mod)->BSIM4la2 = (value)->rValue);
    ((mod)->BSIM4la2Given = static_cast<unsigned int>(1));
    break;
    case (307):
      ((mod)->BSIM4lat = (value)->rValue);
    ((mod)->BSIM4latGiven = static_cast<unsigned int>(1));
    break;
    case (311):
      ((mod)->BSIM4lketa = (value)->rValue);
    ((mod)->BSIM4lketaGiven = static_cast<unsigned int>(1));
    break;
    case (312):
      ((mod)->BSIM4lnsub = (value)->rValue);
    ((mod)->BSIM4lnsubGiven = static_cast<unsigned int>(1));
    break;
    case (313):
      ((mod)->BSIM4lndep = (value)->rValue);
    ((mod)->BSIM4lndepGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4lndep, replayContext.literal(0x1.5af1d78b58c40p+66), 2226))     ((mod)->BSIM4lndep = replayContext.mul((mod)->BSIM4lndep, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2227));
    break;
    case (414):
      ((mod)->BSIM4lnsd = (value)->rValue);
    ((mod)->BSIM4lnsdGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4lnsd, replayContext.literal(0x1.52d02c7e14af6p+76), 2228))     ((mod)->BSIM4lnsd = replayContext.mul((mod)->BSIM4lnsd, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2229));
    break;
    case (315):
      ((mod)->BSIM4lngate = (value)->rValue);
    ((mod)->BSIM4lngateGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4lngate, replayContext.literal(0x1.52d02c7e14af6p+76), 2230))     ((mod)->BSIM4lngate = replayContext.mul((mod)->BSIM4lngate, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2231));
    break;
    case (316):
      ((mod)->BSIM4lgamma1 = (value)->rValue);
    ((mod)->BSIM4lgamma1Given = static_cast<unsigned int>(1));
    break;
    case (317):
      ((mod)->BSIM4lgamma2 = (value)->rValue);
    ((mod)->BSIM4lgamma2Given = static_cast<unsigned int>(1));
    break;
    case (318):
      ((mod)->BSIM4lvbx = (value)->rValue);
    ((mod)->BSIM4lvbxGiven = static_cast<unsigned int>(1));
    break;
    case (320):
      ((mod)->BSIM4lvbm = (value)->rValue);
    ((mod)->BSIM4lvbmGiven = static_cast<unsigned int>(1));
    break;
    case (322):
      ((mod)->BSIM4lxt = (value)->rValue);
    ((mod)->BSIM4lxtGiven = static_cast<unsigned int>(1));
    break;
    case (325):
      ((mod)->BSIM4lk1 = (value)->rValue);
    ((mod)->BSIM4lk1Given = static_cast<unsigned int>(1));
    break;
    case (326):
      ((mod)->BSIM4lkt1 = (value)->rValue);
    ((mod)->BSIM4lkt1Given = static_cast<unsigned int>(1));
    break;
    case (327):
      ((mod)->BSIM4lkt1l = (value)->rValue);
    ((mod)->BSIM4lkt1lGiven = static_cast<unsigned int>(1));
    break;
    case (329):
      ((mod)->BSIM4lkt2 = (value)->rValue);
    ((mod)->BSIM4lkt2Given = static_cast<unsigned int>(1));
    break;
    case (328):
      ((mod)->BSIM4lk2 = (value)->rValue);
    ((mod)->BSIM4lk2Given = static_cast<unsigned int>(1));
    break;
    case (330):
      ((mod)->BSIM4lk3 = (value)->rValue);
    ((mod)->BSIM4lk3Given = static_cast<unsigned int>(1));
    break;
    case (331):
      ((mod)->BSIM4lk3b = (value)->rValue);
    ((mod)->BSIM4lk3bGiven = static_cast<unsigned int>(1));
    break;
    case (333):
      ((mod)->BSIM4llpe0 = (value)->rValue);
    ((mod)->BSIM4llpe0Given = static_cast<unsigned int>(1));
    break;
    case (407):
      ((mod)->BSIM4llpeb = (value)->rValue);
    ((mod)->BSIM4llpebGiven = static_cast<unsigned int>(1));
    break;
    case (408):
      ((mod)->BSIM4ldvtp0 = (value)->rValue);
    ((mod)->BSIM4ldvtp0Given = static_cast<unsigned int>(1));
    break;
    case (409):
      ((mod)->BSIM4ldvtp1 = (value)->rValue);
    ((mod)->BSIM4ldvtp1Given = static_cast<unsigned int>(1));
    break;
    case (332):
      ((mod)->BSIM4lw0 = (value)->rValue);
    ((mod)->BSIM4lw0Given = static_cast<unsigned int>(1));
    break;
    case (334):
      ((mod)->BSIM4ldvt0 = (value)->rValue);
    ((mod)->BSIM4ldvt0Given = static_cast<unsigned int>(1));
    break;
    case (335):
      ((mod)->BSIM4ldvt1 = (value)->rValue);
    ((mod)->BSIM4ldvt1Given = static_cast<unsigned int>(1));
    break;
    case (336):
      ((mod)->BSIM4ldvt2 = (value)->rValue);
    ((mod)->BSIM4ldvt2Given = static_cast<unsigned int>(1));
    break;
    case (337):
      ((mod)->BSIM4ldvt0w = (value)->rValue);
    ((mod)->BSIM4ldvt0wGiven = static_cast<unsigned int>(1));
    break;
    case (338):
      ((mod)->BSIM4ldvt1w = (value)->rValue);
    ((mod)->BSIM4ldvt1wGiven = static_cast<unsigned int>(1));
    break;
    case (339):
      ((mod)->BSIM4ldvt2w = (value)->rValue);
    ((mod)->BSIM4ldvt2wGiven = static_cast<unsigned int>(1));
    break;
    case (340):
      ((mod)->BSIM4ldrout = (value)->rValue);
    ((mod)->BSIM4ldroutGiven = static_cast<unsigned int>(1));
    break;
    case (341):
      ((mod)->BSIM4ldsub = (value)->rValue);
    ((mod)->BSIM4ldsubGiven = static_cast<unsigned int>(1));
    break;
    case (342):
      ((mod)->BSIM4lvth0 = (value)->rValue);
    ((mod)->BSIM4lvth0Given = static_cast<unsigned int>(1));
    break;
    case (343):
      ((mod)->BSIM4lua = (value)->rValue);
    ((mod)->BSIM4luaGiven = static_cast<unsigned int>(1));
    break;
    case (344):
      ((mod)->BSIM4lua1 = (value)->rValue);
    ((mod)->BSIM4lua1Given = static_cast<unsigned int>(1));
    break;
    case (345):
      ((mod)->BSIM4lub = (value)->rValue);
    ((mod)->BSIM4lubGiven = static_cast<unsigned int>(1));
    break;
    case (346):
      ((mod)->BSIM4lub1 = (value)->rValue);
    ((mod)->BSIM4lub1Given = static_cast<unsigned int>(1));
    break;
    case (347):
      ((mod)->BSIM4luc = (value)->rValue);
    ((mod)->BSIM4lucGiven = static_cast<unsigned int>(1));
    break;
    case (348):
      ((mod)->BSIM4luc1 = (value)->rValue);
    ((mod)->BSIM4luc1Given = static_cast<unsigned int>(1));
    break;
    case (349):
      ((mod)->BSIM4lu0 = (value)->rValue);
    ((mod)->BSIM4lu0Given = static_cast<unsigned int>(1));
    break;
    case (350):
      ((mod)->BSIM4lute = (value)->rValue);
    ((mod)->BSIM4luteGiven = static_cast<unsigned int>(1));
    break;
    case (351):
      ((mod)->BSIM4lvoff = (value)->rValue);
    ((mod)->BSIM4lvoffGiven = static_cast<unsigned int>(1));
    break;
    case (1051):
      ((mod)->BSIM4ltvoff = (value)->rValue);
    ((mod)->BSIM4ltvoffGiven = static_cast<unsigned int>(1));
    break;
    case (403):
      ((mod)->BSIM4lminv = (value)->rValue);
    ((mod)->BSIM4lminvGiven = static_cast<unsigned int>(1));
    break;
    case (406):
      ((mod)->BSIM4lfprout = (value)->rValue);
    ((mod)->BSIM4lfproutGiven = static_cast<unsigned int>(1));
    break;
    case (404):
      ((mod)->BSIM4lpdits = (value)->rValue);
    ((mod)->BSIM4lpditsGiven = static_cast<unsigned int>(1));
    break;
    case (405):
      ((mod)->BSIM4lpditsd = (value)->rValue);
    ((mod)->BSIM4lpditsdGiven = static_cast<unsigned int>(1));
    break;
    case (352):
      ((mod)->BSIM4ldelta = (value)->rValue);
    ((mod)->BSIM4ldeltaGiven = static_cast<unsigned int>(1));
    break;
    case (353):
      ((mod)->BSIM4lrdsw = (value)->rValue);
    ((mod)->BSIM4lrdswGiven = static_cast<unsigned int>(1));
    break;
    case (413):
      ((mod)->BSIM4lrdw = (value)->rValue);
    ((mod)->BSIM4lrdwGiven = static_cast<unsigned int>(1));
    break;
    case (412):
      ((mod)->BSIM4lrsw = (value)->rValue);
    ((mod)->BSIM4lrswGiven = static_cast<unsigned int>(1));
    break;
    case (376):
      ((mod)->BSIM4lprwb = (value)->rValue);
    ((mod)->BSIM4lprwbGiven = static_cast<unsigned int>(1));
    break;
    case (375):
      ((mod)->BSIM4lprwg = (value)->rValue);
    ((mod)->BSIM4lprwgGiven = static_cast<unsigned int>(1));
    break;
    case (354):
      ((mod)->BSIM4lprt = (value)->rValue);
    ((mod)->BSIM4lprtGiven = static_cast<unsigned int>(1));
    break;
    case (357):
      ((mod)->BSIM4leta0 = (value)->rValue);
    ((mod)->BSIM4leta0Given = static_cast<unsigned int>(1));
    break;
    case (358):
      ((mod)->BSIM4letab = (value)->rValue);
    ((mod)->BSIM4letabGiven = static_cast<unsigned int>(1));
    break;
    case (359):
      ((mod)->BSIM4lpclm = (value)->rValue);
    ((mod)->BSIM4lpclmGiven = static_cast<unsigned int>(1));
    break;
    case (360):
      ((mod)->BSIM4lpdibl1 = (value)->rValue);
    ((mod)->BSIM4lpdibl1Given = static_cast<unsigned int>(1));
    break;
    case (361):
      ((mod)->BSIM4lpdibl2 = (value)->rValue);
    ((mod)->BSIM4lpdibl2Given = static_cast<unsigned int>(1));
    break;
    case (374):
      ((mod)->BSIM4lpdiblb = (value)->rValue);
    ((mod)->BSIM4lpdiblbGiven = static_cast<unsigned int>(1));
    break;
    case (362):
      ((mod)->BSIM4lpscbe1 = (value)->rValue);
    ((mod)->BSIM4lpscbe1Given = static_cast<unsigned int>(1));
    break;
    case (363):
      ((mod)->BSIM4lpscbe2 = (value)->rValue);
    ((mod)->BSIM4lpscbe2Given = static_cast<unsigned int>(1));
    break;
    case (364):
      ((mod)->BSIM4lpvag = (value)->rValue);
    ((mod)->BSIM4lpvagGiven = static_cast<unsigned int>(1));
    break;
    case (365):
      ((mod)->BSIM4lwr = (value)->rValue);
    ((mod)->BSIM4lwrGiven = static_cast<unsigned int>(1));
    break;
    case (366):
      ((mod)->BSIM4ldwg = (value)->rValue);
    ((mod)->BSIM4ldwgGiven = static_cast<unsigned int>(1));
    break;
    case (367):
      ((mod)->BSIM4ldwb = (value)->rValue);
    ((mod)->BSIM4ldwbGiven = static_cast<unsigned int>(1));
    break;
    case (368):
      ((mod)->BSIM4lb0 = (value)->rValue);
    ((mod)->BSIM4lb0Given = static_cast<unsigned int>(1));
    break;
    case (369):
      ((mod)->BSIM4lb1 = (value)->rValue);
    ((mod)->BSIM4lb1Given = static_cast<unsigned int>(1));
    break;
    case (370):
      ((mod)->BSIM4lalpha0 = (value)->rValue);
    ((mod)->BSIM4lalpha0Given = static_cast<unsigned int>(1));
    break;
    case (394):
      ((mod)->BSIM4lalpha1 = (value)->rValue);
    ((mod)->BSIM4lalpha1Given = static_cast<unsigned int>(1));
    break;
    case (371):
      ((mod)->BSIM4lbeta0 = (value)->rValue);
    ((mod)->BSIM4lbeta0Given = static_cast<unsigned int>(1));
    break;
    case (397):
      ((mod)->BSIM4lagidl = (value)->rValue);
    ((mod)->BSIM4lagidlGiven = static_cast<unsigned int>(1));
    break;
    case (398):
      ((mod)->BSIM4lbgidl = (value)->rValue);
    ((mod)->BSIM4lbgidlGiven = static_cast<unsigned int>(1));
    break;
    case (410):
      ((mod)->BSIM4lcgidl = (value)->rValue);
    ((mod)->BSIM4lcgidlGiven = static_cast<unsigned int>(1));
    break;
    case (411):
      ((mod)->BSIM4lphin = (value)->rValue);
    ((mod)->BSIM4lphinGiven = static_cast<unsigned int>(1));
    break;
    case (399):
      ((mod)->BSIM4legidl = (value)->rValue);
    ((mod)->BSIM4legidlGiven = static_cast<unsigned int>(1));
    break;
    case (416):
      ((mod)->BSIM4laigc = (value)->rValue);
    ((mod)->BSIM4laigcGiven = static_cast<unsigned int>(1));
    break;
    case (417):
      ((mod)->BSIM4lbigc = (value)->rValue);
    ((mod)->BSIM4lbigcGiven = static_cast<unsigned int>(1));
    break;
    case (418):
      ((mod)->BSIM4lcigc = (value)->rValue);
    ((mod)->BSIM4lcigcGiven = static_cast<unsigned int>(1));
    break;
    case (432):
      ((mod)->BSIM4laigsd = (value)->rValue);
    ((mod)->BSIM4laigsdGiven = static_cast<unsigned int>(1));
    break;
    case (433):
      ((mod)->BSIM4lbigsd = (value)->rValue);
    ((mod)->BSIM4lbigsdGiven = static_cast<unsigned int>(1));
    break;
    case (434):
      ((mod)->BSIM4lcigsd = (value)->rValue);
    ((mod)->BSIM4lcigsdGiven = static_cast<unsigned int>(1));
    break;
    case (419):
      ((mod)->BSIM4laigbacc = (value)->rValue);
    ((mod)->BSIM4laigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (420):
      ((mod)->BSIM4lbigbacc = (value)->rValue);
    ((mod)->BSIM4lbigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (421):
      ((mod)->BSIM4lcigbacc = (value)->rValue);
    ((mod)->BSIM4lcigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (422):
      ((mod)->BSIM4laigbinv = (value)->rValue);
    ((mod)->BSIM4laigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (423):
      ((mod)->BSIM4lbigbinv = (value)->rValue);
    ((mod)->BSIM4lbigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (424):
      ((mod)->BSIM4lcigbinv = (value)->rValue);
    ((mod)->BSIM4lcigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (425):
      ((mod)->BSIM4lnigc = (value)->rValue);
    ((mod)->BSIM4lnigcGiven = static_cast<unsigned int>(1));
    break;
    case (427):
      ((mod)->BSIM4lnigbinv = (value)->rValue);
    ((mod)->BSIM4lnigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (426):
      ((mod)->BSIM4lnigbacc = (value)->rValue);
    ((mod)->BSIM4lnigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (428):
      ((mod)->BSIM4lntox = (value)->rValue);
    ((mod)->BSIM4lntoxGiven = static_cast<unsigned int>(1));
    break;
    case (429):
      ((mod)->BSIM4leigbinv = (value)->rValue);
    ((mod)->BSIM4leigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (430):
      ((mod)->BSIM4lpigcd = (value)->rValue);
    ((mod)->BSIM4lpigcdGiven = static_cast<unsigned int>(1));
    break;
    case (431):
      ((mod)->BSIM4lpoxedge = (value)->rValue);
    ((mod)->BSIM4lpoxedgeGiven = static_cast<unsigned int>(1));
    break;
    case (400):
      ((mod)->BSIM4lxrcrg1 = (value)->rValue);
    ((mod)->BSIM4lxrcrg1Given = static_cast<unsigned int>(1));
    break;
    case (401):
      ((mod)->BSIM4lxrcrg2 = (value)->rValue);
    ((mod)->BSIM4lxrcrg2Given = static_cast<unsigned int>(1));
    break;
    case (435):
      ((mod)->BSIM4llambda = (value)->rValue);
    ((mod)->BSIM4llambdaGiven = static_cast<unsigned int>(1));
    break;
    case (436):
      ((mod)->BSIM4lvtl = (value)->rValue);
    ((mod)->BSIM4lvtlGiven = static_cast<unsigned int>(1));
    break;
    case (437):
      ((mod)->BSIM4lxn = (value)->rValue);
    ((mod)->BSIM4lxnGiven = static_cast<unsigned int>(1));
    break;
    case (438):
      ((mod)->BSIM4lvfbsdoff = (value)->rValue);
    ((mod)->BSIM4lvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (1052):
      ((mod)->BSIM4ltvfbsdoff = (value)->rValue);
    ((mod)->BSIM4ltvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (402):
      ((mod)->BSIM4leu = (value)->rValue);
    ((mod)->BSIM4leuGiven = static_cast<unsigned int>(1));
    break;
    case (395):
      ((mod)->BSIM4lvfb = (value)->rValue);
    ((mod)->BSIM4lvfbGiven = static_cast<unsigned int>(1));
    break;
    case (383):
      ((mod)->BSIM4lcgsl = (value)->rValue);
    ((mod)->BSIM4lcgslGiven = static_cast<unsigned int>(1));
    break;
    case (384):
      ((mod)->BSIM4lcgdl = (value)->rValue);
    ((mod)->BSIM4lcgdlGiven = static_cast<unsigned int>(1));
    break;
    case (385):
      ((mod)->BSIM4lckappas = (value)->rValue);
    ((mod)->BSIM4lckappasGiven = static_cast<unsigned int>(1));
    break;
    case (415):
      ((mod)->BSIM4lckappad = (value)->rValue);
    ((mod)->BSIM4lckappadGiven = static_cast<unsigned int>(1));
    break;
    case (386):
      ((mod)->BSIM4lcf = (value)->rValue);
    ((mod)->BSIM4lcfGiven = static_cast<unsigned int>(1));
    break;
    case (387):
      ((mod)->BSIM4lclc = (value)->rValue);
    ((mod)->BSIM4lclcGiven = static_cast<unsigned int>(1));
    break;
    case (388):
      ((mod)->BSIM4lcle = (value)->rValue);
    ((mod)->BSIM4lcleGiven = static_cast<unsigned int>(1));
    break;
    case (389):
      ((mod)->BSIM4lvfbcv = (value)->rValue);
    ((mod)->BSIM4lvfbcvGiven = static_cast<unsigned int>(1));
    break;
    case (390):
      ((mod)->BSIM4lacde = (value)->rValue);
    ((mod)->BSIM4lacdeGiven = static_cast<unsigned int>(1));
    break;
    case (391):
      ((mod)->BSIM4lmoin = (value)->rValue);
    ((mod)->BSIM4lmoinGiven = static_cast<unsigned int>(1));
    break;
    case (392):
      ((mod)->BSIM4lnoff = (value)->rValue);
    ((mod)->BSIM4lnoffGiven = static_cast<unsigned int>(1));
    break;
    case (396):
      ((mod)->BSIM4lvoffcv = (value)->rValue);
    ((mod)->BSIM4lvoffcvGiven = static_cast<unsigned int>(1));
    break;
    case (481):
      ((mod)->BSIM4wcdsc = (value)->rValue);
    ((mod)->BSIM4wcdscGiven = static_cast<unsigned int>(1));
    break;
    case (482):
      ((mod)->BSIM4wcdscb = (value)->rValue);
    ((mod)->BSIM4wcdscbGiven = static_cast<unsigned int>(1));
    break;
    case (557):
      ((mod)->BSIM4wcdscd = (value)->rValue);
    ((mod)->BSIM4wcdscdGiven = static_cast<unsigned int>(1));
    break;
    case (483):
      ((mod)->BSIM4wcit = (value)->rValue);
    ((mod)->BSIM4wcitGiven = static_cast<unsigned int>(1));
    break;
    case (484):
      ((mod)->BSIM4wnfactor = (value)->rValue);
    ((mod)->BSIM4wnfactorGiven = static_cast<unsigned int>(1));
    break;
    case (485):
      ((mod)->BSIM4wxj = (value)->rValue);
    ((mod)->BSIM4wxjGiven = static_cast<unsigned int>(1));
    break;
    case (486):
      ((mod)->BSIM4wvsat = (value)->rValue);
    ((mod)->BSIM4wvsatGiven = static_cast<unsigned int>(1));
    break;
    case (488):
      ((mod)->BSIM4wa0 = (value)->rValue);
    ((mod)->BSIM4wa0Given = static_cast<unsigned int>(1));
    break;
    case (558):
      ((mod)->BSIM4wags = (value)->rValue);
    ((mod)->BSIM4wagsGiven = static_cast<unsigned int>(1));
    break;
    case (489):
      ((mod)->BSIM4wa1 = (value)->rValue);
    ((mod)->BSIM4wa1Given = static_cast<unsigned int>(1));
    break;
    case (490):
      ((mod)->BSIM4wa2 = (value)->rValue);
    ((mod)->BSIM4wa2Given = static_cast<unsigned int>(1));
    break;
    case (487):
      ((mod)->BSIM4wat = (value)->rValue);
    ((mod)->BSIM4watGiven = static_cast<unsigned int>(1));
    break;
    case (491):
      ((mod)->BSIM4wketa = (value)->rValue);
    ((mod)->BSIM4wketaGiven = static_cast<unsigned int>(1));
    break;
    case (492):
      ((mod)->BSIM4wnsub = (value)->rValue);
    ((mod)->BSIM4wnsubGiven = static_cast<unsigned int>(1));
    break;
    case (493):
      ((mod)->BSIM4wndep = (value)->rValue);
    ((mod)->BSIM4wndepGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4wndep, replayContext.literal(0x1.5af1d78b58c40p+66), 2232))     ((mod)->BSIM4wndep = replayContext.mul((mod)->BSIM4wndep, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2233));
    break;
    case (594):
      ((mod)->BSIM4wnsd = (value)->rValue);
    ((mod)->BSIM4wnsdGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4wnsd, replayContext.literal(0x1.52d02c7e14af6p+76), 2234))     ((mod)->BSIM4wnsd = replayContext.mul((mod)->BSIM4wnsd, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2235));
    break;
    case (495):
      ((mod)->BSIM4wngate = (value)->rValue);
    ((mod)->BSIM4wngateGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4wngate, replayContext.literal(0x1.52d02c7e14af6p+76), 2236))     ((mod)->BSIM4wngate = replayContext.mul((mod)->BSIM4wngate, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2237));
    break;
    case (496):
      ((mod)->BSIM4wgamma1 = (value)->rValue);
    ((mod)->BSIM4wgamma1Given = static_cast<unsigned int>(1));
    break;
    case (497):
      ((mod)->BSIM4wgamma2 = (value)->rValue);
    ((mod)->BSIM4wgamma2Given = static_cast<unsigned int>(1));
    break;
    case (498):
      ((mod)->BSIM4wvbx = (value)->rValue);
    ((mod)->BSIM4wvbxGiven = static_cast<unsigned int>(1));
    break;
    case (500):
      ((mod)->BSIM4wvbm = (value)->rValue);
    ((mod)->BSIM4wvbmGiven = static_cast<unsigned int>(1));
    break;
    case (502):
      ((mod)->BSIM4wxt = (value)->rValue);
    ((mod)->BSIM4wxtGiven = static_cast<unsigned int>(1));
    break;
    case (505):
      ((mod)->BSIM4wk1 = (value)->rValue);
    ((mod)->BSIM4wk1Given = static_cast<unsigned int>(1));
    break;
    case (506):
      ((mod)->BSIM4wkt1 = (value)->rValue);
    ((mod)->BSIM4wkt1Given = static_cast<unsigned int>(1));
    break;
    case (507):
      ((mod)->BSIM4wkt1l = (value)->rValue);
    ((mod)->BSIM4wkt1lGiven = static_cast<unsigned int>(1));
    break;
    case (509):
      ((mod)->BSIM4wkt2 = (value)->rValue);
    ((mod)->BSIM4wkt2Given = static_cast<unsigned int>(1));
    break;
    case (508):
      ((mod)->BSIM4wk2 = (value)->rValue);
    ((mod)->BSIM4wk2Given = static_cast<unsigned int>(1));
    break;
    case (510):
      ((mod)->BSIM4wk3 = (value)->rValue);
    ((mod)->BSIM4wk3Given = static_cast<unsigned int>(1));
    break;
    case (511):
      ((mod)->BSIM4wk3b = (value)->rValue);
    ((mod)->BSIM4wk3bGiven = static_cast<unsigned int>(1));
    break;
    case (513):
      ((mod)->BSIM4wlpe0 = (value)->rValue);
    ((mod)->BSIM4wlpe0Given = static_cast<unsigned int>(1));
    break;
    case (587):
      ((mod)->BSIM4wlpeb = (value)->rValue);
    ((mod)->BSIM4wlpebGiven = static_cast<unsigned int>(1));
    break;
    case (588):
      ((mod)->BSIM4wdvtp0 = (value)->rValue);
    ((mod)->BSIM4wdvtp0Given = static_cast<unsigned int>(1));
    break;
    case (589):
      ((mod)->BSIM4wdvtp1 = (value)->rValue);
    ((mod)->BSIM4wdvtp1Given = static_cast<unsigned int>(1));
    break;
    case (512):
      ((mod)->BSIM4ww0 = (value)->rValue);
    ((mod)->BSIM4ww0Given = static_cast<unsigned int>(1));
    break;
    case (514):
      ((mod)->BSIM4wdvt0 = (value)->rValue);
    ((mod)->BSIM4wdvt0Given = static_cast<unsigned int>(1));
    break;
    case (515):
      ((mod)->BSIM4wdvt1 = (value)->rValue);
    ((mod)->BSIM4wdvt1Given = static_cast<unsigned int>(1));
    break;
    case (516):
      ((mod)->BSIM4wdvt2 = (value)->rValue);
    ((mod)->BSIM4wdvt2Given = static_cast<unsigned int>(1));
    break;
    case (517):
      ((mod)->BSIM4wdvt0w = (value)->rValue);
    ((mod)->BSIM4wdvt0wGiven = static_cast<unsigned int>(1));
    break;
    case (518):
      ((mod)->BSIM4wdvt1w = (value)->rValue);
    ((mod)->BSIM4wdvt1wGiven = static_cast<unsigned int>(1));
    break;
    case (519):
      ((mod)->BSIM4wdvt2w = (value)->rValue);
    ((mod)->BSIM4wdvt2wGiven = static_cast<unsigned int>(1));
    break;
    case (520):
      ((mod)->BSIM4wdrout = (value)->rValue);
    ((mod)->BSIM4wdroutGiven = static_cast<unsigned int>(1));
    break;
    case (521):
      ((mod)->BSIM4wdsub = (value)->rValue);
    ((mod)->BSIM4wdsubGiven = static_cast<unsigned int>(1));
    break;
    case (522):
      ((mod)->BSIM4wvth0 = (value)->rValue);
    ((mod)->BSIM4wvth0Given = static_cast<unsigned int>(1));
    break;
    case (523):
      ((mod)->BSIM4wua = (value)->rValue);
    ((mod)->BSIM4wuaGiven = static_cast<unsigned int>(1));
    break;
    case (524):
      ((mod)->BSIM4wua1 = (value)->rValue);
    ((mod)->BSIM4wua1Given = static_cast<unsigned int>(1));
    break;
    case (525):
      ((mod)->BSIM4wub = (value)->rValue);
    ((mod)->BSIM4wubGiven = static_cast<unsigned int>(1));
    break;
    case (526):
      ((mod)->BSIM4wub1 = (value)->rValue);
    ((mod)->BSIM4wub1Given = static_cast<unsigned int>(1));
    break;
    case (527):
      ((mod)->BSIM4wuc = (value)->rValue);
    ((mod)->BSIM4wucGiven = static_cast<unsigned int>(1));
    break;
    case (528):
      ((mod)->BSIM4wuc1 = (value)->rValue);
    ((mod)->BSIM4wuc1Given = static_cast<unsigned int>(1));
    break;
    case (529):
      ((mod)->BSIM4wu0 = (value)->rValue);
    ((mod)->BSIM4wu0Given = static_cast<unsigned int>(1));
    break;
    case (530):
      ((mod)->BSIM4wute = (value)->rValue);
    ((mod)->BSIM4wuteGiven = static_cast<unsigned int>(1));
    break;
    case (531):
      ((mod)->BSIM4wvoff = (value)->rValue);
    ((mod)->BSIM4wvoffGiven = static_cast<unsigned int>(1));
    break;
    case (1053):
      ((mod)->BSIM4wtvoff = (value)->rValue);
    ((mod)->BSIM4wtvoffGiven = static_cast<unsigned int>(1));
    break;
    case (583):
      ((mod)->BSIM4wminv = (value)->rValue);
    ((mod)->BSIM4wminvGiven = static_cast<unsigned int>(1));
    break;
    case (586):
      ((mod)->BSIM4wfprout = (value)->rValue);
    ((mod)->BSIM4wfproutGiven = static_cast<unsigned int>(1));
    break;
    case (584):
      ((mod)->BSIM4wpdits = (value)->rValue);
    ((mod)->BSIM4wpditsGiven = static_cast<unsigned int>(1));
    break;
    case (585):
      ((mod)->BSIM4wpditsd = (value)->rValue);
    ((mod)->BSIM4wpditsdGiven = static_cast<unsigned int>(1));
    break;
    case (532):
      ((mod)->BSIM4wdelta = (value)->rValue);
    ((mod)->BSIM4wdeltaGiven = static_cast<unsigned int>(1));
    break;
    case (533):
      ((mod)->BSIM4wrdsw = (value)->rValue);
    ((mod)->BSIM4wrdswGiven = static_cast<unsigned int>(1));
    break;
    case (593):
      ((mod)->BSIM4wrdw = (value)->rValue);
    ((mod)->BSIM4wrdwGiven = static_cast<unsigned int>(1));
    break;
    case (592):
      ((mod)->BSIM4wrsw = (value)->rValue);
    ((mod)->BSIM4wrswGiven = static_cast<unsigned int>(1));
    break;
    case (556):
      ((mod)->BSIM4wprwb = (value)->rValue);
    ((mod)->BSIM4wprwbGiven = static_cast<unsigned int>(1));
    break;
    case (555):
      ((mod)->BSIM4wprwg = (value)->rValue);
    ((mod)->BSIM4wprwgGiven = static_cast<unsigned int>(1));
    break;
    case (534):
      ((mod)->BSIM4wprt = (value)->rValue);
    ((mod)->BSIM4wprtGiven = static_cast<unsigned int>(1));
    break;
    case (537):
      ((mod)->BSIM4weta0 = (value)->rValue);
    ((mod)->BSIM4weta0Given = static_cast<unsigned int>(1));
    break;
    case (538):
      ((mod)->BSIM4wetab = (value)->rValue);
    ((mod)->BSIM4wetabGiven = static_cast<unsigned int>(1));
    break;
    case (539):
      ((mod)->BSIM4wpclm = (value)->rValue);
    ((mod)->BSIM4wpclmGiven = static_cast<unsigned int>(1));
    break;
    case (540):
      ((mod)->BSIM4wpdibl1 = (value)->rValue);
    ((mod)->BSIM4wpdibl1Given = static_cast<unsigned int>(1));
    break;
    case (541):
      ((mod)->BSIM4wpdibl2 = (value)->rValue);
    ((mod)->BSIM4wpdibl2Given = static_cast<unsigned int>(1));
    break;
    case (554):
      ((mod)->BSIM4wpdiblb = (value)->rValue);
    ((mod)->BSIM4wpdiblbGiven = static_cast<unsigned int>(1));
    break;
    case (542):
      ((mod)->BSIM4wpscbe1 = (value)->rValue);
    ((mod)->BSIM4wpscbe1Given = static_cast<unsigned int>(1));
    break;
    case (543):
      ((mod)->BSIM4wpscbe2 = (value)->rValue);
    ((mod)->BSIM4wpscbe2Given = static_cast<unsigned int>(1));
    break;
    case (544):
      ((mod)->BSIM4wpvag = (value)->rValue);
    ((mod)->BSIM4wpvagGiven = static_cast<unsigned int>(1));
    break;
    case (545):
      ((mod)->BSIM4wwr = (value)->rValue);
    ((mod)->BSIM4wwrGiven = static_cast<unsigned int>(1));
    break;
    case (546):
      ((mod)->BSIM4wdwg = (value)->rValue);
    ((mod)->BSIM4wdwgGiven = static_cast<unsigned int>(1));
    break;
    case (547):
      ((mod)->BSIM4wdwb = (value)->rValue);
    ((mod)->BSIM4wdwbGiven = static_cast<unsigned int>(1));
    break;
    case (548):
      ((mod)->BSIM4wb0 = (value)->rValue);
    ((mod)->BSIM4wb0Given = static_cast<unsigned int>(1));
    break;
    case (549):
      ((mod)->BSIM4wb1 = (value)->rValue);
    ((mod)->BSIM4wb1Given = static_cast<unsigned int>(1));
    break;
    case (550):
      ((mod)->BSIM4walpha0 = (value)->rValue);
    ((mod)->BSIM4walpha0Given = static_cast<unsigned int>(1));
    break;
    case (574):
      ((mod)->BSIM4walpha1 = (value)->rValue);
    ((mod)->BSIM4walpha1Given = static_cast<unsigned int>(1));
    break;
    case (551):
      ((mod)->BSIM4wbeta0 = (value)->rValue);
    ((mod)->BSIM4wbeta0Given = static_cast<unsigned int>(1));
    break;
    case (577):
      ((mod)->BSIM4wagidl = (value)->rValue);
    ((mod)->BSIM4wagidlGiven = static_cast<unsigned int>(1));
    break;
    case (578):
      ((mod)->BSIM4wbgidl = (value)->rValue);
    ((mod)->BSIM4wbgidlGiven = static_cast<unsigned int>(1));
    break;
    case (590):
      ((mod)->BSIM4wcgidl = (value)->rValue);
    ((mod)->BSIM4wcgidlGiven = static_cast<unsigned int>(1));
    break;
    case (591):
      ((mod)->BSIM4wphin = (value)->rValue);
    ((mod)->BSIM4wphinGiven = static_cast<unsigned int>(1));
    break;
    case (579):
      ((mod)->BSIM4wegidl = (value)->rValue);
    ((mod)->BSIM4wegidlGiven = static_cast<unsigned int>(1));
    break;
    case (596):
      ((mod)->BSIM4waigc = (value)->rValue);
    ((mod)->BSIM4waigcGiven = static_cast<unsigned int>(1));
    break;
    case (597):
      ((mod)->BSIM4wbigc = (value)->rValue);
    ((mod)->BSIM4wbigcGiven = static_cast<unsigned int>(1));
    break;
    case (598):
      ((mod)->BSIM4wcigc = (value)->rValue);
    ((mod)->BSIM4wcigcGiven = static_cast<unsigned int>(1));
    break;
    case (612):
      ((mod)->BSIM4waigsd = (value)->rValue);
    ((mod)->BSIM4waigsdGiven = static_cast<unsigned int>(1));
    break;
    case (613):
      ((mod)->BSIM4wbigsd = (value)->rValue);
    ((mod)->BSIM4wbigsdGiven = static_cast<unsigned int>(1));
    break;
    case (614):
      ((mod)->BSIM4wcigsd = (value)->rValue);
    ((mod)->BSIM4wcigsdGiven = static_cast<unsigned int>(1));
    break;
    case (599):
      ((mod)->BSIM4waigbacc = (value)->rValue);
    ((mod)->BSIM4waigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (600):
      ((mod)->BSIM4wbigbacc = (value)->rValue);
    ((mod)->BSIM4wbigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (601):
      ((mod)->BSIM4wcigbacc = (value)->rValue);
    ((mod)->BSIM4wcigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (602):
      ((mod)->BSIM4waigbinv = (value)->rValue);
    ((mod)->BSIM4waigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (603):
      ((mod)->BSIM4wbigbinv = (value)->rValue);
    ((mod)->BSIM4wbigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (604):
      ((mod)->BSIM4wcigbinv = (value)->rValue);
    ((mod)->BSIM4wcigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (605):
      ((mod)->BSIM4wnigc = (value)->rValue);
    ((mod)->BSIM4wnigcGiven = static_cast<unsigned int>(1));
    break;
    case (607):
      ((mod)->BSIM4wnigbinv = (value)->rValue);
    ((mod)->BSIM4wnigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (606):
      ((mod)->BSIM4wnigbacc = (value)->rValue);
    ((mod)->BSIM4wnigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (608):
      ((mod)->BSIM4wntox = (value)->rValue);
    ((mod)->BSIM4wntoxGiven = static_cast<unsigned int>(1));
    break;
    case (609):
      ((mod)->BSIM4weigbinv = (value)->rValue);
    ((mod)->BSIM4weigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (610):
      ((mod)->BSIM4wpigcd = (value)->rValue);
    ((mod)->BSIM4wpigcdGiven = static_cast<unsigned int>(1));
    break;
    case (611):
      ((mod)->BSIM4wpoxedge = (value)->rValue);
    ((mod)->BSIM4wpoxedgeGiven = static_cast<unsigned int>(1));
    break;
    case (580):
      ((mod)->BSIM4wxrcrg1 = (value)->rValue);
    ((mod)->BSIM4wxrcrg1Given = static_cast<unsigned int>(1));
    break;
    case (581):
      ((mod)->BSIM4wxrcrg2 = (value)->rValue);
    ((mod)->BSIM4wxrcrg2Given = static_cast<unsigned int>(1));
    break;
    case (615):
      ((mod)->BSIM4wlambda = (value)->rValue);
    ((mod)->BSIM4wlambdaGiven = static_cast<unsigned int>(1));
    break;
    case (616):
      ((mod)->BSIM4wvtl = (value)->rValue);
    ((mod)->BSIM4wvtlGiven = static_cast<unsigned int>(1));
    break;
    case (617):
      ((mod)->BSIM4wxn = (value)->rValue);
    ((mod)->BSIM4wxnGiven = static_cast<unsigned int>(1));
    break;
    case (618):
      ((mod)->BSIM4wvfbsdoff = (value)->rValue);
    ((mod)->BSIM4wvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (1054):
      ((mod)->BSIM4wtvfbsdoff = (value)->rValue);
    ((mod)->BSIM4wtvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (582):
      ((mod)->BSIM4weu = (value)->rValue);
    ((mod)->BSIM4weuGiven = static_cast<unsigned int>(1));
    break;
    case (575):
      ((mod)->BSIM4wvfb = (value)->rValue);
    ((mod)->BSIM4wvfbGiven = static_cast<unsigned int>(1));
    break;
    case (563):
      ((mod)->BSIM4wcgsl = (value)->rValue);
    ((mod)->BSIM4wcgslGiven = static_cast<unsigned int>(1));
    break;
    case (564):
      ((mod)->BSIM4wcgdl = (value)->rValue);
    ((mod)->BSIM4wcgdlGiven = static_cast<unsigned int>(1));
    break;
    case (565):
      ((mod)->BSIM4wckappas = (value)->rValue);
    ((mod)->BSIM4wckappasGiven = static_cast<unsigned int>(1));
    break;
    case (595):
      ((mod)->BSIM4wckappad = (value)->rValue);
    ((mod)->BSIM4wckappadGiven = static_cast<unsigned int>(1));
    break;
    case (566):
      ((mod)->BSIM4wcf = (value)->rValue);
    ((mod)->BSIM4wcfGiven = static_cast<unsigned int>(1));
    break;
    case (567):
      ((mod)->BSIM4wclc = (value)->rValue);
    ((mod)->BSIM4wclcGiven = static_cast<unsigned int>(1));
    break;
    case (568):
      ((mod)->BSIM4wcle = (value)->rValue);
    ((mod)->BSIM4wcleGiven = static_cast<unsigned int>(1));
    break;
    case (569):
      ((mod)->BSIM4wvfbcv = (value)->rValue);
    ((mod)->BSIM4wvfbcvGiven = static_cast<unsigned int>(1));
    break;
    case (570):
      ((mod)->BSIM4wacde = (value)->rValue);
    ((mod)->BSIM4wacdeGiven = static_cast<unsigned int>(1));
    break;
    case (571):
      ((mod)->BSIM4wmoin = (value)->rValue);
    ((mod)->BSIM4wmoinGiven = static_cast<unsigned int>(1));
    break;
    case (572):
      ((mod)->BSIM4wnoff = (value)->rValue);
    ((mod)->BSIM4wnoffGiven = static_cast<unsigned int>(1));
    break;
    case (576):
      ((mod)->BSIM4wvoffcv = (value)->rValue);
    ((mod)->BSIM4wvoffcvGiven = static_cast<unsigned int>(1));
    break;
    case (661):
      ((mod)->BSIM4pcdsc = (value)->rValue);
    ((mod)->BSIM4pcdscGiven = static_cast<unsigned int>(1));
    break;
    case (662):
      ((mod)->BSIM4pcdscb = (value)->rValue);
    ((mod)->BSIM4pcdscbGiven = static_cast<unsigned int>(1));
    break;
    case (737):
      ((mod)->BSIM4pcdscd = (value)->rValue);
    ((mod)->BSIM4pcdscdGiven = static_cast<unsigned int>(1));
    break;
    case (663):
      ((mod)->BSIM4pcit = (value)->rValue);
    ((mod)->BSIM4pcitGiven = static_cast<unsigned int>(1));
    break;
    case (664):
      ((mod)->BSIM4pnfactor = (value)->rValue);
    ((mod)->BSIM4pnfactorGiven = static_cast<unsigned int>(1));
    break;
    case (665):
      ((mod)->BSIM4pxj = (value)->rValue);
    ((mod)->BSIM4pxjGiven = static_cast<unsigned int>(1));
    break;
    case (666):
      ((mod)->BSIM4pvsat = (value)->rValue);
    ((mod)->BSIM4pvsatGiven = static_cast<unsigned int>(1));
    break;
    case (668):
      ((mod)->BSIM4pa0 = (value)->rValue);
    ((mod)->BSIM4pa0Given = static_cast<unsigned int>(1));
    break;
    case (738):
      ((mod)->BSIM4pags = (value)->rValue);
    ((mod)->BSIM4pagsGiven = static_cast<unsigned int>(1));
    break;
    case (669):
      ((mod)->BSIM4pa1 = (value)->rValue);
    ((mod)->BSIM4pa1Given = static_cast<unsigned int>(1));
    break;
    case (670):
      ((mod)->BSIM4pa2 = (value)->rValue);
    ((mod)->BSIM4pa2Given = static_cast<unsigned int>(1));
    break;
    case (667):
      ((mod)->BSIM4pat = (value)->rValue);
    ((mod)->BSIM4patGiven = static_cast<unsigned int>(1));
    break;
    case (671):
      ((mod)->BSIM4pketa = (value)->rValue);
    ((mod)->BSIM4pketaGiven = static_cast<unsigned int>(1));
    break;
    case (672):
      ((mod)->BSIM4pnsub = (value)->rValue);
    ((mod)->BSIM4pnsubGiven = static_cast<unsigned int>(1));
    break;
    case (673):
      ((mod)->BSIM4pndep = (value)->rValue);
    ((mod)->BSIM4pndepGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4pndep, replayContext.literal(0x1.5af1d78b58c40p+66), 2238))     ((mod)->BSIM4pndep = replayContext.mul((mod)->BSIM4pndep, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2239));
    break;
    case (774):
      ((mod)->BSIM4pnsd = (value)->rValue);
    ((mod)->BSIM4pnsdGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4pnsd, replayContext.literal(0x1.52d02c7e14af6p+76), 2240))     ((mod)->BSIM4pnsd = replayContext.mul((mod)->BSIM4pnsd, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2241));
    break;
    case (675):
      ((mod)->BSIM4pngate = (value)->rValue);
    ((mod)->BSIM4pngateGiven = static_cast<unsigned int>(1));
    if (replayContext.compare(Comparison::greater, (mod)->BSIM4pngate, replayContext.literal(0x1.52d02c7e14af6p+76), 2242))     ((mod)->BSIM4pngate = replayContext.mul((mod)->BSIM4pngate, replayContext.literal(0x1.0c6f7a0b5ed8dp-20), 2243));
    break;
    case (676):
      ((mod)->BSIM4pgamma1 = (value)->rValue);
    ((mod)->BSIM4pgamma1Given = static_cast<unsigned int>(1));
    break;
    case (677):
      ((mod)->BSIM4pgamma2 = (value)->rValue);
    ((mod)->BSIM4pgamma2Given = static_cast<unsigned int>(1));
    break;
    case (678):
      ((mod)->BSIM4pvbx = (value)->rValue);
    ((mod)->BSIM4pvbxGiven = static_cast<unsigned int>(1));
    break;
    case (680):
      ((mod)->BSIM4pvbm = (value)->rValue);
    ((mod)->BSIM4pvbmGiven = static_cast<unsigned int>(1));
    break;
    case (682):
      ((mod)->BSIM4pxt = (value)->rValue);
    ((mod)->BSIM4pxtGiven = static_cast<unsigned int>(1));
    break;
    case (685):
      ((mod)->BSIM4pk1 = (value)->rValue);
    ((mod)->BSIM4pk1Given = static_cast<unsigned int>(1));
    break;
    case (686):
      ((mod)->BSIM4pkt1 = (value)->rValue);
    ((mod)->BSIM4pkt1Given = static_cast<unsigned int>(1));
    break;
    case (687):
      ((mod)->BSIM4pkt1l = (value)->rValue);
    ((mod)->BSIM4pkt1lGiven = static_cast<unsigned int>(1));
    break;
    case (689):
      ((mod)->BSIM4pkt2 = (value)->rValue);
    ((mod)->BSIM4pkt2Given = static_cast<unsigned int>(1));
    break;
    case (688):
      ((mod)->BSIM4pk2 = (value)->rValue);
    ((mod)->BSIM4pk2Given = static_cast<unsigned int>(1));
    break;
    case (690):
      ((mod)->BSIM4pk3 = (value)->rValue);
    ((mod)->BSIM4pk3Given = static_cast<unsigned int>(1));
    break;
    case (691):
      ((mod)->BSIM4pk3b = (value)->rValue);
    ((mod)->BSIM4pk3bGiven = static_cast<unsigned int>(1));
    break;
    case (693):
      ((mod)->BSIM4plpe0 = (value)->rValue);
    ((mod)->BSIM4plpe0Given = static_cast<unsigned int>(1));
    break;
    case (767):
      ((mod)->BSIM4plpeb = (value)->rValue);
    ((mod)->BSIM4plpebGiven = static_cast<unsigned int>(1));
    break;
    case (768):
      ((mod)->BSIM4pdvtp0 = (value)->rValue);
    ((mod)->BSIM4pdvtp0Given = static_cast<unsigned int>(1));
    break;
    case (769):
      ((mod)->BSIM4pdvtp1 = (value)->rValue);
    ((mod)->BSIM4pdvtp1Given = static_cast<unsigned int>(1));
    break;
    case (692):
      ((mod)->BSIM4pw0 = (value)->rValue);
    ((mod)->BSIM4pw0Given = static_cast<unsigned int>(1));
    break;
    case (694):
      ((mod)->BSIM4pdvt0 = (value)->rValue);
    ((mod)->BSIM4pdvt0Given = static_cast<unsigned int>(1));
    break;
    case (695):
      ((mod)->BSIM4pdvt1 = (value)->rValue);
    ((mod)->BSIM4pdvt1Given = static_cast<unsigned int>(1));
    break;
    case (696):
      ((mod)->BSIM4pdvt2 = (value)->rValue);
    ((mod)->BSIM4pdvt2Given = static_cast<unsigned int>(1));
    break;
    case (697):
      ((mod)->BSIM4pdvt0w = (value)->rValue);
    ((mod)->BSIM4pdvt0wGiven = static_cast<unsigned int>(1));
    break;
    case (698):
      ((mod)->BSIM4pdvt1w = (value)->rValue);
    ((mod)->BSIM4pdvt1wGiven = static_cast<unsigned int>(1));
    break;
    case (699):
      ((mod)->BSIM4pdvt2w = (value)->rValue);
    ((mod)->BSIM4pdvt2wGiven = static_cast<unsigned int>(1));
    break;
    case (700):
      ((mod)->BSIM4pdrout = (value)->rValue);
    ((mod)->BSIM4pdroutGiven = static_cast<unsigned int>(1));
    break;
    case (701):
      ((mod)->BSIM4pdsub = (value)->rValue);
    ((mod)->BSIM4pdsubGiven = static_cast<unsigned int>(1));
    break;
    case (702):
      ((mod)->BSIM4pvth0 = (value)->rValue);
    ((mod)->BSIM4pvth0Given = static_cast<unsigned int>(1));
    break;
    case (703):
      ((mod)->BSIM4pua = (value)->rValue);
    ((mod)->BSIM4puaGiven = static_cast<unsigned int>(1));
    break;
    case (704):
      ((mod)->BSIM4pua1 = (value)->rValue);
    ((mod)->BSIM4pua1Given = static_cast<unsigned int>(1));
    break;
    case (705):
      ((mod)->BSIM4pub = (value)->rValue);
    ((mod)->BSIM4pubGiven = static_cast<unsigned int>(1));
    break;
    case (706):
      ((mod)->BSIM4pub1 = (value)->rValue);
    ((mod)->BSIM4pub1Given = static_cast<unsigned int>(1));
    break;
    case (707):
      ((mod)->BSIM4puc = (value)->rValue);
    ((mod)->BSIM4pucGiven = static_cast<unsigned int>(1));
    break;
    case (708):
      ((mod)->BSIM4puc1 = (value)->rValue);
    ((mod)->BSIM4puc1Given = static_cast<unsigned int>(1));
    break;
    case (709):
      ((mod)->BSIM4pu0 = (value)->rValue);
    ((mod)->BSIM4pu0Given = static_cast<unsigned int>(1));
    break;
    case (710):
      ((mod)->BSIM4pute = (value)->rValue);
    ((mod)->BSIM4puteGiven = static_cast<unsigned int>(1));
    break;
    case (711):
      ((mod)->BSIM4pvoff = (value)->rValue);
    ((mod)->BSIM4pvoffGiven = static_cast<unsigned int>(1));
    break;
    case (1055):
      ((mod)->BSIM4ptvoff = (value)->rValue);
    ((mod)->BSIM4ptvoffGiven = static_cast<unsigned int>(1));
    break;
    case (763):
      ((mod)->BSIM4pminv = (value)->rValue);
    ((mod)->BSIM4pminvGiven = static_cast<unsigned int>(1));
    break;
    case (766):
      ((mod)->BSIM4pfprout = (value)->rValue);
    ((mod)->BSIM4pfproutGiven = static_cast<unsigned int>(1));
    break;
    case (764):
      ((mod)->BSIM4ppdits = (value)->rValue);
    ((mod)->BSIM4ppditsGiven = static_cast<unsigned int>(1));
    break;
    case (765):
      ((mod)->BSIM4ppditsd = (value)->rValue);
    ((mod)->BSIM4ppditsdGiven = static_cast<unsigned int>(1));
    break;
    case (712):
      ((mod)->BSIM4pdelta = (value)->rValue);
    ((mod)->BSIM4pdeltaGiven = static_cast<unsigned int>(1));
    break;
    case (713):
      ((mod)->BSIM4prdsw = (value)->rValue);
    ((mod)->BSIM4prdswGiven = static_cast<unsigned int>(1));
    break;
    case (773):
      ((mod)->BSIM4prdw = (value)->rValue);
    ((mod)->BSIM4prdwGiven = static_cast<unsigned int>(1));
    break;
    case (772):
      ((mod)->BSIM4prsw = (value)->rValue);
    ((mod)->BSIM4prswGiven = static_cast<unsigned int>(1));
    break;
    case (736):
      ((mod)->BSIM4pprwb = (value)->rValue);
    ((mod)->BSIM4pprwbGiven = static_cast<unsigned int>(1));
    break;
    case (735):
      ((mod)->BSIM4pprwg = (value)->rValue);
    ((mod)->BSIM4pprwgGiven = static_cast<unsigned int>(1));
    break;
    case (714):
      ((mod)->BSIM4pprt = (value)->rValue);
    ((mod)->BSIM4pprtGiven = static_cast<unsigned int>(1));
    break;
    case (717):
      ((mod)->BSIM4peta0 = (value)->rValue);
    ((mod)->BSIM4peta0Given = static_cast<unsigned int>(1));
    break;
    case (718):
      ((mod)->BSIM4petab = (value)->rValue);
    ((mod)->BSIM4petabGiven = static_cast<unsigned int>(1));
    break;
    case (719):
      ((mod)->BSIM4ppclm = (value)->rValue);
    ((mod)->BSIM4ppclmGiven = static_cast<unsigned int>(1));
    break;
    case (720):
      ((mod)->BSIM4ppdibl1 = (value)->rValue);
    ((mod)->BSIM4ppdibl1Given = static_cast<unsigned int>(1));
    break;
    case (721):
      ((mod)->BSIM4ppdibl2 = (value)->rValue);
    ((mod)->BSIM4ppdibl2Given = static_cast<unsigned int>(1));
    break;
    case (734):
      ((mod)->BSIM4ppdiblb = (value)->rValue);
    ((mod)->BSIM4ppdiblbGiven = static_cast<unsigned int>(1));
    break;
    case (722):
      ((mod)->BSIM4ppscbe1 = (value)->rValue);
    ((mod)->BSIM4ppscbe1Given = static_cast<unsigned int>(1));
    break;
    case (723):
      ((mod)->BSIM4ppscbe2 = (value)->rValue);
    ((mod)->BSIM4ppscbe2Given = static_cast<unsigned int>(1));
    break;
    case (724):
      ((mod)->BSIM4ppvag = (value)->rValue);
    ((mod)->BSIM4ppvagGiven = static_cast<unsigned int>(1));
    break;
    case (725):
      ((mod)->BSIM4pwr = (value)->rValue);
    ((mod)->BSIM4pwrGiven = static_cast<unsigned int>(1));
    break;
    case (726):
      ((mod)->BSIM4pdwg = (value)->rValue);
    ((mod)->BSIM4pdwgGiven = static_cast<unsigned int>(1));
    break;
    case (727):
      ((mod)->BSIM4pdwb = (value)->rValue);
    ((mod)->BSIM4pdwbGiven = static_cast<unsigned int>(1));
    break;
    case (728):
      ((mod)->BSIM4pb0 = (value)->rValue);
    ((mod)->BSIM4pb0Given = static_cast<unsigned int>(1));
    break;
    case (729):
      ((mod)->BSIM4pb1 = (value)->rValue);
    ((mod)->BSIM4pb1Given = static_cast<unsigned int>(1));
    break;
    case (730):
      ((mod)->BSIM4palpha0 = (value)->rValue);
    ((mod)->BSIM4palpha0Given = static_cast<unsigned int>(1));
    break;
    case (754):
      ((mod)->BSIM4palpha1 = (value)->rValue);
    ((mod)->BSIM4palpha1Given = static_cast<unsigned int>(1));
    break;
    case (731):
      ((mod)->BSIM4pbeta0 = (value)->rValue);
    ((mod)->BSIM4pbeta0Given = static_cast<unsigned int>(1));
    break;
    case (757):
      ((mod)->BSIM4pagidl = (value)->rValue);
    ((mod)->BSIM4pagidlGiven = static_cast<unsigned int>(1));
    break;
    case (758):
      ((mod)->BSIM4pbgidl = (value)->rValue);
    ((mod)->BSIM4pbgidlGiven = static_cast<unsigned int>(1));
    break;
    case (770):
      ((mod)->BSIM4pcgidl = (value)->rValue);
    ((mod)->BSIM4pcgidlGiven = static_cast<unsigned int>(1));
    break;
    case (771):
      ((mod)->BSIM4pphin = (value)->rValue);
    ((mod)->BSIM4pphinGiven = static_cast<unsigned int>(1));
    break;
    case (759):
      ((mod)->BSIM4pegidl = (value)->rValue);
    ((mod)->BSIM4pegidlGiven = static_cast<unsigned int>(1));
    break;
    case (776):
      ((mod)->BSIM4paigc = (value)->rValue);
    ((mod)->BSIM4paigcGiven = static_cast<unsigned int>(1));
    break;
    case (777):
      ((mod)->BSIM4pbigc = (value)->rValue);
    ((mod)->BSIM4pbigcGiven = static_cast<unsigned int>(1));
    break;
    case (778):
      ((mod)->BSIM4pcigc = (value)->rValue);
    ((mod)->BSIM4pcigcGiven = static_cast<unsigned int>(1));
    break;
    case (792):
      ((mod)->BSIM4paigsd = (value)->rValue);
    ((mod)->BSIM4paigsdGiven = static_cast<unsigned int>(1));
    break;
    case (793):
      ((mod)->BSIM4pbigsd = (value)->rValue);
    ((mod)->BSIM4pbigsdGiven = static_cast<unsigned int>(1));
    break;
    case (794):
      ((mod)->BSIM4pcigsd = (value)->rValue);
    ((mod)->BSIM4pcigsdGiven = static_cast<unsigned int>(1));
    break;
    case (779):
      ((mod)->BSIM4paigbacc = (value)->rValue);
    ((mod)->BSIM4paigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (780):
      ((mod)->BSIM4pbigbacc = (value)->rValue);
    ((mod)->BSIM4pbigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (781):
      ((mod)->BSIM4pcigbacc = (value)->rValue);
    ((mod)->BSIM4pcigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (782):
      ((mod)->BSIM4paigbinv = (value)->rValue);
    ((mod)->BSIM4paigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (783):
      ((mod)->BSIM4pbigbinv = (value)->rValue);
    ((mod)->BSIM4pbigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (784):
      ((mod)->BSIM4pcigbinv = (value)->rValue);
    ((mod)->BSIM4pcigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (785):
      ((mod)->BSIM4pnigc = (value)->rValue);
    ((mod)->BSIM4pnigcGiven = static_cast<unsigned int>(1));
    break;
    case (787):
      ((mod)->BSIM4pnigbinv = (value)->rValue);
    ((mod)->BSIM4pnigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (786):
      ((mod)->BSIM4pnigbacc = (value)->rValue);
    ((mod)->BSIM4pnigbaccGiven = static_cast<unsigned int>(1));
    break;
    case (788):
      ((mod)->BSIM4pntox = (value)->rValue);
    ((mod)->BSIM4pntoxGiven = static_cast<unsigned int>(1));
    break;
    case (789):
      ((mod)->BSIM4peigbinv = (value)->rValue);
    ((mod)->BSIM4peigbinvGiven = static_cast<unsigned int>(1));
    break;
    case (790):
      ((mod)->BSIM4ppigcd = (value)->rValue);
    ((mod)->BSIM4ppigcdGiven = static_cast<unsigned int>(1));
    break;
    case (791):
      ((mod)->BSIM4ppoxedge = (value)->rValue);
    ((mod)->BSIM4ppoxedgeGiven = static_cast<unsigned int>(1));
    break;
    case (760):
      ((mod)->BSIM4pxrcrg1 = (value)->rValue);
    ((mod)->BSIM4pxrcrg1Given = static_cast<unsigned int>(1));
    break;
    case (761):
      ((mod)->BSIM4pxrcrg2 = (value)->rValue);
    ((mod)->BSIM4pxrcrg2Given = static_cast<unsigned int>(1));
    break;
    case (825):
      ((mod)->BSIM4plambda = (value)->rValue);
    ((mod)->BSIM4plambdaGiven = static_cast<unsigned int>(1));
    break;
    case (826):
      ((mod)->BSIM4pvtl = (value)->rValue);
    ((mod)->BSIM4pvtlGiven = static_cast<unsigned int>(1));
    break;
    case (827):
      ((mod)->BSIM4pxn = (value)->rValue);
    ((mod)->BSIM4pxnGiven = static_cast<unsigned int>(1));
    break;
    case (828):
      ((mod)->BSIM4pvfbsdoff = (value)->rValue);
    ((mod)->BSIM4pvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (1056):
      ((mod)->BSIM4ptvfbsdoff = (value)->rValue);
    ((mod)->BSIM4ptvfbsdoffGiven = static_cast<unsigned int>(1));
    break;
    case (762):
      ((mod)->BSIM4peu = (value)->rValue);
    ((mod)->BSIM4peuGiven = static_cast<unsigned int>(1));
    break;
    case (755):
      ((mod)->BSIM4pvfb = (value)->rValue);
    ((mod)->BSIM4pvfbGiven = static_cast<unsigned int>(1));
    break;
    case (743):
      ((mod)->BSIM4pcgsl = (value)->rValue);
    ((mod)->BSIM4pcgslGiven = static_cast<unsigned int>(1));
    break;
    case (744):
      ((mod)->BSIM4pcgdl = (value)->rValue);
    ((mod)->BSIM4pcgdlGiven = static_cast<unsigned int>(1));
    break;
    case (745):
      ((mod)->BSIM4pckappas = (value)->rValue);
    ((mod)->BSIM4pckappasGiven = static_cast<unsigned int>(1));
    break;
    case (775):
      ((mod)->BSIM4pckappad = (value)->rValue);
    ((mod)->BSIM4pckappadGiven = static_cast<unsigned int>(1));
    break;
    case (746):
      ((mod)->BSIM4pcf = (value)->rValue);
    ((mod)->BSIM4pcfGiven = static_cast<unsigned int>(1));
    break;
    case (747):
      ((mod)->BSIM4pclc = (value)->rValue);
    ((mod)->BSIM4pclcGiven = static_cast<unsigned int>(1));
    break;
    case (748):
      ((mod)->BSIM4pcle = (value)->rValue);
    ((mod)->BSIM4pcleGiven = static_cast<unsigned int>(1));
    break;
    case (749):
      ((mod)->BSIM4pvfbcv = (value)->rValue);
    ((mod)->BSIM4pvfbcvGiven = static_cast<unsigned int>(1));
    break;
    case (750):
      ((mod)->BSIM4pacde = (value)->rValue);
    ((mod)->BSIM4pacdeGiven = static_cast<unsigned int>(1));
    break;
    case (751):
      ((mod)->BSIM4pmoin = (value)->rValue);
    ((mod)->BSIM4pmoinGiven = static_cast<unsigned int>(1));
    break;
    case (752):
      ((mod)->BSIM4pnoff = (value)->rValue);
    ((mod)->BSIM4pnoffGiven = static_cast<unsigned int>(1));
    break;
    case (756):
      ((mod)->BSIM4pvoffcv = (value)->rValue);
    ((mod)->BSIM4pvoffcvGiven = static_cast<unsigned int>(1));
    break;
    case (831):
      ((mod)->BSIM4tnom = replayContext.add((value)->rValue, replayContext.literal(0x1.1126666666666p+8), 2244));
    ((mod)->BSIM4tnomGiven = static_cast<unsigned int>(1));
    break;
    case (832):
      ((mod)->BSIM4cgso = (value)->rValue);
    ((mod)->BSIM4cgsoGiven = static_cast<unsigned int>(1));
    break;
    case (833):
      ((mod)->BSIM4cgdo = (value)->rValue);
    ((mod)->BSIM4cgdoGiven = static_cast<unsigned int>(1));
    break;
    case (834):
      ((mod)->BSIM4cgbo = (value)->rValue);
    ((mod)->BSIM4cgboGiven = static_cast<unsigned int>(1));
    break;
    case (835):
      ((mod)->BSIM4xpart = (value)->rValue);
    ((mod)->BSIM4xpartGiven = static_cast<unsigned int>(1));
    break;
    case (836):
      ((mod)->BSIM4sheetResistance = (value)->rValue);
    ((mod)->BSIM4sheetResistanceGiven = static_cast<unsigned int>(1));
    break;
    case (837):
      ((mod)->BSIM4SjctSatCurDensity = (value)->rValue);
    ((mod)->BSIM4SjctSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (878):
      ((mod)->BSIM4SjctSidewallSatCurDensity = (value)->rValue);
    ((mod)->BSIM4SjctSidewallSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (280):
      ((mod)->BSIM4SjctGateSidewallSatCurDensity = (value)->rValue);
    ((mod)->BSIM4SjctGateSidewallSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (838):
      ((mod)->BSIM4SbulkJctPotential = (value)->rValue);
    ((mod)->BSIM4SbulkJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (839):
      ((mod)->BSIM4SbulkJctBotGradingCoeff = (value)->rValue);
    ((mod)->BSIM4SbulkJctBotGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (840):
      ((mod)->BSIM4SsidewallJctPotential = (value)->rValue);
    ((mod)->BSIM4SsidewallJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (841):
      ((mod)->BSIM4SbulkJctSideGradingCoeff = (value)->rValue);
    ((mod)->BSIM4SbulkJctSideGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (842):
      ((mod)->BSIM4SunitAreaJctCap = (value)->rValue);
    ((mod)->BSIM4SunitAreaJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (843):
      ((mod)->BSIM4SunitLengthSidewallJctCap = (value)->rValue);
    ((mod)->BSIM4SunitLengthSidewallJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (873):
      ((mod)->BSIM4SjctEmissionCoeff = (value)->rValue);
    ((mod)->BSIM4SjctEmissionCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (875):
      ((mod)->BSIM4SGatesidewallJctPotential = (value)->rValue);
    ((mod)->BSIM4SGatesidewallJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (876):
      ((mod)->BSIM4SbulkJctGateSideGradingCoeff = (value)->rValue);
    ((mod)->BSIM4SbulkJctGateSideGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (877):
      ((mod)->BSIM4SunitLengthGateSidewallJctCap = (value)->rValue);
    ((mod)->BSIM4SunitLengthGateSidewallJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (874):
      ((mod)->BSIM4SjctTempExponent = (value)->rValue);
    ((mod)->BSIM4SjctTempExponentGiven = static_cast<unsigned int>(1));
    break;
    case (886):
      ((mod)->BSIM4DjctSatCurDensity = (value)->rValue);
    ((mod)->BSIM4DjctSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (898):
      ((mod)->BSIM4DjctSidewallSatCurDensity = (value)->rValue);
    ((mod)->BSIM4DjctSidewallSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (281):
      ((mod)->BSIM4DjctGateSidewallSatCurDensity = (value)->rValue);
    ((mod)->BSIM4DjctGateSidewallSatCurDensityGiven = static_cast<unsigned int>(1));
    break;
    case (887):
      ((mod)->BSIM4DbulkJctPotential = (value)->rValue);
    ((mod)->BSIM4DbulkJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (888):
      ((mod)->BSIM4DbulkJctBotGradingCoeff = (value)->rValue);
    ((mod)->BSIM4DbulkJctBotGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (889):
      ((mod)->BSIM4DsidewallJctPotential = (value)->rValue);
    ((mod)->BSIM4DsidewallJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (890):
      ((mod)->BSIM4DbulkJctSideGradingCoeff = (value)->rValue);
    ((mod)->BSIM4DbulkJctSideGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (891):
      ((mod)->BSIM4DunitAreaJctCap = (value)->rValue);
    ((mod)->BSIM4DunitAreaJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (892):
      ((mod)->BSIM4DunitLengthSidewallJctCap = (value)->rValue);
    ((mod)->BSIM4DunitLengthSidewallJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (893):
      ((mod)->BSIM4DjctEmissionCoeff = (value)->rValue);
    ((mod)->BSIM4DjctEmissionCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (895):
      ((mod)->BSIM4DGatesidewallJctPotential = (value)->rValue);
    ((mod)->BSIM4DGatesidewallJctPotentialGiven = static_cast<unsigned int>(1));
    break;
    case (896):
      ((mod)->BSIM4DbulkJctGateSideGradingCoeff = (value)->rValue);
    ((mod)->BSIM4DbulkJctGateSideGradingCoeffGiven = static_cast<unsigned int>(1));
    break;
    case (897):
      ((mod)->BSIM4DunitLengthGateSidewallJctCap = (value)->rValue);
    ((mod)->BSIM4DunitLengthGateSidewallJctCapGiven = static_cast<unsigned int>(1));
    break;
    case (894):
      ((mod)->BSIM4DjctTempExponent = (value)->rValue);
    ((mod)->BSIM4DjctTempExponentGiven = static_cast<unsigned int>(1));
    break;
    case (849):
      ((mod)->BSIM4Lint = (value)->rValue);
    ((mod)->BSIM4LintGiven = static_cast<unsigned int>(1));
    break;
    case (850):
      ((mod)->BSIM4Ll = (value)->rValue);
    ((mod)->BSIM4LlGiven = static_cast<unsigned int>(1));
    break;
    case (879):
      ((mod)->BSIM4Llc = (value)->rValue);
    ((mod)->BSIM4LlcGiven = static_cast<unsigned int>(1));
    break;
    case (851):
      ((mod)->BSIM4Lln = (value)->rValue);
    ((mod)->BSIM4LlnGiven = static_cast<unsigned int>(1));
    break;
    case (852):
      ((mod)->BSIM4Lw = (value)->rValue);
    ((mod)->BSIM4LwGiven = static_cast<unsigned int>(1));
    break;
    case (880):
      ((mod)->BSIM4Lwc = (value)->rValue);
    ((mod)->BSIM4LwcGiven = static_cast<unsigned int>(1));
    break;
    case (853):
      ((mod)->BSIM4Lwn = (value)->rValue);
    ((mod)->BSIM4LwnGiven = static_cast<unsigned int>(1));
    break;
    case (854):
      ((mod)->BSIM4Lwl = (value)->rValue);
    ((mod)->BSIM4LwlGiven = static_cast<unsigned int>(1));
    break;
    case (881):
      ((mod)->BSIM4Lwlc = (value)->rValue);
    ((mod)->BSIM4LwlcGiven = static_cast<unsigned int>(1));
    break;
    case (855):
      ((mod)->BSIM4Lmin = (value)->rValue);
    ((mod)->BSIM4LminGiven = static_cast<unsigned int>(1));
    break;
    case (856):
      ((mod)->BSIM4Lmax = (value)->rValue);
    ((mod)->BSIM4LmaxGiven = static_cast<unsigned int>(1));
    break;
    case (857):
      ((mod)->BSIM4Wint = (value)->rValue);
    ((mod)->BSIM4WintGiven = static_cast<unsigned int>(1));
    break;
    case (858):
      ((mod)->BSIM4Wl = (value)->rValue);
    ((mod)->BSIM4WlGiven = static_cast<unsigned int>(1));
    break;
    case (882):
      ((mod)->BSIM4Wlc = (value)->rValue);
    ((mod)->BSIM4WlcGiven = static_cast<unsigned int>(1));
    break;
    case (859):
      ((mod)->BSIM4Wln = (value)->rValue);
    ((mod)->BSIM4WlnGiven = static_cast<unsigned int>(1));
    break;
    case (860):
      ((mod)->BSIM4Ww = (value)->rValue);
    ((mod)->BSIM4WwGiven = static_cast<unsigned int>(1));
    break;
    case (883):
      ((mod)->BSIM4Wwc = (value)->rValue);
    ((mod)->BSIM4WwcGiven = static_cast<unsigned int>(1));
    break;
    case (861):
      ((mod)->BSIM4Wwn = (value)->rValue);
    ((mod)->BSIM4WwnGiven = static_cast<unsigned int>(1));
    break;
    case (862):
      ((mod)->BSIM4Wwl = (value)->rValue);
    ((mod)->BSIM4WwlGiven = static_cast<unsigned int>(1));
    break;
    case (884):
      ((mod)->BSIM4Wwlc = (value)->rValue);
    ((mod)->BSIM4WwlcGiven = static_cast<unsigned int>(1));
    break;
    case (863):
      ((mod)->BSIM4Wmin = (value)->rValue);
    ((mod)->BSIM4WminGiven = static_cast<unsigned int>(1));
    break;
    case (864):
      ((mod)->BSIM4Wmax = (value)->rValue);
    ((mod)->BSIM4WmaxGiven = static_cast<unsigned int>(1));
    break;
    case (846):
      ((mod)->BSIM4oxideTrapDensityA = (value)->rValue);
    ((mod)->BSIM4oxideTrapDensityAGiven = static_cast<unsigned int>(1));
    break;
    case (847):
      ((mod)->BSIM4oxideTrapDensityB = (value)->rValue);
    ((mod)->BSIM4oxideTrapDensityBGiven = static_cast<unsigned int>(1));
    break;
    case (848):
      ((mod)->BSIM4oxideTrapDensityC = (value)->rValue);
    ((mod)->BSIM4oxideTrapDensityCGiven = static_cast<unsigned int>(1));
    break;
    case (869):
      ((mod)->BSIM4em = (value)->rValue);
    ((mod)->BSIM4emGiven = static_cast<unsigned int>(1));
    break;
    case (870):
      ((mod)->BSIM4ef = (value)->rValue);
    ((mod)->BSIM4efGiven = static_cast<unsigned int>(1));
    break;
    case (871):
      ((mod)->BSIM4af = (value)->rValue);
    ((mod)->BSIM4afGiven = static_cast<unsigned int>(1));
    break;
    case (872):
      ((mod)->BSIM4kf = (value)->rValue);
    ((mod)->BSIM4kfGiven = static_cast<unsigned int>(1));
    break;
    case (844):
      if ((value)->iValue) {
        ((mod)->BSIM4type = 1);
        ((mod)->BSIM4typeGiven = static_cast<unsigned int>(1));
      }
    break;
    case (845):
      if ((value)->iValue) {
        ((mod)->BSIM4type = (-1));
        ((mod)->BSIM4typeGiven = static_cast<unsigned int>(1));
      }
    break;
    default:
      return (1);
  }
  return (0);
}

int cs_bsim45_load(Replay& replayContext, GENmodel * inModel, CKTcircuit * ckt) {
  BSIM4model * model = (BSIM4model *)(inModel);
  BSIM4instance * here;
  Scalar stableChannelCharge = replayContext.scalar(0);
  Scalar stableChannelGate = replayContext.scalar(0);
  Scalar stableChannelDrain = replayContext.scalar(0);
  Scalar stableChannelBody = replayContext.scalar(0);
  Scalar stableSourceGate = replayContext.scalar(0);
  Scalar stableSourceDrain = replayContext.scalar(0);
  Scalar stableSourceBody = replayContext.scalar(0);
  Scalar ceqgstot;
  Scalar dgstot_dvd;
  Scalar dgstot_dvg;
  Scalar dgstot_dvs;
  Scalar dgstot_dvb;
  Scalar ceqgdtot;
  Scalar dgdtot_dvd;
  Scalar dgdtot_dvg;
  Scalar dgdtot_dvs;
  Scalar dgdtot_dvb;
  Scalar gstot;
  Scalar gstotd;
  Scalar gstotg;
  Scalar gstots;
  Scalar gstotb;
  Scalar gspr;
  Scalar Rs;
  Scalar Rd;
  Scalar gdtot;
  Scalar gdtotd;
  Scalar gdtotg;
  Scalar gdtots;
  Scalar gdtotb;
  Scalar gdpr;
  Scalar vgs_eff;
  Scalar vgd_eff;
  Scalar dvgs_eff_dvg;
  Scalar dvgd_eff_dvg;
  Scalar dRs_dvg;
  Scalar dRd_dvg;
  Scalar dRs_dvb;
  Scalar dRd_dvb;
  Scalar dT0_dvg;
  Scalar dT1_dvb;
  Scalar dT3_dvg;
  Scalar dT3_dvb;
  Scalar vses;
  Scalar vdes;
  Scalar vdedo;
  Scalar delvses;
  Scalar delvded;
  Scalar delvdes;
  Scalar Isestot;
  Scalar cseshat;
  Scalar Idedtot;
  Scalar cdedhat;
  Scalar tol0;
  Scalar tol1;
  Scalar tol2;
  Scalar tol3;
  Scalar tol4;
  Scalar tol5;
  Scalar tol6;
  Scalar geltd;
  Scalar gcrg;
  Scalar gcrgg;
  Scalar gcrgd;
  Scalar gcrgs;
  Scalar gcrgb;
  Scalar ceqgcrg;
  Scalar vges;
  Scalar vgms;
  Scalar vgedo;
  Scalar vgmdo;
  Scalar vged;
  Scalar vgmd;
  Scalar delvged;
  Scalar delvgmd;
  Scalar delvges;
  Scalar delvgms;
  Scalar vgmb;
  Scalar gcgmgmb;
  Scalar gcgmdb;
  Scalar gcgmsb;
  Scalar gcdgmb;
  Scalar gcsgmb;
  Scalar gcgmbb;
  Scalar gcbgmb;
  Scalar qgmb;
  Scalar qgmid;
  Scalar ceqqgmid;
  Scalar vbd;
  Scalar vbs;
  Scalar vds;
  Scalar vgb;
  Scalar vgd;
  Scalar vgs;
  Scalar vgdo;
  Scalar xfact;
  Scalar vdbs;
  Scalar vdbd;
  Scalar vsbs;
  Scalar vsbdo;
  Scalar vsbd;
  Scalar delvdbs;
  Scalar delvdbd;
  Scalar delvsbs;
  Scalar delvbd_jct;
  Scalar delvbs_jct;
  Scalar vbs_jct;
  Scalar vbd_jct;
  Scalar SourceSatCurrent;
  Scalar DrainSatCurrent;
  Scalar ag0;
  Scalar qgd;
  Scalar qgs;
  Scalar qgb;
  Scalar von;
  Scalar cbhat;
  Scalar VgstNVt;
  Scalar ExpVgst;
  Scalar ceqqb;
  Scalar ceqqd;
  Scalar ceqqg;
  Scalar ceqqjd;
  Scalar ceqqjs;
  Scalar ceq;
  Scalar geq;
  Scalar cdrain;
  Scalar cdhat;
  Scalar ceqdrn;
  Scalar ceqbd;
  Scalar ceqbs;
  Scalar ceqjd;
  Scalar ceqjs;
  Scalar gjbd;
  Scalar gjbs;
  Scalar czbd;
  Scalar czbdsw;
  Scalar czbdswg;
  Scalar czbs;
  Scalar czbssw;
  Scalar czbsswg;
  Scalar evbd;
  Scalar evbs;
  Scalar arg;
  Scalar sarg;
  Scalar delvbd;
  Scalar delvbs;
  Scalar delvds;
  Scalar delvgd;
  Scalar delvgs;
  Scalar Vfbeff;
  Scalar dVfbeff_dVg;
  Scalar dVfbeff_dVb;
  Scalar V3;
  Scalar V4;
  Scalar gcbdb;
  Scalar gcbgb;
  Scalar gcbsb;
  Scalar gcddb;
  Scalar gcdgb;
  Scalar gcdsb;
  Scalar gcgdb;
  Scalar gcggb;
  Scalar gcgsb;
  Scalar gcsdb;
  Scalar gcgbb;
  Scalar gcdbb;
  Scalar gcsbb;
  Scalar gcbbb;
  Scalar gcdbdb;
  Scalar gcsbsb;
  Scalar gcsgb;
  Scalar gcssb;
  Scalar MJD;
  Scalar MJSWD;
  Scalar MJSWGD;
  Scalar MJS;
  Scalar MJSWS;
  Scalar MJSWGS;
  Scalar qgate;
  Scalar qbulk;
  Scalar qdrn;
  Scalar qsrc;
  Scalar cqgate;
  Scalar cqbody;
  Scalar cqdrn;
  Scalar Vdb;
  Scalar Vds;
  Scalar Vgs;
  Scalar Vbs;
  Scalar Gmbs;
  Scalar FwdSum;
  Scalar RevSum;
  Scalar Igidl;
  Scalar Ggidld;
  Scalar Ggidlg;
  Scalar Ggidlb;
  Scalar Voxacc;
  Scalar dVoxacc_dVg;
  Scalar dVoxacc_dVb;
  Scalar Voxdepinv;
  Scalar dVoxdepinv_dVg;
  Scalar dVoxdepinv_dVd;
  Scalar dVoxdepinv_dVb;
  Scalar VxNVt;
  Scalar ExpVxNVt;
  Scalar Vaux;
  Scalar dVaux_dVg;
  Scalar dVaux_dVd;
  Scalar dVaux_dVb;
  Scalar Igc;
  Scalar dIgc_dVg;
  Scalar dIgc_dVd;
  Scalar dIgc_dVb;
  Scalar Igcs;
  Scalar dIgcs_dVg;
  Scalar dIgcs_dVd;
  Scalar dIgcs_dVb;
  Scalar Igcd;
  Scalar dIgcd_dVg;
  Scalar dIgcd_dVd;
  Scalar dIgcd_dVb;
  Scalar Igs;
  Scalar dIgs_dVg;
  Scalar dIgs_dVs;
  Scalar Igd;
  Scalar dIgd_dVg;
  Scalar dIgd_dVd;
  Scalar Igbacc;
  Scalar dIgbacc_dVg;
  Scalar dIgbacc_dVd;
  Scalar dIgbacc_dVb;
  Scalar Igbinv;
  Scalar dIgbinv_dVg;
  Scalar dIgbinv_dVd;
  Scalar dIgbinv_dVb;
  Scalar Igb;
  Scalar dIgb_dVg;
  Scalar dIgb_dVd;
  Scalar dIgb_dVb;
  Scalar Pigcd;
  Scalar dPigcd_dVg;
  Scalar dPigcd_dVd;
  Scalar dPigcd_dVb;
  Scalar Istoteq;
  Scalar gIstotg;
  Scalar gIstotd;
  Scalar gIstots;
  Scalar gIstotb;
  Scalar Idtoteq;
  Scalar gIdtotg;
  Scalar gIdtotd;
  Scalar gIdtots;
  Scalar gIdtotb;
  Scalar Ibtoteq;
  Scalar gIbtotg;
  Scalar gIbtotd;
  Scalar gIbtots;
  Scalar gIbtotb;
  Scalar Igtoteq;
  Scalar gIgtotg;
  Scalar gIgtotd;
  Scalar gIgtots;
  Scalar gIgtotb;
  Scalar Igstot;
  Scalar cgshat;
  Scalar Igdtot;
  Scalar cgdhat;
  Scalar Igbtot;
  Scalar cgbhat;
  Scalar Vgs_eff;
  Scalar Vfb;
  Scalar dVbs_dVb;
  Scalar Vth_NarrowW;
  Scalar Phis;
  Scalar dPhis_dVb;
  Scalar sqrtPhis;
  Scalar dsqrtPhis_dVb;
  Scalar Vth;
  Scalar dVth_dVb;
  Scalar dVth_dVd;
  Scalar Vgst;
  Scalar dVgst_dVg;
  Scalar dVgst_dVb;
  Scalar dVgs_eff_dVg;
  Scalar Nvtms;
  Scalar Nvtmd;
  Scalar Vgdt;
  Scalar Vgsaddvth;
  Scalar Vgsaddvth2;
  Scalar Vgsaddvth1o3;
  Scalar Vtm;
  Scalar Vtm0;
  Scalar n;
  Scalar dn_dVb;
  Scalar dn_dVd;
  Scalar voffcv;
  Scalar noff;
  Scalar dnoff_dVd;
  Scalar dnoff_dVb;
  Scalar ExpArg;
  Scalar ExpArg1;
  Scalar V0;
  Scalar CoxWLcen;
  Scalar QovCox;
  Scalar LINK;
  Scalar DeltaPhi;
  Scalar dDeltaPhi_dVg;
  Scalar VgDP;
  Scalar dVgDP_dVg;
  Scalar Cox;
  Scalar Tox;
  Scalar Tcen;
  Scalar dTcen_dVg;
  Scalar dTcen_dVd;
  Scalar dTcen_dVb;
  Scalar Ccen;
  Scalar Coxeff;
  Scalar dCoxeff_dVd;
  Scalar dCoxeff_dVg;
  Scalar dCoxeff_dVb;
  Scalar Denomi;
  Scalar dDenomi_dVg;
  Scalar dDenomi_dVd;
  Scalar dDenomi_dVb;
  Scalar ueff;
  Scalar dueff_dVg;
  Scalar dueff_dVd;
  Scalar dueff_dVb;
  Scalar Esat;
  Scalar dEsat_dVg;
  Scalar dEsat_dVd;
  Scalar dEsat_dVb;
  Scalar Vdsat;
  Scalar Vdsat0;
  Scalar EsatL;
  Scalar dEsatL_dVg;
  Scalar dEsatL_dVd;
  Scalar dEsatL_dVb;
  Scalar Ilimit;
  Scalar Iexp;
  Scalar dIexp_dVg;
  Scalar dIexp_dVd;
  Scalar dIexp_dVb;
  Scalar dVdsat_dVg;
  Scalar dVdsat_dVb;
  Scalar dVdsat_dVd;
  Scalar Vasat;
  Scalar dAlphaz_dVg;
  Scalar dAlphaz_dVb;
  Scalar dVasat_dVg;
  Scalar dVasat_dVb;
  Scalar dVasat_dVd;
  Scalar Va;
  Scalar Va2;
  Scalar dVa_dVd;
  Scalar dVa_dVg;
  Scalar dVa_dVb;
  Scalar Vbseff;
  Scalar dVbseff_dVb;
  Scalar VbseffCV;
  Scalar dVbseffCV_dVb;
  Scalar Arg1;
  Scalar Arg2;
  Scalar One_Third_CoxWL;
  Scalar Two_Third_CoxWL;
  Scalar Alphaz;
  Scalar CoxWL;
  Scalar T0;
  Scalar dT0_dVg;
  Scalar dT0_dVd;
  Scalar dT0_dVb;
  Scalar T1;
  Scalar dT1_dVg;
  Scalar dT1_dVd;
  Scalar dT1_dVb;
  Scalar T2;
  Scalar dT2_dVg;
  Scalar dT2_dVd;
  Scalar dT2_dVb;
  Scalar T3;
  Scalar dT3_dVg;
  Scalar dT3_dVd;
  Scalar dT3_dVb;
  Scalar T4;
  Scalar dT4_dVg;
  Scalar dT4_dVd;
  Scalar dT4_dVb;
  Scalar T5;
  Scalar dT5_dVg;
  Scalar dT5_dVd;
  Scalar dT5_dVb;
  Scalar T6;
  Scalar dT6_dVg;
  Scalar dT6_dVd;
  Scalar dT6_dVb;
  Scalar T7;
  Scalar dT7_dVg;
  Scalar dT7_dVd;
  Scalar dT7_dVb;
  Scalar T8;
  Scalar dT8_dVg;
  Scalar dT8_dVd;
  Scalar dT8_dVb;
  Scalar T9;
  Scalar dT9_dVg;
  Scalar dT9_dVd;
  Scalar dT9_dVb;
  Scalar T10;
  Scalar dT10_dVg;
  Scalar dT10_dVb;
  Scalar dT10_dVd;
  Scalar T11;
  Scalar T12;
  Scalar T13;
  Scalar T14;
  Scalar tmp;
  Scalar Abulk;
  Scalar dAbulk_dVb;
  Scalar Abulk0;
  Scalar dAbulk0_dVb;
  Scalar Cclm;
  Scalar dCclm_dVg;
  Scalar dCclm_dVd;
  Scalar dCclm_dVb;
  Scalar FP;
  Scalar dFP_dVg;
  Scalar PvagTerm;
  Scalar dPvagTerm_dVg;
  Scalar dPvagTerm_dVd;
  Scalar dPvagTerm_dVb;
  Scalar VADITS;
  Scalar dVADITS_dVg;
  Scalar dVADITS_dVd;
  Scalar Lpe_Vb;
  Scalar DITS_Sft;
  Scalar dDITS_Sft_dVb;
  Scalar dDITS_Sft_dVd;
  Scalar VACLM;
  Scalar dVACLM_dVg;
  Scalar dVACLM_dVd;
  Scalar dVACLM_dVb;
  Scalar VADIBL;
  Scalar dVADIBL_dVg;
  Scalar dVADIBL_dVd;
  Scalar dVADIBL_dVb;
  Scalar Xdep;
  Scalar dXdep_dVb;
  Scalar lt1;
  Scalar dlt1_dVb;
  Scalar ltw;
  Scalar dltw_dVb;
  Scalar Delt_vth;
  Scalar dDelt_vth_dVb;
  Scalar Theta0;
  Scalar dTheta0_dVb;
  Scalar Theta1;
  Scalar dTheta1_dVb;
  Scalar Thetarout;
  Scalar dThetarout_dVb;
  Scalar TempRatio;
  Scalar tmp1;
  Scalar tmp2;
  Scalar tmp3;
  Scalar tmp4;
  Scalar DIBL_Sft;
  Scalar dDIBL_Sft_dVd;
  Scalar DIBL_fact;
  Scalar Lambda;
  Scalar dLambda_dVg;
  Scalar Idtot;
  Scalar Ibtot;
  Scalar a1;
  Scalar ScalingFactor;
  Scalar Vgsteff;
  Scalar dVgsteff_dVg;
  Scalar dVgsteff_dVd;
  Scalar dVgsteff_dVb;
  Scalar Vdseff;
  Scalar dVdseff_dVg;
  Scalar dVdseff_dVd;
  Scalar dVdseff_dVb;
  Scalar VdseffCV;
  Scalar dVdseffCV_dVg;
  Scalar dVdseffCV_dVd;
  Scalar dVdseffCV_dVb;
  Scalar diffVds;
  Scalar diffVdsCV;
  Scalar dAbulk_dVg;
  Scalar beta;
  Scalar dbeta_dVg;
  Scalar dbeta_dVd;
  Scalar dbeta_dVb;
  Scalar gche;
  Scalar dgche_dVg;
  Scalar dgche_dVd;
  Scalar dgche_dVb;
  Scalar fgche1;
  Scalar dfgche1_dVg;
  Scalar dfgche1_dVd;
  Scalar dfgche1_dVb;
  Scalar fgche2;
  Scalar dfgche2_dVg;
  Scalar dfgche2_dVd;
  Scalar dfgche2_dVb;
  Scalar Idl;
  Scalar dIdl_dVg;
  Scalar dIdl_dVd;
  Scalar dIdl_dVb;
  Scalar Idsa;
  Scalar dIdsa_dVg;
  Scalar dIdsa_dVd;
  Scalar dIdsa_dVb;
  Scalar Ids;
  Scalar Gm;
  Scalar Gds;
  Scalar Gmb;
  Scalar devbs_dvb;
  Scalar devbd_dvb;
  Scalar Isub;
  Scalar Gbd;
  Scalar Gbg;
  Scalar Gbb;
  Scalar VASCBE;
  Scalar dVASCBE_dVg;
  Scalar dVASCBE_dVd;
  Scalar dVASCBE_dVb;
  Scalar CoxeffWovL;
  Scalar Rds;
  Scalar dRds_dVg;
  Scalar dRds_dVb;
  Scalar WVCox;
  Scalar WVCoxRds;
  Scalar Vgst2Vtm;
  Scalar VdsatCV;
  Scalar dVdsatCV_dVd;
  Scalar dVdsatCV_dVg;
  Scalar dVdsatCV_dVb;
  Scalar Leff;
  Scalar Weff;
  Scalar dWeff_dVg;
  Scalar dWeff_dVb;
  Scalar AbulkCV;
  Scalar dAbulkCV_dVb;
  Scalar qcheq;
  Scalar qdef;
  Scalar gqdef;
  Scalar cqdef;
  Scalar cqcheq;
  Scalar gcqdb;
  Scalar gcqsb;
  Scalar gcqgb;
  Scalar gcqbb;
  Scalar dxpart;
  Scalar sxpart;
  Scalar ggtg;
  Scalar ggtd;
  Scalar ggts;
  Scalar ggtb;
  Scalar ddxpart_dVd;
  Scalar ddxpart_dVg;
  Scalar ddxpart_dVb;
  Scalar ddxpart_dVs;
  Scalar dsxpart_dVd;
  Scalar dsxpart_dVg;
  Scalar dsxpart_dVb;
  Scalar dsxpart_dVs;
  Scalar gbspsp;
  Scalar gbbdp;
  Scalar gbbsp;
  Scalar gbspg;
  Scalar gbspb;
  Scalar gbspdp;
  Scalar gbdpdp;
  Scalar gbdpg;
  Scalar gbdpb;
  Scalar gbdpsp;
  Scalar qgdo;
  Scalar qgso;
  Scalar cgdo;
  Scalar cgso;
  Scalar cqbs;
  Scalar cqbd;
  Scalar Cgg;
  Scalar Cgd;
  Scalar Cgs;
  Scalar Cgb;
  Scalar Cdg;
  Scalar Cdd;
  Scalar Cds;
  Scalar Cdb;
  Scalar Qg;
  Scalar Qd;
  Scalar Csg;
  Scalar Csd;
  Scalar Css;
  Scalar Csb;
  Scalar Cbg;
  Scalar Cbd;
  Scalar Cbs;
  Scalar Cbb;
  Scalar Qs;
  Scalar Qb;
  Scalar Cgg1;
  Scalar Cgb1;
  Scalar Cgd1;
  Scalar Cbg1;
  Scalar Cbb1;
  Scalar Cbd1;
  Scalar Csg1;
  Scalar Csd1;
  Scalar Csb1;
  Scalar Qac0;
  Scalar Qsub0;
  Scalar dQac0_dVg;
  Scalar dQac0_dVb;
  Scalar dQsub0_dVg;
  Scalar dQsub0_dVd;
  Scalar dQsub0_dVb;
  Scalar ggidld;
  Scalar ggidlg;
  Scalar ggidlb;
  Scalar ggisld;
  Scalar ggislg;
  Scalar ggislb;
  Scalar ggisls;
  Scalar Igisl;
  Scalar Ggisld;
  Scalar Ggislg;
  Scalar Ggislb;
  Scalar Ggisls;
  Scalar Nvtmrs;
  Scalar Nvtmrssw;
  Scalar Nvtmrsswg;
  Scalar vs;
  Scalar Fsevl;
  Scalar dvs_dVg;
  Scalar dvs_dVd;
  Scalar dvs_dVb;
  Scalar dFsevl_dVg;
  Scalar dFsevl_dVd;
  Scalar dFsevl_dVb;
  Scalar vgdx;
  Scalar vgsx;
  struct bsim4SizeDependParam * pParam;
  int ByPass;
  int ChargeComputationNeeded;
  int error;
  int Check;
  int Check1;
  int Check2;
  (ScalingFactor = replayContext.literal(0x1.12e0be826d695p-30));
  (ChargeComputationNeeded = ((((((ckt)->CKTmode & (((((1 << 1)) | ((1 << 2))) | ((1 << 3)))))) || (((((ckt)->CKTmode & ((1 << 9)))) && (((ckt)->CKTmode & ((1 << 8)))))))) ? 1 : 0));
  (ChargeComputationNeeded = 1);
  for (; (model != (BSIM4model *)(((void *)(0)))); (model = (model)->BSIM4nextModel)) {
    replayContext.iteration();
{
      for ((here = (model)->BSIM4instances); (here != (BSIM4instance *)(((void *)(0)))); (here = (here)->BSIM4nextInstance)) {
        replayContext.iteration();
{
          (Check = (Check1 = (Check2 = 1)));
          (ByPass = 0);
          (pParam = (here)->pParam);
          if ((((ckt)->CKTmode & ((1 << 3))))) {
            (vds = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))));
            (vgs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))));
            (vbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))));
            (vges = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))));
            (vgms = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))));
            (vdbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))));
            (vsbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))));
            (vses = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))));
            (vdes = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))));
            (qdef = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 27))));
          } else           if ((((ckt)->CKTmode & ((1 << 4))))) {
            (vds = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 3))));
            (vgs = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 2))));
            (vbs = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 1))));
            (vges = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 7))));
            (vgms = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 8))));
            (vdbs = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 4))));
            (vsbs = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 6))));
            (vses = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 9))));
            (vdes = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 10))));
            (qdef = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 27))));
          } else           if (((((ckt)->CKTmode & ((1 << 5)))) && (!(here)->BSIM4off))) {
            (vds = replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4icVDS, 2245));
            (vgs = (vges = (vgms = replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4icVGS, 2246))));
            (vbs = (vdbs = (vsbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4icVBS, 2247))));
            if (replayContext.compare(Comparison::greater, vds, replayContext.literal(0x0.0p+0), 2248)) {
              (vdes = replayContext.add(vds, replayContext.literal(0x1.47ae147ae147bp-7), 2249));
              (vses = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.47ae147ae147bp-7), 2250));
            } else             if (replayContext.compare(Comparison::less, vds, replayContext.literal(0x0.0p+0), 2251)) {
              (vdes = replayContext.sub(vds, replayContext.literal(0x1.47ae147ae147bp-7), 2252));
              (vses = replayContext.literal(0x1.47ae147ae147bp-7));
            } else             (vdes = (vses = replayContext.literal(0x0.0p+0)));
            (qdef = replayContext.literal(0x0.0p+0));
            if (((((replayContext.compare(Comparison::equal, vds, replayContext.literal(0x0.0p+0), 2253)) && (replayContext.compare(Comparison::equal, vgs, replayContext.literal(0x0.0p+0), 2254))) && (replayContext.compare(Comparison::equal, vbs, replayContext.literal(0x0.0p+0), 2255))) && (((((ckt)->CKTmode & ((((((1 << 2)) | ((1 << 1))) | ((1 << 0))) | ((1 << 10)))))) || ((!(((ckt)->CKTmode & ((1 << 8)))))))))) {
              (vds = replayContext.literal(0x1.999999999999ap-4));
              (vdes = replayContext.literal(0x1.c28f5c28f5c29p-4));
              (vses = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.47ae147ae147bp-7), 2256));
              (vgs = (vges = (vgms = replayContext.add(replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 2257), replayContext.literal(0x1.999999999999ap-4), 2258))));
              (vbs = (vdbs = (vsbs = replayContext.literal(0x0.0p+0))));
            }
          } else           if (((((ckt)->CKTmode & ((((1 << 5)) | ((1 << 6)))))) && ((here)->BSIM4off))) {
            (vds = (vgs = (vbs = (vges = (vgms = replayContext.literal(0x0.0p+0))))));
            (vdbs = (vsbs = (vdes = (vses = (qdef = replayContext.literal(0x0.0p+0))))));
          } else {
            if ((((ckt)->CKTmode & ((1 << 7))))) {
              (xfact = replayContext.div((ckt)->CKTdelta, ((ckt)->CKTdeltaOld)[1], 2259));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 3))));
              (vds = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2260)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 3)))), 2261), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 3)))), 2262)), 2263));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 2))));
              (vgs = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2264)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 2)))), 2265), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 2)))), 2266)), 2267));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 7))));
              (vges = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2268)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 7)))), 2269), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 7)))), 2270)), 2271));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 8))));
              (vgms = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2272)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 8)))), 2273), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 8)))), 2274)), 2275));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 1))));
              (vbs = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2276)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 1)))), 2277), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 1)))), 2278)), 2279));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))) = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2280));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 4))));
              (vdbs = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2281)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 4)))), 2282), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 4)))), 2283)), 2284));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))) = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2285));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 6))));
              (vsbs = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2286)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 6)))), 2287), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 6)))), 2288)), 2289));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 9))));
              (vses = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2290)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 9)))), 2291), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 9)))), 2292)), 2293));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 10))));
              (vdes = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2294)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 10)))), 2295), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 10)))), 2296)), 2297));
              ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 27))) = (*((((ckt)->CKTstate1 + (here)->BSIM4states) + 27))));
              (qdef = replayContext.sub(replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), xfact, 2298)), ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 27)))), 2299), (replayContext.mul(xfact, ((*((((ckt)->CKTstate2 + (here)->BSIM4states) + 27)))), 2300)), 2301));
            } else {
              (vds = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4dNodePrime))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2302)), 2303));
              (vgs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4gNodePrime))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2304)), 2305));
              (vbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4bNodePrime))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2306)), 2307));
              (vges = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4gNodeExt))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2308)), 2309));
              (vgms = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4gNodeMid))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2310)), 2311));
              (vdbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4dbNode))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2312)), 2313));
              (vsbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4sbNode))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2314)), 2315));
              (vses = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4sNode))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2316)), 2317));
              (vdes = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub((*(((ckt)->CKTrhsOld + (here)->BSIM4dNode))), (*(((ckt)->CKTrhsOld + (here)->BSIM4sNodePrime))), 2318)), 2319));
              (qdef = replayContext.mul(replayContext.scalar((model)->BSIM4type), ((*(((ckt)->CKTrhsOld + (here)->BSIM4qNode)))), 2320));
            }
            (vgdo = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2321));
            (vgedo = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2322));
            (vgmdo = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2323));
            (vbd = replayContext.sub(vbs, vds, 2324));
            (vdbd = replayContext.sub(vdbs, vds, 2325));
            (vgd = replayContext.sub(vgs, vds, 2326));
            (vged = replayContext.sub(vges, vds, 2327));
            (vgmd = replayContext.sub(vgms, vds, 2328));
            (delvbd = replayContext.sub(vbd, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))), 2329));
            (delvdbd = replayContext.sub(vdbd, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))), 2330));
            (delvgd = replayContext.sub(vgd, vgdo, 2331));
            (delvged = replayContext.sub(vged, vgedo, 2332));
            (delvgmd = replayContext.sub(vgmd, vgmdo, 2333));
            (delvds = replayContext.sub(vds, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2334));
            (delvgs = replayContext.sub(vgs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))), 2335));
            (delvges = replayContext.sub(vges, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), 2336));
            (delvgms = replayContext.sub(vgms, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))), 2337));
            (delvbs = replayContext.sub(vbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))), 2338));
            (delvdbs = replayContext.sub(vdbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))), 2339));
            (delvsbs = replayContext.sub(vsbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))), 2340));
            (delvses = replayContext.sub(vses, ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9)))), 2341));
            (vdedo = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2342));
            (delvdes = replayContext.sub(vdes, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))), 2343));
            (delvded = replayContext.sub(replayContext.sub(vdes, vds, 2344), vdedo, 2345));
            (delvbd_jct = (((!(here)->BSIM4rbodyMod)) ? delvbd : delvdbd));
            (delvbs_jct = (((!(here)->BSIM4rbodyMod)) ? delvbs : delvsbs));
            if (((here)->BSIM4mode >= 0)) {
              (Idtot = replayContext.add(replayContext.sub(replayContext.add((here)->BSIM4cd, (here)->BSIM4csub, 2346), (here)->BSIM4cbd, 2347), (here)->BSIM4Igidl, 2348));
              (cdhat = replayContext.add(replayContext.add(replayContext.add(replayContext.sub(Idtot, replayContext.mul((here)->BSIM4gbd, delvbd_jct, 2349), 2350), replayContext.mul((replayContext.add(replayContext.add((here)->BSIM4gmbs, (here)->BSIM4gbbs, 2351), (here)->BSIM4ggidlb, 2352)), delvbs, 2353), 2354), replayContext.mul((replayContext.add(replayContext.add((here)->BSIM4gm, (here)->BSIM4gbgs, 2355), (here)->BSIM4ggidlg, 2356)), delvgs, 2357), 2358), replayContext.mul((replayContext.add(replayContext.add((here)->BSIM4gds, (here)->BSIM4gbds, 2359), (here)->BSIM4ggidld, 2360)), delvds, 2361), 2362));
              (Ibtot = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4cbs, (here)->BSIM4cbd, 2363), (here)->BSIM4Igidl, 2364), (here)->BSIM4Igisl, 2365), (here)->BSIM4csub, 2366));
              (cbhat = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(Ibtot, replayContext.mul((here)->BSIM4gbd, delvbd_jct, 2367), 2368), replayContext.mul((here)->BSIM4gbs, delvbs_jct, 2369), 2370), replayContext.mul((replayContext.add((here)->BSIM4gbbs, (here)->BSIM4ggidlb, 2371)), delvbs, 2372), 2373), replayContext.mul((replayContext.add((here)->BSIM4gbgs, (here)->BSIM4ggidlg, 2374)), delvgs, 2375), 2376), replayContext.mul((replayContext.sub(replayContext.add((here)->BSIM4gbds, (here)->BSIM4ggidld, 2377), (here)->BSIM4ggisls, 2378)), delvds, 2379), 2380), replayContext.mul((here)->BSIM4ggislg, delvgd, 2381), 2382), replayContext.mul((here)->BSIM4ggislb, delvbd, 2383), 2384));
              (Igstot = replayContext.add((here)->BSIM4Igs, (here)->BSIM4Igcs, 2385));
              (cgshat = replayContext.add(replayContext.add(replayContext.add(Igstot, replayContext.mul((replayContext.add((here)->BSIM4gIgsg, (here)->BSIM4gIgcsg, 2386)), delvgs, 2387), 2388), replayContext.mul((here)->BSIM4gIgcsd, delvds, 2389), 2390), replayContext.mul((here)->BSIM4gIgcsb, delvbs, 2391), 2392));
              (Igdtot = replayContext.add((here)->BSIM4Igd, (here)->BSIM4Igcd, 2393));
              (cgdhat = replayContext.add(replayContext.add(replayContext.add(replayContext.add(Igdtot, replayContext.mul((here)->BSIM4gIgdg, delvgd, 2394), 2395), replayContext.mul((here)->BSIM4gIgcdg, delvgs, 2396), 2397), replayContext.mul((here)->BSIM4gIgcdd, delvds, 2398), 2399), replayContext.mul((here)->BSIM4gIgcdb, delvbs, 2400), 2401));
              (Igbtot = (here)->BSIM4Igb);
              (cgbhat = replayContext.add(replayContext.add(replayContext.add((here)->BSIM4Igb, replayContext.mul((here)->BSIM4gIgbg, delvgs, 2402), 2403), replayContext.mul((here)->BSIM4gIgbd, delvds, 2404), 2405), replayContext.mul((here)->BSIM4gIgbb, delvbs, 2406), 2407));
            } else {
              (Idtot = replayContext.sub(replayContext.add((here)->BSIM4cd, (here)->BSIM4cbd, 2408), (here)->BSIM4Igidl, 2409));
              (cdhat = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(replayContext.add(Idtot, replayContext.mul((here)->BSIM4gbd, delvbd_jct, 2410), 2411), replayContext.mul((here)->BSIM4gmbs, delvbd, 2412), 2413), replayContext.mul((here)->BSIM4gm, delvgd, 2414), 2415), replayContext.mul((replayContext.add((here)->BSIM4gds, (here)->BSIM4ggidls, 2416)), delvds, 2417), 2418), replayContext.mul((here)->BSIM4ggidlg, delvgs, 2419), 2420), replayContext.mul((here)->BSIM4ggidlb, delvbs, 2421), 2422));
              (Ibtot = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4cbs, (here)->BSIM4cbd, 2423), (here)->BSIM4Igidl, 2424), (here)->BSIM4Igisl, 2425), (here)->BSIM4csub, 2426));
              (cbhat = replayContext.sub(replayContext.sub(replayContext.add(replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(Ibtot, replayContext.mul((here)->BSIM4gbs, delvbs_jct, 2427), 2428), replayContext.mul((here)->BSIM4gbd, delvbd_jct, 2429), 2430), replayContext.mul((replayContext.add((here)->BSIM4gbbs, (here)->BSIM4ggislb, 2431)), delvbd, 2432), 2433), replayContext.mul((replayContext.add((here)->BSIM4gbgs, (here)->BSIM4ggislg, 2434)), delvgd, 2435), 2436), replayContext.mul((replayContext.sub(replayContext.add((here)->BSIM4gbds, (here)->BSIM4ggisld, 2437), (here)->BSIM4ggidls, 2438)), delvds, 2439), 2440), replayContext.mul((here)->BSIM4ggidlg, delvgs, 2441), 2442), replayContext.mul((here)->BSIM4ggidlb, delvbs, 2443), 2444));
              (Igstot = replayContext.add((here)->BSIM4Igs, (here)->BSIM4Igcd, 2445));
              (cgshat = replayContext.add(replayContext.sub(replayContext.add(replayContext.add(Igstot, replayContext.mul((here)->BSIM4gIgsg, delvgs, 2446), 2447), replayContext.mul((here)->BSIM4gIgcdg, delvgd, 2448), 2449), replayContext.mul((here)->BSIM4gIgcdd, delvds, 2450), 2451), replayContext.mul((here)->BSIM4gIgcdb, delvbd, 2452), 2453));
              (Igdtot = replayContext.add((here)->BSIM4Igd, (here)->BSIM4Igcs, 2454));
              (cgdhat = replayContext.add(replayContext.sub(replayContext.add(Igdtot, replayContext.mul((replayContext.add((here)->BSIM4gIgdg, (here)->BSIM4gIgcsg, 2455)), delvgd, 2456), 2457), replayContext.mul((here)->BSIM4gIgcsd, delvds, 2458), 2459), replayContext.mul((here)->BSIM4gIgcsb, delvbd, 2460), 2461));
              (Igbtot = (here)->BSIM4Igb);
              (cgbhat = replayContext.add(replayContext.sub(replayContext.add((here)->BSIM4Igb, replayContext.mul((here)->BSIM4gIgbg, delvgd, 2462), 2463), replayContext.mul((here)->BSIM4gIgbd, delvds, 2464), 2465), replayContext.mul((here)->BSIM4gIgbb, delvbd, 2466), 2467));
            }
            (Isestot = replayContext.mul((here)->BSIM4gstot, ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9)))), 2468));
            (cseshat = replayContext.add(replayContext.add(replayContext.add(replayContext.add(Isestot, replayContext.mul((here)->BSIM4gstot, delvses, 2469), 2470), replayContext.mul((here)->BSIM4gstotd, delvds, 2471), 2472), replayContext.mul((here)->BSIM4gstotg, delvgs, 2473), 2474), replayContext.mul((here)->BSIM4gstotb, delvbs, 2475), 2476));
            (Idedtot = replayContext.mul((here)->BSIM4gdtot, vdedo, 2477));
            (cdedhat = replayContext.add(replayContext.add(replayContext.add(replayContext.add(Idedtot, replayContext.mul((here)->BSIM4gdtot, delvded, 2478), 2479), replayContext.mul((here)->BSIM4gdtotd, delvds, 2480), 2481), replayContext.mul((here)->BSIM4gdtotg, delvgs, 2482), 2483), replayContext.mul((here)->BSIM4gdtotb, delvbs, 2484), 2485));
            if ((((!(((ckt)->CKTmode & ((1 << 7)))))) && ((ckt)->CKTbypass)))             if ((replayContext.compare(Comparison::less, replayContext.abs(delvds, 2486), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vds, 2487)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2488)), 2489) ? (replayContext.abs(vds, 2490)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2491)))), 2492), (ckt)->CKTvoltTol, 2493)), 2494)))             if ((replayContext.compare(Comparison::less, replayContext.abs(delvgs, 2495), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vgs, 2496)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))), 2497)), 2498) ? (replayContext.abs(vgs, 2499)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))), 2500)))), 2501), (ckt)->CKTvoltTol, 2502)), 2503)))             if ((replayContext.compare(Comparison::less, replayContext.abs(delvbs, 2504), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vbs, 2505)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))), 2506)), 2507) ? (replayContext.abs(vbs, 2508)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))), 2509)))), 2510), (ckt)->CKTvoltTol, 2511)), 2512)))             if ((replayContext.compare(Comparison::less, replayContext.abs(delvbd, 2513), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vbd, 2514)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))), 2515)), 2516) ? (replayContext.abs(vbd, 2517)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))), 2518)))), 2519), (ckt)->CKTvoltTol, 2520)), 2521)))             if ((((((here)->BSIM4rgateMod == 0)) || (((here)->BSIM4rgateMod == 1))) || (replayContext.compare(Comparison::less, replayContext.abs(delvges, 2522), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vges, 2523)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), 2524)), 2525) ? (replayContext.abs(vges, 2526)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), 2527)))), 2528), (ckt)->CKTvoltTol, 2529)), 2530))))             if (((((here)->BSIM4rgateMod != 3)) || (replayContext.compare(Comparison::less, replayContext.abs(delvgms, 2531), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vgms, 2532)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))), 2533)), 2534) ? (replayContext.abs(vgms, 2535)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))), 2536)))), 2537), (ckt)->CKTvoltTol, 2538)), 2539))))             if ((((!(here)->BSIM4rbodyMod)) || (replayContext.compare(Comparison::less, replayContext.abs(delvdbs, 2540), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vdbs, 2541)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))), 2542)), 2543) ? (replayContext.abs(vdbs, 2544)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))), 2545)))), 2546), (ckt)->CKTvoltTol, 2547)), 2548))))             if ((((!(here)->BSIM4rbodyMod)) || (replayContext.compare(Comparison::less, replayContext.abs(delvdbd, 2549), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vdbd, 2550)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))), 2551)), 2552) ? (replayContext.abs(vdbd, 2553)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))), 2554)))), 2555), (ckt)->CKTvoltTol, 2556)), 2557))))             if ((((!(here)->BSIM4rbodyMod)) || (replayContext.compare(Comparison::less, replayContext.abs(delvsbs, 2558), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vsbs, 2559)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))), 2560)), 2561) ? (replayContext.abs(vsbs, 2562)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))), 2563)))), 2564), (ckt)->CKTvoltTol, 2565)), 2566))))             if ((((!(model)->BSIM4rdsMod)) || (replayContext.compare(Comparison::less, replayContext.abs(delvses, 2567), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vses, 2568)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))), 2569)), 2570) ? (replayContext.abs(vses, 2571)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))), 2572)))), 2573), (ckt)->CKTvoltTol, 2574)), 2575))))             if ((((!(model)->BSIM4rdsMod)) || (replayContext.compare(Comparison::less, replayContext.abs(delvdes, 2576), (replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(vdes, 2577)), (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))), 2578)), 2579) ? (replayContext.abs(vdes, 2580)) : (replayContext.abs((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))), 2581)))), 2582), (ckt)->CKTvoltTol, 2583)), 2584))))             if ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cdhat, Idtot, 2585), 2586), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cdhat, 2587)), (replayContext.abs(Idtot, 2588)), 2589) ? (replayContext.abs(cdhat, 2590)) : (replayContext.abs(Idtot, 2591)))), 2592), (ckt)->CKTabstol, 2593), 2594)))             if ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cbhat, Ibtot, 2595), 2596), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cbhat, 2597)), (replayContext.abs(Ibtot, 2598)), 2599) ? (replayContext.abs(cbhat, 2600)) : (replayContext.abs(Ibtot, 2601)))), 2602), (ckt)->CKTabstol, 2603), 2604)))             if ((((!(model)->BSIM4igcMod)) || ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cgshat, Igstot, 2605), 2606), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgshat, 2607)), (replayContext.abs(Igstot, 2608)), 2609) ? (replayContext.abs(cgshat, 2610)) : (replayContext.abs(Igstot, 2611)))), 2612), (ckt)->CKTabstol, 2613), 2614)))))             if ((((!(model)->BSIM4igcMod)) || ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cgdhat, Igdtot, 2615), 2616), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgdhat, 2617)), (replayContext.abs(Igdtot, 2618)), 2619) ? (replayContext.abs(cgdhat, 2620)) : (replayContext.abs(Igdtot, 2621)))), 2622), (ckt)->CKTabstol, 2623), 2624)))))             if ((((!(model)->BSIM4igbMod)) || ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cgbhat, Igbtot, 2625), 2626), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgbhat, 2627)), (replayContext.abs(Igbtot, 2628)), 2629) ? (replayContext.abs(cgbhat, 2630)) : (replayContext.abs(Igbtot, 2631)))), 2632), (ckt)->CKTabstol, 2633), 2634)))))             if ((((!(model)->BSIM4rdsMod)) || ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cseshat, Isestot, 2635), 2636), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cseshat, 2637)), (replayContext.abs(Isestot, 2638)), 2639) ? (replayContext.abs(cseshat, 2640)) : (replayContext.abs(Isestot, 2641)))), 2642), (ckt)->CKTabstol, 2643), 2644)))))             if ((((!(model)->BSIM4rdsMod)) || ((replayContext.compare(Comparison::less, replayContext.abs(replayContext.sub(cdedhat, Idedtot, 2645), 2646), replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cdedhat, 2647)), (replayContext.abs(Idedtot, 2648)), 2649) ? (replayContext.abs(cdedhat, 2650)) : (replayContext.abs(Idedtot, 2651)))), 2652), (ckt)->CKTabstol, 2653), 2654))))) {
              (vds = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))));
              (vgs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))));
              (vbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))));
              (vges = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))));
              (vgms = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))));
              (vbd = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))));
              (vdbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))));
              (vdbd = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))));
              (vsbs = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))));
              (vses = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))));
              (vdes = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))));
              (vgd = replayContext.sub(vgs, vds, 2655));
              (vgb = replayContext.sub(vgs, vbs, 2656));
              (vged = replayContext.sub(vges, vds, 2657));
              (vgmd = replayContext.sub(vgms, vds, 2658));
              (vgmb = replayContext.sub(vgms, vbs, 2659));
              (vbs_jct = (((!(here)->BSIM4rbodyMod)) ? vbs : vsbs));
              (vbd_jct = (((!(here)->BSIM4rbodyMod)) ? vbd : vdbd));
              (cdrain = (here)->BSIM4cd);
              if (((((ckt)->CKTmode & ((((1 << 2)) | ((1 << 1)))))) || (((((ckt)->CKTmode & ((1 << 9)))) && (((ckt)->CKTmode & ((1 << 8)))))))) {
                (ByPass = 1);
                (qgate = (here)->BSIM4qgate);
                (qbulk = (here)->BSIM4qbulk);
                (qdrn = (here)->BSIM4qdrn);
                (cgdo = (here)->BSIM4cgdo);
                (qgdo = (here)->BSIM4qgdo);
                (cgso = (here)->BSIM4cgso);
                (qgso = (here)->BSIM4qgso);
                goto line755;
              } else               goto line850;
            }
            (von = (here)->BSIM4von);
            if (replayContext.compare(Comparison::greaterEqual, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), replayContext.literal(0x0.0p+0), 2660)) {
              (vgs = cs_exact_fet_bias(replayContext, vgs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))), von));
              (vds = replayContext.sub(vgs, vgd, 2661));
              (vds = cs_exact_drain_bias(replayContext, vds, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3)))));
              (vgd = replayContext.sub(vgs, vds, 2662));
              if (((here)->BSIM4rgateMod == 3)) {
                (vges = cs_exact_fet_bias(replayContext, vges, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), von));
                (vgms = cs_exact_fet_bias(replayContext, vgms, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))), von));
                (vged = replayContext.sub(vges, vds, 2663));
                (vgmd = replayContext.sub(vgms, vds, 2664));
              } else               if (((((here)->BSIM4rgateMod == 1)) || (((here)->BSIM4rgateMod == 2)))) {
                (vges = cs_exact_fet_bias(replayContext, vges, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))), von));
                (vged = replayContext.sub(vges, vds, 2665));
              }
              if ((model)->BSIM4rdsMod) {
                (vdes = cs_exact_drain_bias(replayContext, vdes, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10)))));
                (vses = replayContext.sub(replayContext.literal(0), cs_exact_drain_bias(replayContext, replayContext.sub(replayContext.literal(0), vses, 2666), replayContext.sub(replayContext.literal(0), ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9)))), 2667)), 2668));
              }
            } else {
              (vgd = cs_exact_fet_bias(replayContext, vgd, vgdo, von));
              (vds = replayContext.sub(vgs, vgd, 2669));
              (vds = replayContext.sub(replayContext.literal(0), cs_exact_drain_bias(replayContext, replayContext.sub(replayContext.literal(0), vds, 2670), replayContext.sub(replayContext.literal(0), ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3)))), 2671)), 2672));
              (vgs = replayContext.add(vgd, vds, 2673));
              if (((here)->BSIM4rgateMod == 3)) {
                (vged = cs_exact_fet_bias(replayContext, vged, vgedo, von));
                (vges = replayContext.add(vged, vds, 2674));
                (vgmd = cs_exact_fet_bias(replayContext, vgmd, vgmdo, von));
                (vgms = replayContext.add(vgmd, vds, 2675));
              }
              if (((((here)->BSIM4rgateMod == 1)) || (((here)->BSIM4rgateMod == 2)))) {
                (vged = cs_exact_fet_bias(replayContext, vged, vgedo, von));
                (vges = replayContext.add(vged, vds, 2676));
              }
              if ((model)->BSIM4rdsMod) {
                (vdes = replayContext.sub(replayContext.literal(0), cs_exact_drain_bias(replayContext, replayContext.sub(replayContext.literal(0), vdes, 2677), replayContext.sub(replayContext.literal(0), ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10)))), 2678)), 2679));
                (vses = cs_exact_drain_bias(replayContext, vses, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9)))));
              }
            }
            if (replayContext.compare(Comparison::greaterEqual, vds, replayContext.literal(0x0.0p+0), 2680)) {
              (vbs = cs_exact_junction_bias(replayContext, vbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))), (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2681)), 2682), replayContext.literal(0x1.7a4e8d3f78991p-63), 2683)), (model)->BSIM4vcrit, (&Check)));
              (vbd = replayContext.sub(vbs, vds, 2684));
              if ((here)->BSIM4rbodyMod) {
                (vdbs = cs_exact_junction_bias(replayContext, vdbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))), (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2685)), 2686), replayContext.literal(0x1.7a4e8d3f78991p-63), 2687)), (model)->BSIM4vcrit, (&Check1)));
                (vdbd = replayContext.sub(vdbs, vds, 2688));
                (vsbs = cs_exact_junction_bias(replayContext, vsbs, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))), (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2689)), 2690), replayContext.literal(0x1.7a4e8d3f78991p-63), 2691)), (model)->BSIM4vcrit, (&Check2)));
                if ((((Check1 == 0)) && ((Check2 == 0))))                 (Check = 0); else                 (Check = 1);
              }
            } else {
              (vbd = cs_exact_junction_bias(replayContext, vbd, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))), (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2692)), 2693), replayContext.literal(0x1.7a4e8d3f78991p-63), 2694)), (model)->BSIM4vcrit, (&Check)));
              (vbs = replayContext.add(vbd, vds, 2695));
              if ((here)->BSIM4rbodyMod) {
                (vdbd = cs_exact_junction_bias(replayContext, vdbd, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))), (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2696)), 2697), replayContext.literal(0x1.7a4e8d3f78991p-63), 2698)), (model)->BSIM4vcrit, (&Check1)));
                (vdbs = replayContext.add(vdbd, vds, 2699));
                (vsbdo = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))), 2700));
                (vsbd = replayContext.sub(vsbs, vds, 2701));
                (vsbd = cs_exact_junction_bias(replayContext, vsbd, vsbdo, (replayContext.div(replayContext.mul(replayContext.literal(0x1.0b0d1ead00599p-76), (replayContext.add(replayContext.literal(0x1.b000000000000p+4), replayContext.literal(0x1.1126666666666p+8), 2702)), 2703), replayContext.literal(0x1.7a4e8d3f78991p-63), 2704)), (model)->BSIM4vcrit, (&Check2)));
                (vsbs = replayContext.add(vsbd, vds, 2705));
                if ((((Check1 == 0)) && ((Check2 == 0))))                 (Check = 0); else                 (Check = 1);
              }
            }
          }
          (vbd = replayContext.sub(vbs, vds, 2706));
          (vgd = replayContext.sub(vgs, vds, 2707));
          (vgb = replayContext.sub(vgs, vbs, 2708));
          (vged = replayContext.sub(vges, vds, 2709));
          (vgmd = replayContext.sub(vgms, vds, 2710));
          (vgmb = replayContext.sub(vgms, vbs, 2711));
          (vdbd = replayContext.sub(vdbs, vds, 2712));
          (vbs_jct = (((!(here)->BSIM4rbodyMod)) ? vbs : vsbs));
          (vbd_jct = (((!(here)->BSIM4rbodyMod)) ? vbd : vdbd));
          (Nvtms = replayContext.mul((model)->BSIM4vtm, (model)->BSIM4SjctEmissionCoeff, 2713));
          if (((replayContext.compare(Comparison::lessEqual, (here)->BSIM4Aseff, replayContext.literal(0x0.0p+0), 2714)) && (replayContext.compare(Comparison::lessEqual, (here)->BSIM4Pseff, replayContext.literal(0x0.0p+0), 2715)))) {
            (SourceSatCurrent = replayContext.literal(0x1.6849b86a12b9bp-47));
          } else {
            (SourceSatCurrent = replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4Aseff, (model)->BSIM4SjctTempSatCurDensity, 2716), replayContext.mul((here)->BSIM4Pseff, (model)->BSIM4SjctSidewallTempSatCurDensity, 2717), 2718), replayContext.mul(replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 2719), (model)->BSIM4SjctGateSidewallTempSatCurDensity, 2720), 2721));
          }
          if (replayContext.compare(Comparison::lessEqual, SourceSatCurrent, replayContext.literal(0x0.0p+0), 2722)) {
            ((here)->BSIM4gbs = (ckt)->CKTgmin);
            ((here)->BSIM4cbs = replayContext.mul((here)->BSIM4gbs, vbs_jct, 2723));
          } else {
            switch ((model)->BSIM4dioMod) {
              case (0):
                (evbs = replayContext.exp(replayContext.div(vbs_jct, Nvtms, 2724), 2725));
              (T1 = replayContext.mul((model)->BSIM4xjbvs, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (replayContext.add((model)->BSIM4bvs, vbs_jct, 2726)), 2727), Nvtms, 2728), 2729), 2730));
              ((here)->BSIM4gbs = replayContext.add(replayContext.div(replayContext.mul(SourceSatCurrent, (replayContext.add(evbs, T1, 2731)), 2732), Nvtms, 2733), (ckt)->CKTgmin, 2734));
              ((here)->BSIM4cbs = replayContext.add(replayContext.mul(SourceSatCurrent, (replayContext.sub(replayContext.sub(replayContext.add(evbs, (here)->BSIM4XExpBVS, 2735), T1, 2736), replayContext.literal(0x1.0000000000000p+0), 2737)), 2738), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2739), 2740));
              break;
              case (1):
                (T2 = replayContext.div(vbs_jct, Nvtms, 2741));
              if (replayContext.compare(Comparison::less, T2, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2742), 2743)) {
                ((here)->BSIM4gbs = (ckt)->CKTgmin);
                ((here)->BSIM4cbs = replayContext.add(replayContext.mul(SourceSatCurrent, (replayContext.sub(replayContext.literal(0x1.ee001eeac3af4p-50), replayContext.literal(0x1.0000000000000p+0), 2744)), 2745), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2746), 2747));
              } else               if (replayContext.compare(Comparison::lessEqual, vbs_jct, (here)->BSIM4vjsmFwd, 2748)) {
                (evbs = replayContext.exp(T2, 2749));
                ((here)->BSIM4gbs = replayContext.add(replayContext.div(replayContext.mul(SourceSatCurrent, evbs, 2750), Nvtms, 2751), (ckt)->CKTgmin, 2752));
                ((here)->BSIM4cbs = replayContext.add(replayContext.mul(SourceSatCurrent, (replayContext.sub(evbs, replayContext.literal(0x1.0000000000000p+0), 2753)), 2754), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2755), 2756));
              } else {
                (T0 = replayContext.div((here)->BSIM4IVjsmFwd, Nvtms, 2757));
                ((here)->BSIM4gbs = replayContext.add(T0, (ckt)->CKTgmin, 2758));
                ((here)->BSIM4cbs = replayContext.add(replayContext.add(replayContext.sub((here)->BSIM4IVjsmFwd, SourceSatCurrent, 2759), replayContext.mul(T0, (replayContext.sub(vbs_jct, (here)->BSIM4vjsmFwd, 2760)), 2761), 2762), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2763), 2764));
              }
              break;
              case (2):
                if (replayContext.compare(Comparison::less, vbs_jct, (here)->BSIM4vjsmRev, 2765)) {
                  (T0 = replayContext.div(vbs_jct, Nvtms, 2766));
                  if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2767), 2768)) {
                    (evbs = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (devbs_dvb = replayContext.literal(0x0.0p+0));
                  } else {
                    (evbs = replayContext.exp(T0, 2769));
                    (devbs_dvb = replayContext.div(evbs, Nvtms, 2770));
                  }
                  (T1 = replayContext.sub(evbs, replayContext.literal(0x1.0000000000000p+0), 2771));
                  (T2 = replayContext.add((here)->BSIM4IVjsmRev, replayContext.mul((here)->BSIM4SslpRev, (replayContext.sub(vbs_jct, (here)->BSIM4vjsmRev, 2772)), 2773), 2774));
                  ((here)->BSIM4gbs = replayContext.add(replayContext.add(replayContext.mul(devbs_dvb, T2, 2775), replayContext.mul(T1, (here)->BSIM4SslpRev, 2776), 2777), (ckt)->CKTgmin, 2778));
                  ((here)->BSIM4cbs = replayContext.add(replayContext.mul(T1, T2, 2779), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2780), 2781));
                } else                 if (replayContext.compare(Comparison::lessEqual, vbs_jct, (here)->BSIM4vjsmFwd, 2782)) {
                  (T0 = replayContext.div(vbs_jct, Nvtms, 2783));
                  if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2784), 2785)) {
                    (evbs = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (devbs_dvb = replayContext.literal(0x0.0p+0));
                  } else {
                    (evbs = replayContext.exp(T0, 2786));
                    (devbs_dvb = replayContext.div(evbs, Nvtms, 2787));
                  }
                  (T1 = replayContext.div((replayContext.add((model)->BSIM4bvs, vbs_jct, 2788)), Nvtms, 2789));
                  if (replayContext.compare(Comparison::greater, T1, replayContext.literal(0x1.1000000000000p+5), 2790)) {
                    (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (T3 = replayContext.literal(0x0.0p+0));
                  } else {
                    (T2 = replayContext.exp(replayContext.sub(replayContext.literal(0), T1, 2791), 2792));
                    (T3 = replayContext.div(replayContext.sub(replayContext.literal(0), T2, 2793), Nvtms, 2794));
                  }
                  ((here)->BSIM4gbs = replayContext.add(replayContext.mul(SourceSatCurrent, (replayContext.sub(devbs_dvb, replayContext.mul((model)->BSIM4xjbvs, T3, 2795), 2796)), 2797), (ckt)->CKTgmin, 2798));
                  ((here)->BSIM4cbs = replayContext.add(replayContext.mul(SourceSatCurrent, (replayContext.sub(replayContext.sub(replayContext.add(evbs, (here)->BSIM4XExpBVS, 2799), replayContext.literal(0x1.0000000000000p+0), 2800), replayContext.mul((model)->BSIM4xjbvs, T2, 2801), 2802)), 2803), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2804), 2805));
                } else {
                  ((here)->BSIM4gbs = replayContext.add((here)->BSIM4SslpFwd, (ckt)->CKTgmin, 2806));
                  ((here)->BSIM4cbs = replayContext.add(replayContext.add((here)->BSIM4IVjsmFwd, replayContext.mul((here)->BSIM4SslpFwd, (replayContext.sub(vbs_jct, (here)->BSIM4vjsmFwd, 2807)), 2808), 2809), replayContext.mul((ckt)->CKTgmin, vbs_jct, 2810), 2811));
                }
              break;
              default:
                break;
            }
          }
          (Nvtmd = replayContext.mul((model)->BSIM4vtm, (model)->BSIM4DjctEmissionCoeff, 2812));
          if (((replayContext.compare(Comparison::lessEqual, (here)->BSIM4Adeff, replayContext.literal(0x0.0p+0), 2813)) && (replayContext.compare(Comparison::lessEqual, (here)->BSIM4Pdeff, replayContext.literal(0x0.0p+0), 2814)))) {
            (DrainSatCurrent = replayContext.literal(0x1.6849b86a12b9bp-47));
          } else {
            (DrainSatCurrent = replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4Adeff, (model)->BSIM4DjctTempSatCurDensity, 2815), replayContext.mul((here)->BSIM4Pdeff, (model)->BSIM4DjctSidewallTempSatCurDensity, 2816), 2817), replayContext.mul(replayContext.mul((pParam)->BSIM4weffCJ, (here)->BSIM4nf, 2818), (model)->BSIM4DjctGateSidewallTempSatCurDensity, 2819), 2820));
          }
          if (replayContext.compare(Comparison::lessEqual, DrainSatCurrent, replayContext.literal(0x0.0p+0), 2821)) {
            ((here)->BSIM4gbd = (ckt)->CKTgmin);
            ((here)->BSIM4cbd = replayContext.mul((here)->BSIM4gbd, vbd_jct, 2822));
          } else {
            switch ((model)->BSIM4dioMod) {
              case (0):
                (evbd = replayContext.exp(replayContext.div(vbd_jct, Nvtmd, 2823), 2824));
              (T1 = replayContext.mul((model)->BSIM4xjbvd, replayContext.exp(replayContext.div(replayContext.sub(replayContext.literal(0), (replayContext.add((model)->BSIM4bvd, vbd_jct, 2825)), 2826), Nvtmd, 2827), 2828), 2829));
              ((here)->BSIM4gbd = replayContext.add(replayContext.div(replayContext.mul(DrainSatCurrent, (replayContext.add(evbd, T1, 2830)), 2831), Nvtmd, 2832), (ckt)->CKTgmin, 2833));
              ((here)->BSIM4cbd = replayContext.add(replayContext.mul(DrainSatCurrent, (replayContext.sub(replayContext.sub(replayContext.add(evbd, (here)->BSIM4XExpBVD, 2834), T1, 2835), replayContext.literal(0x1.0000000000000p+0), 2836)), 2837), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2838), 2839));
              break;
              case (1):
                (T2 = replayContext.div(vbd_jct, Nvtmd, 2840));
              if (replayContext.compare(Comparison::less, T2, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2841), 2842)) {
                ((here)->BSIM4gbd = (ckt)->CKTgmin);
                ((here)->BSIM4cbd = replayContext.add(replayContext.mul(DrainSatCurrent, (replayContext.sub(replayContext.literal(0x1.ee001eeac3af4p-50), replayContext.literal(0x1.0000000000000p+0), 2843)), 2844), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2845), 2846));
              } else               if (replayContext.compare(Comparison::lessEqual, vbd_jct, (here)->BSIM4vjdmFwd, 2847)) {
                (evbd = replayContext.exp(T2, 2848));
                ((here)->BSIM4gbd = replayContext.add(replayContext.div(replayContext.mul(DrainSatCurrent, evbd, 2849), Nvtmd, 2850), (ckt)->CKTgmin, 2851));
                ((here)->BSIM4cbd = replayContext.add(replayContext.mul(DrainSatCurrent, (replayContext.sub(evbd, replayContext.literal(0x1.0000000000000p+0), 2852)), 2853), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2854), 2855));
              } else {
                (T0 = replayContext.div((here)->BSIM4IVjdmFwd, Nvtmd, 2856));
                ((here)->BSIM4gbd = replayContext.add(T0, (ckt)->CKTgmin, 2857));
                ((here)->BSIM4cbd = replayContext.add(replayContext.add(replayContext.sub((here)->BSIM4IVjdmFwd, DrainSatCurrent, 2858), replayContext.mul(T0, (replayContext.sub(vbd_jct, (here)->BSIM4vjdmFwd, 2859)), 2860), 2861), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2862), 2863));
              }
              break;
              case (2):
                if (replayContext.compare(Comparison::less, vbd_jct, (here)->BSIM4vjdmRev, 2864)) {
                  (T0 = replayContext.div(vbd_jct, Nvtmd, 2865));
                  if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2866), 2867)) {
                    (evbd = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (devbd_dvb = replayContext.literal(0x0.0p+0));
                  } else {
                    (evbd = replayContext.exp(T0, 2868));
                    (devbd_dvb = replayContext.div(evbd, Nvtmd, 2869));
                  }
                  (T1 = replayContext.sub(evbd, replayContext.literal(0x1.0000000000000p+0), 2870));
                  (T2 = replayContext.add((here)->BSIM4IVjdmRev, replayContext.mul((here)->BSIM4DslpRev, (replayContext.sub(vbd_jct, (here)->BSIM4vjdmRev, 2871)), 2872), 2873));
                  ((here)->BSIM4gbd = replayContext.add(replayContext.add(replayContext.mul(devbd_dvb, T2, 2874), replayContext.mul(T1, (here)->BSIM4DslpRev, 2875), 2876), (ckt)->CKTgmin, 2877));
                  ((here)->BSIM4cbd = replayContext.add(replayContext.mul(T1, T2, 2878), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2879), 2880));
                } else                 if (replayContext.compare(Comparison::lessEqual, vbd_jct, (here)->BSIM4vjdmFwd, 2881)) {
                  (T0 = replayContext.div(vbd_jct, Nvtmd, 2882));
                  if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2883), 2884)) {
                    (evbd = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (devbd_dvb = replayContext.literal(0x0.0p+0));
                  } else {
                    (evbd = replayContext.exp(T0, 2885));
                    (devbd_dvb = replayContext.div(evbd, Nvtmd, 2886));
                  }
                  (T1 = replayContext.div((replayContext.add((model)->BSIM4bvd, vbd_jct, 2887)), Nvtmd, 2888));
                  if (replayContext.compare(Comparison::greater, T1, replayContext.literal(0x1.1000000000000p+5), 2889)) {
                    (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
                    (T3 = replayContext.literal(0x0.0p+0));
                  } else {
                    (T2 = replayContext.exp(replayContext.sub(replayContext.literal(0), T1, 2890), 2891));
                    (T3 = replayContext.div(replayContext.sub(replayContext.literal(0), T2, 2892), Nvtmd, 2893));
                  }
                  ((here)->BSIM4gbd = replayContext.add(replayContext.mul(DrainSatCurrent, (replayContext.sub(devbd_dvb, replayContext.mul((model)->BSIM4xjbvd, T3, 2894), 2895)), 2896), (ckt)->CKTgmin, 2897));
                  ((here)->BSIM4cbd = replayContext.add(replayContext.mul(DrainSatCurrent, (replayContext.sub(replayContext.sub(replayContext.add(evbd, (here)->BSIM4XExpBVD, 2898), replayContext.literal(0x1.0000000000000p+0), 2899), replayContext.mul((model)->BSIM4xjbvd, T2, 2900), 2901)), 2902), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2903), 2904));
                } else {
                  ((here)->BSIM4gbd = replayContext.add((here)->BSIM4DslpFwd, (ckt)->CKTgmin, 2905));
                  ((here)->BSIM4cbd = replayContext.add(replayContext.add((here)->BSIM4IVjdmFwd, replayContext.mul((here)->BSIM4DslpFwd, (replayContext.sub(vbd_jct, (here)->BSIM4vjdmFwd, 2906)), 2907), 2908), replayContext.mul((ckt)->CKTgmin, vbd_jct, 2909), 2910));
                }
              break;
              default:
                break;
            }
          }
          (Nvtmrssw = replayContext.mul((model)->BSIM4vtm0, (model)->BSIM4njtsswtemp, 2911));
          (Nvtmrsswg = replayContext.mul((model)->BSIM4vtm0, (model)->BSIM4njtsswgtemp, 2912));
          (Nvtmrs = replayContext.mul((model)->BSIM4vtm0, (model)->BSIM4njtstemp, 2913));
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtss, vbs_jct, 2914)), (replayContext.mul((model)->BSIM4vtss, replayContext.literal(0x1.0624dd2f1a9fcp-10), 2915)), 2916)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 2917), Nvtmrs, 2918), T9, 2919));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 2920)) {
                (T1 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 2921), replayContext.literal(0x1.1000000000000p+5), 2922)), 2923));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2924), 2925)) {
                (T1 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T1 = replayContext.exp(T0, 2926));
                (T10 = T1);
              }
            }
            ;
            (dT1_dVb = replayContext.mul(replayContext.div(T10, Nvtmrs, 2927), T9, 2928));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtss, vbs_jct, 2929)), 2930));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 2931), Nvtmrs, 2932), (model)->BSIM4vtss, 2933), T9, 2934));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtss, Nvtmrs, 2935), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbs_jct, T9, 2936), T9, 2937), 2938)), 2939));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 2940)) {
                (T1 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 2941), replayContext.literal(0x1.1000000000000p+5), 2942)), 2943));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2944), 2945)) {
                (T1 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T1 = replayContext.exp(T0, 2946));
                (T10 = T1);
              }
            }
            ;
            (dT1_dVb = replayContext.mul(T10, dT0_dVb, 2947));
          }
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtsd, vbd_jct, 2948)), (replayContext.mul((model)->BSIM4vtsd, replayContext.literal(0x1.0624dd2f1a9fcp-10), 2949)), 2950)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 2951), Nvtmrs, 2952), T9, 2953));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 2954)) {
                (T2 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 2955), replayContext.literal(0x1.1000000000000p+5), 2956)), 2957));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2958), 2959)) {
                (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T2 = replayContext.exp(T0, 2960));
                (T10 = T2);
              }
            }
            ;
            (dT2_dVb = replayContext.mul(replayContext.div(T10, Nvtmrs, 2961), T9, 2962));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtsd, vbd_jct, 2963)), 2964));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 2965), Nvtmrs, 2966), (model)->BSIM4vtsd, 2967), T9, 2968));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtsd, Nvtmrs, 2969), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbd_jct, T9, 2970), T9, 2971), 2972)), 2973));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 2974)) {
                (T2 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 2975), replayContext.literal(0x1.1000000000000p+5), 2976)), 2977));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2978), 2979)) {
                (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T2 = replayContext.exp(T0, 2980));
                (T10 = T2);
              }
            }
            ;
            (dT2_dVb = replayContext.mul(T10, dT0_dVb, 2981));
          }
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtssws, vbs_jct, 2982)), (replayContext.mul((model)->BSIM4vtssws, replayContext.literal(0x1.0624dd2f1a9fcp-10), 2983)), 2984)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 2985), Nvtmrssw, 2986), T9, 2987));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 2988)) {
                (T3 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 2989), replayContext.literal(0x1.1000000000000p+5), 2990)), 2991));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 2992), 2993)) {
                (T3 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T3 = replayContext.exp(T0, 2994));
                (T10 = T3);
              }
            }
            ;
            (dT3_dVb = replayContext.mul(replayContext.div(T10, Nvtmrssw, 2995), T9, 2996));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtssws, vbs_jct, 2997)), 2998));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 2999), Nvtmrssw, 3000), (model)->BSIM4vtssws, 3001), T9, 3002));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtssws, Nvtmrssw, 3003), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbs_jct, T9, 3004), T9, 3005), 3006)), 3007));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3008)) {
                (T3 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3009), replayContext.literal(0x1.1000000000000p+5), 3010)), 3011));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3012), 3013)) {
                (T3 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T3 = replayContext.exp(T0, 3014));
                (T10 = T3);
              }
            }
            ;
            (dT3_dVb = replayContext.mul(T10, dT0_dVb, 3015));
          }
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtsswd, vbd_jct, 3016)), (replayContext.mul((model)->BSIM4vtsswd, replayContext.literal(0x1.0624dd2f1a9fcp-10), 3017)), 3018)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 3019), Nvtmrssw, 3020), T9, 3021));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3022)) {
                (T4 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3023), replayContext.literal(0x1.1000000000000p+5), 3024)), 3025));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3026), 3027)) {
                (T4 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T4 = replayContext.exp(T0, 3028));
                (T10 = T4);
              }
            }
            ;
            (dT4_dVb = replayContext.mul(replayContext.div(T10, Nvtmrssw, 3029), T9, 3030));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtsswd, vbd_jct, 3031)), 3032));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 3033), Nvtmrssw, 3034), (model)->BSIM4vtsswd, 3035), T9, 3036));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtsswd, Nvtmrssw, 3037), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbd_jct, T9, 3038), T9, 3039), 3040)), 3041));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3042)) {
                (T4 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3043), replayContext.literal(0x1.1000000000000p+5), 3044)), 3045));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3046), 3047)) {
                (T4 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T4 = replayContext.exp(T0, 3048));
                (T10 = T4);
              }
            }
            ;
            (dT4_dVb = replayContext.mul(T10, dT0_dVb, 3049));
          }
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtsswgs, vbs_jct, 3050)), (replayContext.mul((model)->BSIM4vtsswgs, replayContext.literal(0x1.0624dd2f1a9fcp-10), 3051)), 3052)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 3053), Nvtmrsswg, 3054), T9, 3055));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3056)) {
                (T5 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3057), replayContext.literal(0x1.1000000000000p+5), 3058)), 3059));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3060), 3061)) {
                (T5 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T5 = replayContext.exp(T0, 3062));
                (T10 = T5);
              }
            }
            ;
            (dT5_dVb = replayContext.mul(replayContext.div(T10, Nvtmrsswg, 3063), T9, 3064));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtsswgs, vbs_jct, 3065)), 3066));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbs_jct, 3067), Nvtmrsswg, 3068), (model)->BSIM4vtsswgs, 3069), T9, 3070));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtsswgs, Nvtmrsswg, 3071), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbs_jct, T9, 3072), T9, 3073), 3074)), 3075));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3076)) {
                (T5 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3077), replayContext.literal(0x1.1000000000000p+5), 3078)), 3079));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3080), 3081)) {
                (T5 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T5 = replayContext.exp(T0, 3082));
                (T10 = T5);
              }
            }
            ;
            (dT5_dVb = replayContext.mul(T10, dT0_dVb, 3083));
          }
          if (replayContext.compare(Comparison::less, (replayContext.sub((model)->BSIM4vtsswgd, vbd_jct, 3084)), (replayContext.mul((model)->BSIM4vtsswgd, replayContext.literal(0x1.0624dd2f1a9fcp-10), 3085)), 3086)) {
            (T9 = replayContext.literal(0x1.f400000000000p+9));
            (T0 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 3087), Nvtmrsswg, 3088), T9, 3089));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3090)) {
                (T6 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3091), replayContext.literal(0x1.1000000000000p+5), 3092)), 3093));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3094), 3095)) {
                (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T6 = replayContext.exp(T0, 3096));
                (T10 = T6);
              }
            }
            ;
            (dT6_dVb = replayContext.mul(replayContext.div(T10, Nvtmrsswg, 3097), T9, 3098));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub((model)->BSIM4vtsswgd, vbd_jct, 3099)), 3100));
            (T0 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), vbd_jct, 3101), Nvtmrsswg, 3102), (model)->BSIM4vtsswgd, 3103), T9, 3104));
            (dT0_dVb = replayContext.mul(replayContext.div((model)->BSIM4vtsswgd, Nvtmrsswg, 3105), (replayContext.add(T9, replayContext.mul(replayContext.mul(vbd_jct, T9, 3106), T9, 3107), 3108)), 3109));
{
              if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 3110)) {
                (T6 = replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), (replayContext.sub(replayContext.add(replayContext.literal(0x1.0000000000000p+0), (T0), 3111), replayContext.literal(0x1.1000000000000p+5), 3112)), 3113));
                (T10 = replayContext.literal(0x1.0953e2f36c500p+49));
              } else               if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3114), 3115)) {
                (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
                (T10 = replayContext.scalar(0));
              } else {
                (T6 = replayContext.exp(T0, 3116));
                (T10 = T6);
              }
            }
            ;
            (dT6_dVb = replayContext.mul(T10, dT0_dVb, 3117));
          }
          ((here)->BSIM4gbs = replayContext.add((here)->BSIM4gbs, replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4SjctTempRevSatCur, dT1_dVb, 3118), replayContext.mul((here)->BSIM4SswTempRevSatCur, dT3_dVb, 3119), 3120), replayContext.mul((here)->BSIM4SswgTempRevSatCur, dT5_dVb, 3121), 3122), 3123));
          ((here)->BSIM4cbs = replayContext.sub((here)->BSIM4cbs, replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4SjctTempRevSatCur, (replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 3124)), 3125), replayContext.mul((here)->BSIM4SswTempRevSatCur, (replayContext.sub(T3, replayContext.literal(0x1.0000000000000p+0), 3126)), 3127), 3128), replayContext.mul((here)->BSIM4SswgTempRevSatCur, (replayContext.sub(T5, replayContext.literal(0x1.0000000000000p+0), 3129)), 3130), 3131), 3132));
          ((here)->BSIM4gbd = replayContext.add((here)->BSIM4gbd, replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4DjctTempRevSatCur, dT2_dVb, 3133), replayContext.mul((here)->BSIM4DswTempRevSatCur, dT4_dVb, 3134), 3135), replayContext.mul((here)->BSIM4DswgTempRevSatCur, dT6_dVb, 3136), 3137), 3138));
          ((here)->BSIM4cbd = replayContext.sub((here)->BSIM4cbd, replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4DjctTempRevSatCur, (replayContext.sub(T2, replayContext.literal(0x1.0000000000000p+0), 3139)), 3140), replayContext.mul((here)->BSIM4DswTempRevSatCur, (replayContext.sub(T4, replayContext.literal(0x1.0000000000000p+0), 3141)), 3142), 3143), replayContext.mul((here)->BSIM4DswgTempRevSatCur, (replayContext.sub(T6, replayContext.literal(0x1.0000000000000p+0), 3144)), 3145), 3146), 3147));
          if (replayContext.compare(Comparison::greaterEqual, vds, replayContext.literal(0x0.0p+0), 3148)) {
            ((here)->BSIM4mode = 1);
            (Vds = vds);
            (Vgs = vgs);
            (Vbs = vbs);
            (Vdb = replayContext.sub(vds, vbs, 3149));
          } else {
            ((here)->BSIM4mode = (-1));
            (Vds = replayContext.sub(replayContext.literal(0), vds, 3150));
            (Vgs = vgd);
            (Vbs = vbd);
            (Vdb = replayContext.sub(replayContext.literal(0), vbs, 3151));
          }
          (T0 = replayContext.sub(replayContext.sub(Vbs, (here)->BSIM4vbsc, 3152), replayContext.literal(0x1.0624dd2f1a9fcp-10), 3153));
          (T1 = replayContext.sqrt(replayContext.sub(replayContext.mul(T0, T0, 3154), replayContext.mul(replayContext.literal(0x1.0624dd2f1a9fcp-8), (here)->BSIM4vbsc, 3155), 3156), 3157));
          if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.literal(0x0.0p+0), 3158)) {
            (Vbseff = replayContext.add((here)->BSIM4vbsc, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 3159)), 3160), 3161));
            (dVbseff_dVb = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T0, T1, 3162), 3163)), 3164));
          } else {
            (T2 = replayContext.div(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0624dd2f1a9fcp-9), 3165), (replayContext.sub(T1, T0, 3166)), 3167));
            (Vbseff = replayContext.mul((here)->BSIM4vbsc, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T2, 3168)), 3169));
            (dVbseff_dVb = replayContext.div(replayContext.mul(T2, (here)->BSIM4vbsc, 3170), T1, 3171));
          }
          (T9 = replayContext.mul(replayContext.literal(0x1.e666666666666p-1), (pParam)->BSIM4phi, 3172));
          (T0 = replayContext.sub(replayContext.sub(T9, Vbseff, 3173), replayContext.literal(0x1.0624dd2f1a9fcp-10), 3174));
          (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 3175), replayContext.mul(replayContext.literal(0x1.0624dd2f1a9fcp-8), T9, 3176), 3177), 3178));
          (Vbseff = replayContext.sub(T9, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 3179)), 3180), 3181));
          (dVbseff_dVb = replayContext.mul(dVbseff_dVb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T0, T1, 3182), 3183)), 3184), 3185));
          (Phis = replayContext.sub((pParam)->BSIM4phi, Vbseff, 3186));
          (dPhis_dVb = replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 3187));
          (sqrtPhis = replayContext.sqrt(Phis, 3188));
          (dsqrtPhis_dVb = replayContext.div(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 3189), sqrtPhis, 3190));
          (Xdep = replayContext.div(replayContext.mul((pParam)->BSIM4Xdep0, sqrtPhis, 3191), (pParam)->BSIM4sqrtPhi, 3192));
          (dXdep_dVb = replayContext.mul((replayContext.div((pParam)->BSIM4Xdep0, (pParam)->BSIM4sqrtPhi, 3193)), dsqrtPhis_dVb, 3194));
          (Leff = (pParam)->BSIM4leff);
          (Vtm = (model)->BSIM4vtm);
          (Vtm0 = (model)->BSIM4vtm0);
          (T3 = replayContext.sqrt(Xdep, 3195));
          (V0 = replayContext.sub((pParam)->BSIM4vbi, (pParam)->BSIM4phi, 3196));
          (T0 = replayContext.mul((pParam)->BSIM4dvt2, Vbseff, 3197));
          if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 3198), 3199)) {
            (T1 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 3200));
            (T2 = (pParam)->BSIM4dvt2);
          } else {
            (T4 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.0000000000000p+3), T0, 3201), 3202)), 3203));
            (T1 = replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T0, 3204), 3205)), T4, 3206));
            (T2 = replayContext.mul(replayContext.mul((pParam)->BSIM4dvt2, T4, 3207), T4, 3208));
          }
          (lt1 = replayContext.mul(replayContext.mul((model)->BSIM4factor1, T3, 3209), T1, 3210));
          (dlt1_dVb = replayContext.mul((model)->BSIM4factor1, (replayContext.add(replayContext.mul(replayContext.mul(replayContext.div(replayContext.literal(0x1.0000000000000p-1), T3, 3211), T1, 3212), dXdep_dVb, 3213), replayContext.mul(T3, T2, 3214), 3215)), 3216));
          (T0 = replayContext.mul((pParam)->BSIM4dvt2w, Vbseff, 3217));
          if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 3218), 3219)) {
            (T1 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T0, 3220));
            (T2 = (pParam)->BSIM4dvt2w);
          } else {
            (T4 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.0000000000000p+3), T0, 3221), 3222)), 3223));
            (T1 = replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T0, 3224), 3225)), T4, 3226));
            (T2 = replayContext.mul(replayContext.mul((pParam)->BSIM4dvt2w, T4, 3227), T4, 3228));
          }
          (ltw = replayContext.mul(replayContext.mul((model)->BSIM4factor1, T3, 3229), T1, 3230));
          (dltw_dVb = replayContext.mul((model)->BSIM4factor1, (replayContext.add(replayContext.mul(replayContext.mul(replayContext.div(replayContext.literal(0x1.0000000000000p-1), T3, 3231), T1, 3232), dXdep_dVb, 3233), replayContext.mul(T3, T2, 3234), 3235)), 3236));
          (T0 = replayContext.div(replayContext.mul((pParam)->BSIM4dvt1, Leff, 3237), lt1, 3238));
          if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 3239)) {
            (T1 = replayContext.exp(T0, 3240));
            (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 3241));
            (T3 = replayContext.mul(T2, T2, 3242));
            (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 3243), replayContext.literal(0x1.ee001eeac3af4p-50), 3244), 3245));
            (Theta0 = replayContext.div(T1, T4, 3246));
            (dT1_dVb = replayContext.div(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), T0, 3247), T1, 3248), dlt1_dVb, 3249), lt1, 3250));
            (dTheta0_dVb = replayContext.div(replayContext.div(replayContext.mul(dT1_dVb, (replayContext.sub(T4, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 3251), (replayContext.add(T2, replayContext.literal(0x1.ee001eeac3af4p-50), 3252)), 3253), 3254)), 3255), T4, 3256), T4, 3257));
          } else {
            (Theta0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 3258)), 3259));
            (dTheta0_dVb = replayContext.literal(0x0.0p+0));
          }
          ((here)->BSIM4thetavth = replayContext.mul((pParam)->BSIM4dvt0, Theta0, 3260));
          (Delt_vth = replayContext.mul((here)->BSIM4thetavth, V0, 3261));
          (dDelt_vth_dVb = replayContext.mul(replayContext.mul((pParam)->BSIM4dvt0, dTheta0_dVb, 3262), V0, 3263));
          (T0 = replayContext.div(replayContext.mul(replayContext.mul((pParam)->BSIM4dvt1w, (pParam)->BSIM4weff, 3264), Leff, 3265), ltw, 3266));
          if (replayContext.compare(Comparison::less, T0, replayContext.literal(0x1.1000000000000p+5), 3267)) {
            (T1 = replayContext.exp(T0, 3268));
            (T2 = replayContext.sub(T1, replayContext.literal(0x1.0000000000000p+0), 3269));
            (T3 = replayContext.mul(T2, T2, 3270));
            (T4 = replayContext.add(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 3271), replayContext.literal(0x1.ee001eeac3af4p-50), 3272), 3273));
            (T5 = replayContext.div(T1, T4, 3274));
            (dT1_dVb = replayContext.div(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), T0, 3275), T1, 3276), dltw_dVb, 3277), ltw, 3278));
            (dT5_dVb = replayContext.div(replayContext.div(replayContext.mul(dT1_dVb, (replayContext.sub(T4, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T1, 3279), (replayContext.add(T2, replayContext.literal(0x1.ee001eeac3af4p-50), 3280)), 3281), 3282)), 3283), T4, 3284), T4, 3285));
          } else {
            (T5 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.0953e2f36c500p+49), replayContext.literal(0x1.0000000000000p+1), 3286)), 3287));
            (dT5_dVb = replayContext.literal(0x0.0p+0));
          }
          (T0 = replayContext.mul((pParam)->BSIM4dvt0w, T5, 3288));
          (T2 = replayContext.mul(T0, V0, 3289));
          (dT2_dVb = replayContext.mul(replayContext.mul((pParam)->BSIM4dvt0w, dT5_dVb, 3290), V0, 3291));
          (TempRatio = replayContext.sub(replayContext.div((ckt)->CKTtemp, (model)->BSIM4tnom, 3292), replayContext.literal(0x1.0000000000000p+0), 3293));
          (T0 = replayContext.sqrt(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div((pParam)->BSIM4lpe0, Leff, 3294), 3295), 3296));
          (T1 = replayContext.add(replayContext.mul(replayContext.mul((pParam)->BSIM4k1ox, (replayContext.sub(T0, replayContext.literal(0x1.0000000000000p+0), 3297)), 3298), (pParam)->BSIM4sqrtPhi, 3299), replayContext.mul((replayContext.add(replayContext.add((pParam)->BSIM4kt1, replayContext.div((pParam)->BSIM4kt1l, Leff, 3300), 3301), replayContext.mul((pParam)->BSIM4kt2, Vbseff, 3302), 3303)), TempRatio, 3304), 3305));
          (Vth_NarrowW = replayContext.div(replayContext.mul((model)->BSIM4toxe, (pParam)->BSIM4phi, 3306), (replayContext.add((pParam)->BSIM4weff, (pParam)->BSIM4w0, 3307)), 3308));
          (T3 = replayContext.add((here)->BSIM4eta0, replayContext.mul((pParam)->BSIM4etab, Vbseff, 3309), 3310));
          if (replayContext.compare(Comparison::less, T3, replayContext.literal(0x1.a36e2eb1c432dp-14), 3311)) {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.3880000000000p+14), T3, 3312), 3313)), 3314));
            (T3 = replayContext.mul((replayContext.sub(replayContext.literal(0x1.a36e2eb1c432dp-13), T3, 3315)), T9, 3316));
            (T4 = replayContext.mul(T9, T9, 3317));
          } else {
            (T4 = replayContext.literal(0x1.0000000000000p+0));
          }
          (dDIBL_Sft_dVd = replayContext.mul(T3, (pParam)->BSIM4theta0vb0, 3318));
          (DIBL_Sft = replayContext.mul(dDIBL_Sft_dVd, Vds, 3319));
          (Lpe_Vb = replayContext.sqrt(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div((pParam)->BSIM4lpeb, Leff, 3320), 3321), 3322));
          (Vth = replayContext.sub(replayContext.add(replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 3323), replayContext.mul((replayContext.sub(replayContext.mul((pParam)->BSIM4k1ox, sqrtPhis, 3324), replayContext.mul((pParam)->BSIM4k1, (pParam)->BSIM4sqrtPhi, 3325), 3326)), Lpe_Vb, 3327), 3328), replayContext.mul((here)->BSIM4k2ox, Vbseff, 3329), 3330), Delt_vth, 3331), T2, 3332), replayContext.mul((replayContext.add((pParam)->BSIM4k3, replayContext.mul((pParam)->BSIM4k3b, Vbseff, 3333), 3334)), Vth_NarrowW, 3335), 3336), T1, 3337), DIBL_Sft, 3338));
          (dVth_dVb = replayContext.add(replayContext.sub(replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.mul(replayContext.mul(Lpe_Vb, (pParam)->BSIM4k1ox, 3339), dsqrtPhis_dVb, 3340), (here)->BSIM4k2ox, 3341), dDelt_vth_dVb, 3342), dT2_dVb, 3343), replayContext.mul((pParam)->BSIM4k3b, Vth_NarrowW, 3344), 3345), replayContext.mul(replayContext.mul(replayContext.mul((pParam)->BSIM4etab, Vds, 3346), (pParam)->BSIM4theta0vb0, 3347), T4, 3348), 3349), replayContext.mul((pParam)->BSIM4kt2, TempRatio, 3350), 3351));
          (dVth_dVd = replayContext.sub(replayContext.literal(0), dDIBL_Sft_dVd, 3352));
          (tmp1 = replayContext.div(replayContext.literal(0x1.c79c799649979p-34), Xdep, 3353));
          ((here)->BSIM4nstar = replayContext.mul(replayContext.div((model)->BSIM4vtm, replayContext.literal(0x1.7a4e7164efbbcp-63), 3354), (replayContext.add(replayContext.add((model)->BSIM4coxe, tmp1, 3355), (pParam)->BSIM4cit, 3356)), 3357));
          (tmp2 = replayContext.mul((pParam)->BSIM4nfactor, tmp1, 3358));
          (tmp3 = replayContext.add(replayContext.add((pParam)->BSIM4cdsc, replayContext.mul((pParam)->BSIM4cdscb, Vbseff, 3359), 3360), replayContext.mul((pParam)->BSIM4cdscd, Vds, 3361), 3362));
          (tmp4 = replayContext.div((replayContext.add(replayContext.add(tmp2, replayContext.mul(tmp3, Theta0, 3363), 3364), (pParam)->BSIM4cit, 3365)), (model)->BSIM4coxe, 3366));
          if (replayContext.compare(Comparison::greaterEqual, tmp4, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 3367), 3368)) {
            (n = replayContext.add(replayContext.literal(0x1.0000000000000p+0), tmp4, 3369));
            (dn_dVb = replayContext.div((replayContext.add(replayContext.add(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), tmp2, 3370), Xdep, 3371), dXdep_dVb, 3372), replayContext.mul(tmp3, dTheta0_dVb, 3373), 3374), replayContext.mul((pParam)->BSIM4cdscb, Theta0, 3375), 3376)), (model)->BSIM4coxe, 3377));
            (dn_dVd = replayContext.div(replayContext.mul((pParam)->BSIM4cdscd, Theta0, 3378), (model)->BSIM4coxe, 3379));
          } else {
            (T0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.0000000000000p+3), tmp4, 3380), 3381)), 3382));
            (n = replayContext.mul((replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), tmp4, 3383), 3384)), T0, 3385));
            (T0 = replayContext.mul(T0, T0, 3386));
            (dn_dVb = replayContext.mul(replayContext.div((replayContext.add(replayContext.add(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), tmp2, 3387), Xdep, 3388), dXdep_dVb, 3389), replayContext.mul(tmp3, dTheta0_dVb, 3390), 3391), replayContext.mul((pParam)->BSIM4cdscb, Theta0, 3392), 3393)), (model)->BSIM4coxe, 3394), T0, 3395));
            (dn_dVd = replayContext.mul(replayContext.div(replayContext.mul((pParam)->BSIM4cdscd, Theta0, 3396), (model)->BSIM4coxe, 3397), T0, 3398));
          }
          if (replayContext.compare(Comparison::greater, (pParam)->BSIM4dvtp0, replayContext.literal(0x0.0p+0), 3399)) {
            (T0 = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4dvtp1, 3400), Vds, 3401));
            if (replayContext.compare(Comparison::less, T0, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3402), 3403)) {
              (T2 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT2_dVd = replayContext.literal(0x0.0p+0));
            } else {
              (T2 = replayContext.exp(T0, 3404));
              (dT2_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4dvtp1, 3405), T2, 3406));
            }
            (T3 = replayContext.add(Leff, replayContext.mul((pParam)->BSIM4dvtp0, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T2, 3407)), 3408), 3409));
            (dT3_dVd = replayContext.mul((pParam)->BSIM4dvtp0, dT2_dVd, 3410));
            if (((model)->BSIM4tempMod < 2)) {
              (T4 = replayContext.mul(Vtm, replayContext.log(replayContext.div(Leff, T3, 3411), 3412), 3413));
              (dT4_dVd = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), Vtm, 3414), dT3_dVd, 3415), T3, 3416));
            } else {
              (T4 = replayContext.mul((model)->BSIM4vtm0, replayContext.log(replayContext.div(Leff, T3, 3417), 3418), 3419));
              (dT4_dVd = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), (model)->BSIM4vtm0, 3420), dT3_dVd, 3421), T3, 3422));
            }
            (dDITS_Sft_dVd = replayContext.add(replayContext.mul(dn_dVd, T4, 3423), replayContext.mul(n, dT4_dVd, 3424), 3425));
            (dDITS_Sft_dVb = replayContext.mul(T4, dn_dVb, 3426));
            (Vth = replayContext.sub(Vth, replayContext.mul(n, T4, 3427), 3428));
            (dVth_dVd = replayContext.sub(dVth_dVd, dDITS_Sft_dVd, 3429));
            (dVth_dVb = replayContext.sub(dVth_dVb, dDITS_Sft_dVb, 3430));
          }
          ((here)->BSIM4von = Vth);
          (T0 = replayContext.add((here)->BSIM4vfb, (pParam)->BSIM4phi, 3431));
          cs_bsim45_polyDepletion(replayContext, T0, (pParam)->BSIM4ngate, (model)->BSIM4coxe, vgs, (&vgs_eff), (&dvgs_eff_dvg));
          cs_bsim45_polyDepletion(replayContext, T0, (pParam)->BSIM4ngate, (model)->BSIM4coxe, vgd, (&vgd_eff), (&dvgd_eff_dvg));
          if (((here)->BSIM4mode > 0)) {
            (Vgs_eff = vgs_eff);
            (dVgs_eff_dVg = dvgs_eff_dvg);
          } else {
            (Vgs_eff = vgd_eff);
            (dVgs_eff_dVg = dvgd_eff_dvg);
          }
          ((here)->BSIM4vgs_eff = vgs_eff);
          ((here)->BSIM4vgd_eff = vgd_eff);
          ((here)->BSIM4dvgs_eff_dvg = dvgs_eff_dvg);
          ((here)->BSIM4dvgd_eff_dvg = dvgd_eff_dvg);
          (Vgst = replayContext.sub(Vgs_eff, Vth, 3432));
          (T0 = replayContext.mul(n, Vtm, 3433));
          (T1 = replayContext.mul((pParam)->BSIM4mstar, Vgst, 3434));
          (T2 = replayContext.div(T1, T0, 3435));
          if (replayContext.compare(Comparison::greater, T2, replayContext.literal(0x1.1000000000000p+5), 3436)) {
            (T10 = T1);
            (dT10_dVg = replayContext.mul((pParam)->BSIM4mstar, dVgs_eff_dVg, 3437));
            (dT10_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), dVth_dVd, 3438), (pParam)->BSIM4mstar, 3439));
            (dT10_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), dVth_dVb, 3440), (pParam)->BSIM4mstar, 3441));
          } else           if (replayContext.compare(Comparison::less, T2, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3442), 3443)) {
            (T10 = replayContext.mul(Vtm, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.literal(0x1.ee001eeac3af4p-50), 3444), 3445), 3446));
            (dT10_dVg = replayContext.literal(0x0.0p+0));
            (dT10_dVd = replayContext.mul(T10, dn_dVd, 3447));
            (dT10_dVb = replayContext.mul(T10, dn_dVb, 3448));
            (T10 = replayContext.mul(T10, n, 3449));
          } else {
            (ExpVgst = replayContext.exp(T2, 3450));
            (T3 = replayContext.mul(Vtm, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVgst, 3451), 3452), 3453));
            (T10 = replayContext.mul(n, T3, 3454));
            (dT10_dVg = replayContext.div(replayContext.mul((pParam)->BSIM4mstar, ExpVgst, 3455), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVgst, 3456)), 3457));
            (dT10_dVb = replayContext.sub(replayContext.mul(T3, dn_dVb, 3458), replayContext.mul(dT10_dVg, (replayContext.add(dVth_dVb, replayContext.div(replayContext.mul(Vgst, dn_dVb, 3459), n, 3460), 3461)), 3462), 3463));
            (dT10_dVd = replayContext.sub(replayContext.mul(T3, dn_dVd, 3464), replayContext.mul(dT10_dVg, (replayContext.add(dVth_dVd, replayContext.div(replayContext.mul(Vgst, dn_dVd, 3465), n, 3466), 3467)), 3468), 3469));
            (dT10_dVg = replayContext.mul(dT10_dVg, dVgs_eff_dVg, 3470));
          }
          (T1 = replayContext.sub((pParam)->BSIM4voffcbn, replayContext.mul((replayContext.sub(replayContext.literal(0x1.0000000000000p+0), (pParam)->BSIM4mstar, 3471)), Vgst, 3472), 3473));
          (T2 = replayContext.div(T1, T0, 3474));
          if (replayContext.compare(Comparison::less, T2, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 3475), 3476)) {
            (T3 = replayContext.div(replayContext.mul((model)->BSIM4coxe, replayContext.literal(0x1.ee001eeac3af4p-50), 3477), (pParam)->BSIM4cdep0, 3478));
            (T9 = replayContext.add((pParam)->BSIM4mstar, replayContext.mul(T3, n, 3479), 3480));
            (dT9_dVg = replayContext.literal(0x0.0p+0));
            (dT9_dVd = replayContext.mul(dn_dVd, T3, 3481));
            (dT9_dVb = replayContext.mul(dn_dVb, T3, 3482));
          } else           if (replayContext.compare(Comparison::greater, T2, replayContext.literal(0x1.1000000000000p+5), 3483)) {
            (T3 = replayContext.div(replayContext.mul((model)->BSIM4coxe, replayContext.literal(0x1.0953e2f36c500p+49), 3484), (pParam)->BSIM4cdep0, 3485));
            (T9 = replayContext.add((pParam)->BSIM4mstar, replayContext.mul(T3, n, 3486), 3487));
            (dT9_dVg = replayContext.literal(0x0.0p+0));
            (dT9_dVd = replayContext.mul(dn_dVd, T3, 3488));
            (dT9_dVb = replayContext.mul(dn_dVb, T3, 3489));
          } else {
            (ExpVgst = replayContext.exp(T2, 3490));
            (T3 = replayContext.div((model)->BSIM4coxe, (pParam)->BSIM4cdep0, 3491));
            (T4 = replayContext.mul(T3, ExpVgst, 3492));
            (T5 = replayContext.div(replayContext.mul(T1, T4, 3493), T0, 3494));
            (T9 = replayContext.add((pParam)->BSIM4mstar, replayContext.mul(n, T4, 3495), 3496));
            (dT9_dVg = replayContext.div(replayContext.mul(replayContext.mul(T3, (replayContext.sub((pParam)->BSIM4mstar, replayContext.literal(0x1.0000000000000p+0), 3497)), 3498), ExpVgst, 3499), Vtm, 3500));
            (dT9_dVb = replayContext.sub(replayContext.sub(replayContext.mul(T4, dn_dVb, 3501), replayContext.mul(dT9_dVg, dVth_dVb, 3502), 3503), replayContext.mul(T5, dn_dVb, 3504), 3505));
            (dT9_dVd = replayContext.sub(replayContext.sub(replayContext.mul(T4, dn_dVd, 3506), replayContext.mul(dT9_dVg, dVth_dVd, 3507), 3508), replayContext.mul(T5, dn_dVd, 3509), 3510));
            (dT9_dVg = replayContext.mul(dT9_dVg, dVgs_eff_dVg, 3511));
          }
          ((here)->BSIM4Vgsteff = (Vgsteff = replayContext.div(T10, T9, 3512)));
          (T11 = replayContext.mul(T9, T9, 3513));
          (dVgsteff_dVg = replayContext.div((replayContext.sub(replayContext.mul(T9, dT10_dVg, 3514), replayContext.mul(T10, dT9_dVg, 3515), 3516)), T11, 3517));
          (dVgsteff_dVd = replayContext.div((replayContext.sub(replayContext.mul(T9, dT10_dVd, 3518), replayContext.mul(T10, dT9_dVd, 3519), 3520)), T11, 3521));
          (dVgsteff_dVb = replayContext.div((replayContext.sub(replayContext.mul(T9, dT10_dVb, 3522), replayContext.mul(T10, dT9_dVb, 3523), 3524)), T11, 3525));
          (T9 = replayContext.sub(sqrtPhis, (pParam)->BSIM4sqrtPhi, 3526));
          (Weff = replayContext.sub((pParam)->BSIM4weff, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul((pParam)->BSIM4dwg, Vgsteff, 3527), replayContext.mul((pParam)->BSIM4dwb, T9, 3528), 3529)), 3530), 3531));
          (dWeff_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 3532), (pParam)->BSIM4dwg, 3533));
          (dWeff_dVb = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 3534), (pParam)->BSIM4dwb, 3535), dsqrtPhis_dVb, 3536));
          if (replayContext.compare(Comparison::less, Weff, replayContext.literal(0x1.5798ee2308c3ap-26), 3537)) {
            (T0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.01b2b29a4692bp-24), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Weff, 3538), 3539)), 3540));
            (Weff = replayContext.mul(replayContext.mul(replayContext.literal(0x1.5798ee2308c3ap-26), (replayContext.sub(replayContext.literal(0x1.5798ee2308c3ap-25), Weff, 3541)), 3542), T0, 3543));
            (T0 = replayContext.mul(T0, replayContext.mul(T0, replayContext.literal(0x1.cd2b297d889bcp-52), 3544), 3545));
            (dWeff_dVg = replayContext.mul(dWeff_dVg, T0, 3546));
            (dWeff_dVb = replayContext.mul(dWeff_dVb, T0, 3547));
          }
          if (((model)->BSIM4rdsMod == 1))           (Rds = (dRds_dVg = (dRds_dVb = replayContext.literal(0x0.0p+0)))); else {
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4prwg, Vgsteff, 3548), 3549));
            (dT0_dVg = replayContext.div(replayContext.div(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwg, 3550), T0, 3551), T0, 3552));
            (T1 = replayContext.mul((pParam)->BSIM4prwb, T9, 3553));
            (dT1_dVb = replayContext.mul((pParam)->BSIM4prwb, dsqrtPhis_dVb, 3554));
            (T2 = replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), T0, 3555), T1, 3556));
            (T3 = replayContext.add(T2, replayContext.sqrt(replayContext.add(replayContext.mul(T2, T2, 3557), replayContext.literal(0x1.47ae147ae147bp-7), 3558), 3559), 3560));
            (dT3_dVg = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T2, (replayContext.sub(T3, T2, 3561)), 3562), 3563));
            (dT3_dVb = replayContext.mul(dT3_dVg, dT1_dVb, 3564));
            (dT3_dVg = replayContext.mul(dT3_dVg, dT0_dVg, 3565));
            (T4 = replayContext.mul((pParam)->BSIM4rds0, replayContext.literal(0x1.0000000000000p-1), 3566));
            (Rds = replayContext.add((pParam)->BSIM4rdswmin, replayContext.mul(T3, T4, 3567), 3568));
            (dRds_dVg = replayContext.mul(T4, dT3_dVg, 3569));
            (dRds_dVb = replayContext.mul(T4, dT3_dVb, 3570));
            if (replayContext.compare(Comparison::greater, Rds, replayContext.literal(0x0.0p+0), 3571))             ((here)->BSIM4grdsw = replayContext.div(replayContext.literal(0x1.0000000000000p+0), Rds, 3572)); else             ((here)->BSIM4grdsw = replayContext.literal(0x0.0p+0));
          }
          (T9 = replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1ox, 3573), Lpe_Vb, 3574), sqrtPhis, 3575));
          (T1 = replayContext.sub(replayContext.add(T9, (here)->BSIM4k2ox, 3576), replayContext.mul((pParam)->BSIM4k3b, Vth_NarrowW, 3577), 3578));
          (dT1_dVb = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), T9, 3579), sqrtPhis, 3580), dsqrtPhis_dVb, 3581));
          (T9 = replayContext.sqrt(replayContext.mul((pParam)->BSIM4xj, Xdep, 3582), 3583));
          (tmp1 = replayContext.add(Leff, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T9, 3584), 3585));
          (T5 = replayContext.div(Leff, tmp1, 3586));
          (tmp2 = replayContext.mul((pParam)->BSIM4a0, T5, 3587));
          (tmp3 = replayContext.add((pParam)->BSIM4weff, (pParam)->BSIM4b1, 3588));
          (tmp4 = replayContext.div((pParam)->BSIM4b0, tmp3, 3589));
          (T2 = replayContext.add(tmp2, tmp4, 3590));
          (dT2_dVb = replayContext.mul(replayContext.div(replayContext.div(replayContext.sub(replayContext.literal(0), T9, 3591), tmp1, 3592), Xdep, 3593), dXdep_dVb, 3594));
          (T6 = replayContext.mul(T5, T5, 3595));
          (T7 = replayContext.mul(T5, T6, 3596));
          (Abulk0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T1, T2, 3597), 3598));
          (dAbulk0_dVb = replayContext.add(replayContext.mul(replayContext.mul(T1, tmp2, 3599), dT2_dVb, 3600), replayContext.mul(T2, dT1_dVb, 3601), 3602));
          (T8 = replayContext.mul(replayContext.mul((pParam)->BSIM4ags, (pParam)->BSIM4a0, 3603), T7, 3604));
          (dAbulk_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), T1, 3605), T8, 3606));
          (Abulk = replayContext.add(Abulk0, replayContext.mul(dAbulk_dVg, Vgsteff, 3607), 3608));
          (dAbulk_dVb = replayContext.sub(dAbulk0_dVb, replayContext.mul(replayContext.mul(T8, Vgsteff, 3609), (replayContext.add(dT1_dVb, replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 3610), dT2_dVb, 3611), 3612)), 3613), 3614));
          if (replayContext.compare(Comparison::less, Abulk0, replayContext.literal(0x1.999999999999ap-4), 3615)) {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.4000000000000p+4), Abulk0, 3616), 3617)), 3618));
            (Abulk0 = replayContext.mul((replayContext.sub(replayContext.literal(0x1.999999999999ap-3), Abulk0, 3619)), T9, 3620));
            (dAbulk0_dVb = replayContext.mul(dAbulk0_dVb, replayContext.mul(T9, T9, 3621), 3622));
          }
          if (replayContext.compare(Comparison::less, Abulk, replayContext.literal(0x1.999999999999ap-4), 3623)) {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.4000000000000p+4), Abulk, 3624), 3625)), 3626));
            (Abulk = replayContext.mul((replayContext.sub(replayContext.literal(0x1.999999999999ap-3), Abulk, 3627)), T9, 3628));
            (T10 = replayContext.mul(T9, T9, 3629));
            (dAbulk_dVb = replayContext.mul(dAbulk_dVb, T10, 3630));
            (dAbulk_dVg = replayContext.mul(dAbulk_dVg, T10, 3631));
          }
          ((here)->BSIM4Abulk = Abulk);
          (T2 = replayContext.mul((pParam)->BSIM4keta, Vbseff, 3632));
          if (replayContext.compare(Comparison::greaterEqual, T2, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.ccccccccccccdp-1), 3633), 3634)) {
            (T0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T2, 3635)), 3636));
            (dT0_dVb = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4keta, 3637), T0, 3638), T0, 3639));
          } else {
            (T1 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.999999999999ap-1), T2, 3640)), 3641));
            (T0 = replayContext.mul((replayContext.add(replayContext.literal(0x1.1000000000000p+4), replayContext.mul(replayContext.literal(0x1.4000000000000p+4), T2, 3642), 3643)), T1, 3644));
            (dT0_dVb = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4keta, 3645), T1, 3646), T1, 3647));
          }
          (dAbulk_dVg = replayContext.mul(dAbulk_dVg, T0, 3648));
          (dAbulk_dVb = replayContext.add(replayContext.mul(dAbulk_dVb, T0, 3649), replayContext.mul(Abulk, dT0_dVb, 3650), 3651));
          (dAbulk0_dVb = replayContext.add(replayContext.mul(dAbulk0_dVb, T0, 3652), replayContext.mul(Abulk0, dT0_dVb, 3653), 3654));
          (Abulk = replayContext.mul(Abulk, T0, 3655));
          (Abulk0 = replayContext.mul(Abulk0, T0, 3656));
          if (((model)->BSIM4mobMod == 0)) {
            (T0 = replayContext.add(replayContext.add(Vgsteff, Vth, 3657), Vth, 3658));
            (T2 = replayContext.add((pParam)->BSIM4ua, replayContext.mul((pParam)->BSIM4uc, Vbseff, 3659), 3660));
            (T3 = replayContext.div(T0, (model)->BSIM4toxe, 3661));
            (T6 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.div((pParam)->BSIM4ud, T3, 3662), T3, 3663), Vth, 3664), Vth, 3665));
            (T5 = replayContext.add(replayContext.mul(T3, (replayContext.add(T2, replayContext.mul((pParam)->BSIM4ub, T3, 3666), 3667)), 3668), T6, 3669));
            (T7 = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 3670), T6, 3671), T0, 3672));
            (dDenomi_dVg = replayContext.add(replayContext.div((replayContext.add(T2, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ub, 3673), T3, 3674), 3675)), (model)->BSIM4toxe, 3676), T7, 3677));
            (dDenomi_dVd = replayContext.mul((replayContext.add(replayContext.mul(dDenomi_dVg, replayContext.literal(0x1.0000000000000p+1), 3678), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3679), Vth, 3680), (replayContext.mul(T3, T3, 3681)), 3682), 3683)), dVth_dVd, 3684));
            (dDenomi_dVb = replayContext.add(replayContext.mul((replayContext.add(replayContext.mul(dDenomi_dVg, replayContext.literal(0x1.0000000000000p+1), 3685), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3686), Vth, 3687), (replayContext.mul(T3, T3, 3688)), 3689), 3690)), dVth_dVb, 3691), replayContext.mul((pParam)->BSIM4uc, T3, 3692), 3693));
          } else           if (((model)->BSIM4mobMod == 1)) {
            (T0 = replayContext.add(replayContext.add(Vgsteff, Vth, 3694), Vth, 3695));
            (T2 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4uc, Vbseff, 3696), 3697));
            (T3 = replayContext.div(T0, (model)->BSIM4toxe, 3698));
            (T4 = replayContext.mul(T3, (replayContext.add((pParam)->BSIM4ua, replayContext.mul((pParam)->BSIM4ub, T3, 3699), 3700)), 3701));
            (T6 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.div((pParam)->BSIM4ud, T3, 3702), T3, 3703), Vth, 3704), Vth, 3705));
            (T5 = replayContext.add(replayContext.mul(T4, T2, 3706), T6, 3707));
            (T7 = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 3708), T6, 3709), T0, 3710));
            (dDenomi_dVg = replayContext.add(replayContext.div(replayContext.mul((replayContext.add((pParam)->BSIM4ua, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ub, 3711), T3, 3712), 3713)), T2, 3714), (model)->BSIM4toxe, 3715), T7, 3716));
            (dDenomi_dVd = replayContext.mul((replayContext.add(replayContext.mul(dDenomi_dVg, replayContext.literal(0x1.0000000000000p+1), 3717), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3718), Vth, 3719), (replayContext.mul(T3, T3, 3720)), 3721), 3722)), dVth_dVd, 3723));
            (dDenomi_dVb = replayContext.add(replayContext.mul((replayContext.add(replayContext.mul(dDenomi_dVg, replayContext.literal(0x1.0000000000000p+1), 3724), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3725), Vth, 3726), (replayContext.mul(T3, T3, 3727)), 3728), 3729)), dVth_dVb, 3730), replayContext.mul((pParam)->BSIM4uc, T4, 3731), 3732));
          } else {
            (T0 = replayContext.div((replayContext.add(Vgsteff, (here)->BSIM4vtfbphi1, 3733)), (model)->BSIM4toxe, 3734));
            (T1 = replayContext.exp(replayContext.mul((pParam)->BSIM4eu, replayContext.log(T0, 3735), 3736), 3737));
            (dT1_dVg = replayContext.div(replayContext.div(replayContext.mul(T1, (pParam)->BSIM4eu, 3738), T0, 3739), (model)->BSIM4toxe, 3740));
            (T2 = replayContext.add((pParam)->BSIM4ua, replayContext.mul((pParam)->BSIM4uc, Vbseff, 3741), 3742));
            (T3 = replayContext.div(T0, (model)->BSIM4toxe, 3743));
            (T6 = replayContext.mul(replayContext.mul(replayContext.div(replayContext.div((pParam)->BSIM4ud, T3, 3744), T3, 3745), Vth, 3746), Vth, 3747));
            (T5 = replayContext.add(replayContext.mul(T1, T2, 3748), T6, 3749));
            (T7 = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 3750), T6, 3751), (replayContext.mul(T0, (model)->BSIM4toxe, 3752)), 3753));
            (dDenomi_dVg = replayContext.add(replayContext.mul(T2, dT1_dVg, 3754), T7, 3755));
            (dDenomi_dVd = replayContext.mul(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3756), Vth, 3757), (replayContext.mul(T3, T3, 3758)), 3759), dVth_dVd, 3760));
            (dDenomi_dVb = replayContext.add(replayContext.mul(T1, (pParam)->BSIM4uc, 3761), replayContext.mul(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4ud, 3762), Vth, 3763), (replayContext.mul(T3, T3, 3764)), 3765), dVth_dVb, 3766), 3767));
          }
          if (replayContext.compare(Comparison::greaterEqual, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.999999999999ap-1), 3768), 3769)) {
            (Denomi = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T5, 3770));
          } else {
            (T9 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.c000000000000p+2), replayContext.mul(replayContext.literal(0x1.4000000000000p+3), T5, 3771), 3772)), 3773));
            (Denomi = replayContext.mul((replayContext.add(replayContext.literal(0x1.3333333333333p-1), T5, 3774)), T9, 3775));
            (T9 = replayContext.mul(T9, T9, 3776));
            (dDenomi_dVg = replayContext.mul(dDenomi_dVg, T9, 3777));
            (dDenomi_dVd = replayContext.mul(dDenomi_dVd, T9, 3778));
            (dDenomi_dVb = replayContext.mul(dDenomi_dVb, T9, 3779));
          }
          ((here)->BSIM4ueff = (ueff = replayContext.div((here)->BSIM4u0temp, Denomi, 3780)));
          (T9 = replayContext.div(replayContext.sub(replayContext.literal(0), ueff, 3781), Denomi, 3782));
          (dueff_dVg = replayContext.mul(T9, dDenomi_dVg, 3783));
          (dueff_dVd = replayContext.mul(T9, dDenomi_dVd, 3784));
          (dueff_dVb = replayContext.mul(T9, dDenomi_dVb, 3785));
          (WVCox = replayContext.mul(replayContext.mul(Weff, (here)->BSIM4vsattemp, 3786), (model)->BSIM4coxe, 3787));
          (WVCoxRds = replayContext.mul(WVCox, Rds, 3788));
          (Esat = replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (here)->BSIM4vsattemp, 3789), ueff, 3790));
          ((here)->BSIM4EsatL = (EsatL = replayContext.mul(Esat, Leff, 3791)));
          (T0 = replayContext.div(replayContext.sub(replayContext.literal(0), EsatL, 3792), ueff, 3793));
          (dEsatL_dVg = replayContext.mul(T0, dueff_dVg, 3794));
          (dEsatL_dVd = replayContext.mul(T0, dueff_dVd, 3795));
          (dEsatL_dVb = replayContext.mul(T0, dueff_dVb, 3796));
          (a1 = (pParam)->BSIM4a1);
          if (replayContext.compare(Comparison::equal, a1, replayContext.literal(0x0.0p+0), 3797)) {
            (Lambda = (pParam)->BSIM4a2);
            (dLambda_dVg = replayContext.literal(0x0.0p+0));
          } else           if (replayContext.compare(Comparison::greater, a1, replayContext.literal(0x0.0p+0), 3798)) {
            (T0 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), (pParam)->BSIM4a2, 3799));
            (T1 = replayContext.sub(replayContext.sub(T0, replayContext.mul((pParam)->BSIM4a1, Vgsteff, 3800), 3801), replayContext.literal(0x1.a36e2eb1c432dp-14), 3802));
            (T2 = replayContext.sqrt(replayContext.add(replayContext.mul(T1, T1, 3803), replayContext.mul(replayContext.literal(0x1.a36e2eb1c432dp-12), T0, 3804), 3805), 3806));
            (Lambda = replayContext.sub(replayContext.add((pParam)->BSIM4a2, T0, 3807), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T1, T2, 3808)), 3809), 3810));
            (dLambda_dVg = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4a1, 3811), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T1, T2, 3812), 3813)), 3814));
          } else {
            (T1 = replayContext.sub(replayContext.add((pParam)->BSIM4a2, replayContext.mul((pParam)->BSIM4a1, Vgsteff, 3815), 3816), replayContext.literal(0x1.a36e2eb1c432dp-14), 3817));
            (T2 = replayContext.sqrt(replayContext.add(replayContext.mul(T1, T1, 3818), replayContext.mul(replayContext.literal(0x1.a36e2eb1c432dp-12), (pParam)->BSIM4a2, 3819), 3820), 3821));
            (Lambda = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T1, T2, 3822)), 3823));
            (dLambda_dVg = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4a1, 3824), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T1, T2, 3825), 3826)), 3827));
          }
          (Vgst2Vtm = replayContext.add(Vgsteff, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vtm, 3828), 3829));
          if (replayContext.compare(Comparison::greater, Rds, replayContext.scalar(0), 3830)) {
            (tmp2 = replayContext.add(replayContext.div(dRds_dVg, Rds, 3831), replayContext.div(dWeff_dVg, Weff, 3832), 3833));
            (tmp3 = replayContext.add(replayContext.div(dRds_dVb, Rds, 3834), replayContext.div(dWeff_dVb, Weff, 3835), 3836));
          } else {
            (tmp2 = replayContext.div(dWeff_dVg, Weff, 3837));
            (tmp3 = replayContext.div(dWeff_dVb, Weff, 3838));
          }
          if (((replayContext.compare(Comparison::equal, Rds, replayContext.literal(0x0.0p+0), 3839)) && (replayContext.compare(Comparison::equal, Lambda, replayContext.literal(0x1.0000000000000p+0), 3840)))) {
            (T0 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.mul(Abulk, EsatL, 3841), Vgst2Vtm, 3842)), 3843));
            (tmp1 = replayContext.literal(0x0.0p+0));
            (T1 = replayContext.mul(T0, T0, 3844));
            (T2 = replayContext.mul(Vgst2Vtm, T0, 3845));
            (T3 = replayContext.mul(EsatL, Vgst2Vtm, 3846));
            (Vdsat = replayContext.mul(T3, T0, 3847));
            (dT0_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.mul(Abulk, dEsatL_dVg, 3848), replayContext.mul(EsatL, dAbulk_dVg, 3849), 3850), replayContext.literal(0x1.0000000000000p+0), 3851)), 3852), T1, 3853));
            (dT0_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.mul(Abulk, dEsatL_dVd, 3854)), 3855), T1, 3856));
            (dT0_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.mul(Abulk, dEsatL_dVb, 3857), replayContext.mul(dAbulk_dVb, EsatL, 3858), 3859)), 3860), T1, 3861));
            (dVdsat_dVg = replayContext.add(replayContext.add(replayContext.mul(T3, dT0_dVg, 3862), replayContext.mul(T2, dEsatL_dVg, 3863), 3864), replayContext.mul(EsatL, T0, 3865), 3866));
            (dVdsat_dVd = replayContext.add(replayContext.mul(T3, dT0_dVd, 3867), replayContext.mul(T2, dEsatL_dVd, 3868), 3869));
            (dVdsat_dVb = replayContext.add(replayContext.mul(T3, dT0_dVb, 3870), replayContext.mul(T2, dEsatL_dVb, 3871), 3872));
          } else {
            (tmp1 = replayContext.div(dLambda_dVg, (replayContext.mul(Lambda, Lambda, 3873)), 3874));
            (T9 = replayContext.mul(Abulk, WVCoxRds, 3875));
            (T8 = replayContext.mul(Abulk, T9, 3876));
            (T7 = replayContext.mul(Vgst2Vtm, T9, 3877));
            (T6 = replayContext.mul(Vgst2Vtm, WVCoxRds, 3878));
            (T0 = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Abulk, 3879), (replayContext.add(replayContext.sub(T9, replayContext.literal(0x1.0000000000000p+0), 3880), replayContext.div(replayContext.literal(0x1.0000000000000p+0), Lambda, 3881), 3882)), 3883));
            (dT0_dVg = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.sub(replayContext.mul(T8, tmp2, 3884), replayContext.mul(Abulk, tmp1, 3885), 3886), replayContext.mul((replayContext.sub(replayContext.add(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T9, 3887), replayContext.div(replayContext.literal(0x1.0000000000000p+0), Lambda, 3888), 3889), replayContext.literal(0x1.0000000000000p+0), 3890)), dAbulk_dVg, 3891), 3892)), 3893));
            (dT0_dVb = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul(T8, (replayContext.add(replayContext.mul(replayContext.div(replayContext.literal(0x1.0000000000000p+1), Abulk, 3894), dAbulk_dVb, 3895), tmp3, 3896)), 3897), replayContext.mul((replayContext.sub(replayContext.div(replayContext.literal(0x1.0000000000000p+0), Lambda, 3898), replayContext.literal(0x1.0000000000000p+0), 3899)), dAbulk_dVb, 3900), 3901)), 3902));
            (dT0_dVd = replayContext.literal(0x0.0p+0));
            (T1 = replayContext.add(replayContext.add(replayContext.mul(Vgst2Vtm, (replayContext.sub(replayContext.div(replayContext.literal(0x1.0000000000000p+1), Lambda, 3903), replayContext.literal(0x1.0000000000000p+0), 3904)), 3905), replayContext.mul(Abulk, EsatL, 3906), 3907), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T7, 3908), 3909));
            (dT1_dVg = replayContext.add(replayContext.add(replayContext.add(replayContext.sub((replayContext.sub(replayContext.div(replayContext.literal(0x1.0000000000000p+1), Lambda, 3910), replayContext.literal(0x1.0000000000000p+0), 3911)), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vgst2Vtm, 3912), tmp1, 3913), 3914), replayContext.mul(Abulk, dEsatL_dVg, 3915), 3916), replayContext.mul(EsatL, dAbulk_dVg, 3917), 3918), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (replayContext.add(replayContext.add(T9, replayContext.mul(T7, tmp2, 3919), 3920), replayContext.mul(T6, dAbulk_dVg, 3921), 3922)), 3923), 3924));
            (dT1_dVb = replayContext.add(replayContext.add(replayContext.mul(Abulk, dEsatL_dVb, 3925), replayContext.mul(EsatL, dAbulk_dVb, 3926), 3927), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (replayContext.add(replayContext.mul(T6, dAbulk_dVb, 3928), replayContext.mul(T7, tmp3, 3929), 3930)), 3931), 3932));
            (dT1_dVd = replayContext.mul(Abulk, dEsatL_dVd, 3933));
            (T2 = replayContext.mul(Vgst2Vtm, (replayContext.add(EsatL, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T6, 3934), 3935)), 3936));
            (dT2_dVg = replayContext.add(replayContext.add(EsatL, replayContext.mul(Vgst2Vtm, dEsatL_dVg, 3937), 3938), replayContext.mul(T6, (replayContext.add(replayContext.literal(0x1.0000000000000p+2), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vgst2Vtm, 3939), tmp2, 3940), 3941)), 3942), 3943));
            (dT2_dVb = replayContext.mul(Vgst2Vtm, (replayContext.add(dEsatL_dVb, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T6, 3944), tmp3, 3945), 3946)), 3947));
            (dT2_dVd = replayContext.mul(Vgst2Vtm, dEsatL_dVd, 3948));
            (T3 = replayContext.sqrt(replayContext.sub(replayContext.mul(T1, T1, 3949), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 3950), T2, 3951), 3952), 3953));
            (Vdsat = replayContext.div((replayContext.sub(T1, T3, 3954)), T0, 3955));
            (dT3_dVg = replayContext.div((replayContext.sub(replayContext.mul(T1, dT1_dVg, 3956), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul(T0, dT2_dVg, 3957), replayContext.mul(T2, dT0_dVg, 3958), 3959)), 3960), 3961)), T3, 3962));
            (dT3_dVd = replayContext.div((replayContext.sub(replayContext.mul(T1, dT1_dVd, 3963), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul(T0, dT2_dVd, 3964), replayContext.mul(T2, dT0_dVd, 3965), 3966)), 3967), 3968)), T3, 3969));
            (dT3_dVb = replayContext.div((replayContext.sub(replayContext.mul(T1, dT1_dVb, 3970), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul(T0, dT2_dVb, 3971), replayContext.mul(T2, dT0_dVb, 3972), 3973)), 3974), 3975)), T3, 3976));
            (dVdsat_dVg = replayContext.div((replayContext.sub(replayContext.sub(dT1_dVg, replayContext.div((replayContext.sub(replayContext.sub(replayContext.mul(T1, dT1_dVg, 3977), replayContext.mul(dT0_dVg, T2, 3978), 3979), replayContext.mul(T0, dT2_dVg, 3980), 3981)), T3, 3982), 3983), replayContext.mul(Vdsat, dT0_dVg, 3984), 3985)), T0, 3986));
            (dVdsat_dVb = replayContext.div((replayContext.sub(replayContext.sub(dT1_dVb, replayContext.div((replayContext.sub(replayContext.sub(replayContext.mul(T1, dT1_dVb, 3987), replayContext.mul(dT0_dVb, T2, 3988), 3989), replayContext.mul(T0, dT2_dVb, 3990), 3991)), T3, 3992), 3993), replayContext.mul(Vdsat, dT0_dVb, 3994), 3995)), T0, 3996));
            (dVdsat_dVd = replayContext.div((replayContext.sub(dT1_dVd, replayContext.div((replayContext.sub(replayContext.mul(T1, dT1_dVd, 3997), replayContext.mul(T0, dT2_dVd, 3998), 3999)), T3, 4000), 4001)), T0, 4002));
          }
          ((here)->BSIM4vdsat = Vdsat);
          (T1 = replayContext.sub(replayContext.sub(Vdsat, Vds, 4003), (pParam)->BSIM4delta, 4004));
          (dT1_dVg = dVdsat_dVg);
          (dT1_dVd = replayContext.sub(dVdsat_dVd, replayContext.literal(0x1.0000000000000p+0), 4005));
          (dT1_dVb = dVdsat_dVb);
          (T2 = replayContext.sqrt(replayContext.add(replayContext.mul(T1, T1, 4006), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), (pParam)->BSIM4delta, 4007), Vdsat, 4008), 4009), 4010));
          (T0 = replayContext.div(T1, T2, 4011));
          (T9 = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (pParam)->BSIM4delta, 4012));
          (T3 = replayContext.div(T9, T2, 4013));
          (dT2_dVg = replayContext.add(replayContext.mul(T0, dT1_dVg, 4014), replayContext.mul(T3, dVdsat_dVg, 4015), 4016));
          (dT2_dVd = replayContext.add(replayContext.mul(T0, dT1_dVd, 4017), replayContext.mul(T3, dVdsat_dVd, 4018), 4019));
          (dT2_dVb = replayContext.add(replayContext.mul(T0, dT1_dVb, 4020), replayContext.mul(T3, dVdsat_dVb, 4021), 4022));
          if (replayContext.vdseffStability(T1, replayContext.literal(0x0.0p+0), Vdsat, (pParam)->BSIM4delta, 4023)) {
            (Vdseff = replayContext.sub(Vdsat, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T1, T2, 4024)), 4025), 4026));
            (dVdseff_dVg = replayContext.sub(dVdsat_dVg, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(dT1_dVg, dT2_dVg, 4027)), 4028), 4029));
            (dVdseff_dVd = replayContext.sub(dVdsat_dVd, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(dT1_dVd, dT2_dVd, 4030)), 4031), 4032));
            (dVdseff_dVb = replayContext.sub(dVdsat_dVb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(dT1_dVb, dT2_dVb, 4033)), 4034), 4035));
          } else {
            (T4 = replayContext.div(T9, (replayContext.sub(T2, T1, 4036)), 4037));
            (T5 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T4, 4038));
            (T6 = replayContext.div(replayContext.mul(Vdsat, T4, 4039), (replayContext.sub(T2, T1, 4040)), 4041));
            (Vdseff = replayContext.mul(Vdsat, T5, 4042));
            (dVdseff_dVg = replayContext.add(replayContext.mul(dVdsat_dVg, T5, 4043), replayContext.mul(T6, (replayContext.sub(dT2_dVg, dT1_dVg, 4044)), 4045), 4046));
            (dVdseff_dVd = replayContext.add(replayContext.mul(dVdsat_dVd, T5, 4047), replayContext.mul(T6, (replayContext.sub(dT2_dVd, dT1_dVd, 4048)), 4049), 4050));
            (dVdseff_dVb = replayContext.add(replayContext.mul(dVdsat_dVb, T5, 4051), replayContext.mul(T6, (replayContext.sub(dT2_dVb, dT1_dVb, 4052)), 4053), 4054));
          }
          if (replayContext.compare(Comparison::equal, Vds, replayContext.literal(0x0.0p+0), 4055)) {
            (Vdseff = replayContext.literal(0x0.0p+0));
            (dVdseff_dVg = replayContext.literal(0x0.0p+0));
            (dVdseff_dVb = replayContext.literal(0x0.0p+0));
          }
          if (replayContext.vdseffUpperBound(Vdseff, Vds, Vdsat, (pParam)->BSIM4delta, 4056))           (Vdseff = Vds);
          (diffVds = replayContext.vdseffDifference(Vds, Vdseff, Vdsat, (pParam)->BSIM4delta, 4057));
          ((here)->BSIM4Vdseff = Vdseff);
          if ((static_cast<int>(((model)->BSIM4lambdaGiven)) && (replayContext.compare(Comparison::greater, (model)->BSIM4lambda, replayContext.literal(0x0.0p+0), 4058)))) {
            (T1 = replayContext.mul(Leff, ueff, 4059));
            (T2 = replayContext.div((pParam)->BSIM4lambda, T1, 4060));
            (T3 = replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), T2, 4061), T1, 4062), Leff, 4063));
            (dT2_dVd = replayContext.mul(T3, dueff_dVd, 4064));
            (dT2_dVg = replayContext.mul(T3, dueff_dVg, 4065));
            (dT2_dVb = replayContext.mul(T3, dueff_dVb, 4066));
            (T5 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.mul(Esat, (pParam)->BSIM4litl, 4067)), 4068));
            (T4 = replayContext.div(replayContext.sub(replayContext.literal(0), T5, 4069), EsatL, 4070));
            (dT5_dVg = replayContext.mul(dEsatL_dVg, T4, 4071));
            (dT5_dVd = replayContext.mul(dEsatL_dVd, T4, 4072));
            (dT5_dVb = replayContext.mul(dEsatL_dVb, T4, 4073));
            (T6 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(diffVds, T5, 4074), 4075));
            (dT6_dVg = replayContext.sub(replayContext.mul(dT5_dVg, diffVds, 4076), replayContext.mul(dVdseff_dVg, T5, 4077), 4078));
            (dT6_dVd = replayContext.add(replayContext.mul(dT5_dVd, diffVds, 4079), replayContext.mul((replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4080)), T5, 4081), 4082));
            (dT6_dVb = replayContext.sub(replayContext.mul(dT5_dVb, diffVds, 4083), replayContext.mul(dVdseff_dVb, T5, 4084), 4085));
            (T7 = replayContext.div(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(replayContext.mul(T6, T6, 4086), replayContext.literal(0x1.0000000000000p+0), 4087)), 4088));
            (T8 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T7, 4089));
            (T9 = replayContext.mul(replayContext.mul(T6, T7, 4090), T7, 4091));
            (dT8_dVg = replayContext.mul(T9, dT6_dVg, 4092));
            (dT8_dVd = replayContext.mul(T9, dT6_dVd, 4093));
            (dT8_dVb = replayContext.mul(T9, dT6_dVb, 4094));
            (T10 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T2, T8, 4095), 4096));
            (dT10_dVg = replayContext.add(replayContext.mul(dT2_dVg, T8, 4097), replayContext.mul(T2, dT8_dVg, 4098), 4099));
            (dT10_dVd = replayContext.add(replayContext.mul(dT2_dVd, T8, 4100), replayContext.mul(T2, dT8_dVd, 4101), 4102));
            (dT10_dVb = replayContext.add(replayContext.mul(dT2_dVb, T8, 4103), replayContext.mul(T2, dT8_dVb, 4104), 4105));
            if (replayContext.compare(Comparison::equal, T10, replayContext.literal(0x1.0000000000000p+0), 4106))             (dT10_dVg = (dT10_dVd = (dT10_dVb = replayContext.literal(0x0.0p+0))));
            (dEsatL_dVg = replayContext.mul(dEsatL_dVg, T10, 4107));
            (dEsatL_dVg = replayContext.add(dEsatL_dVg, replayContext.mul(EsatL, dT10_dVg, 4108), 4109));
            (dEsatL_dVd = replayContext.mul(dEsatL_dVd, T10, 4110));
            (dEsatL_dVd = replayContext.add(dEsatL_dVd, replayContext.mul(EsatL, dT10_dVd, 4111), 4112));
            (dEsatL_dVb = replayContext.mul(dEsatL_dVb, T10, 4113));
            (dEsatL_dVb = replayContext.add(dEsatL_dVb, replayContext.mul(EsatL, dT10_dVb, 4114), 4115));
            (EsatL = replayContext.mul(EsatL, T10, 4116));
            ((here)->BSIM4EsatL = EsatL);
          }
          (tmp4 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Abulk, 4117), Vdsat, 4118), Vgst2Vtm, 4119), 4120));
          (T9 = replayContext.mul(WVCoxRds, Vgsteff, 4121));
          (T8 = replayContext.div(T9, Vgst2Vtm, 4122));
          (T0 = replayContext.add(replayContext.add(EsatL, Vdsat, 4123), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T9, 4124), tmp4, 4125), 4126));
          (T7 = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), WVCoxRds, 4127), tmp4, 4128));
          (dT0_dVg = replayContext.sub(replayContext.add(replayContext.add(dEsatL_dVg, dVdsat_dVg, 4129), replayContext.mul(T7, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(tmp2, Vgsteff, 4130), 4131)), 4132), 4133), replayContext.mul(T8, (replayContext.add(replayContext.sub(replayContext.mul(Abulk, dVdsat_dVg, 4134), replayContext.div(replayContext.mul(Abulk, Vdsat, 4135), Vgst2Vtm, 4136), 4137), replayContext.mul(Vdsat, dAbulk_dVg, 4138), 4139)), 4140), 4141));
          (dT0_dVb = replayContext.sub(replayContext.add(replayContext.add(dEsatL_dVb, dVdsat_dVb, 4142), replayContext.mul(replayContext.mul(T7, tmp3, 4143), Vgsteff, 4144), 4145), replayContext.mul(T8, (replayContext.add(replayContext.mul(dAbulk_dVb, Vdsat, 4146), replayContext.mul(Abulk, dVdsat_dVb, 4147), 4148)), 4149), 4150));
          (dT0_dVd = replayContext.sub(replayContext.add(dEsatL_dVd, dVdsat_dVd, 4151), replayContext.mul(replayContext.mul(T8, Abulk, 4152), dVdsat_dVd, 4153), 4154));
          (T9 = replayContext.mul(WVCoxRds, Abulk, 4155));
          (T1 = replayContext.add(replayContext.sub(replayContext.div(replayContext.literal(0x1.0000000000000p+1), Lambda, 4156), replayContext.literal(0x1.0000000000000p+0), 4157), T9, 4158));
          (dT1_dVg = replayContext.add(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 4159), tmp1, 4160), replayContext.mul(WVCoxRds, (replayContext.add(replayContext.mul(Abulk, tmp2, 4161), dAbulk_dVg, 4162)), 4163), 4164));
          (dT1_dVb = replayContext.add(replayContext.mul(dAbulk_dVb, WVCoxRds, 4165), replayContext.mul(T9, tmp3, 4166), 4167));
          (Vasat = replayContext.div(T0, T1, 4168));
          (dVasat_dVg = replayContext.div((replayContext.sub(dT0_dVg, replayContext.mul(Vasat, dT1_dVg, 4169), 4170)), T1, 4171));
          (dVasat_dVb = replayContext.div((replayContext.sub(dT0_dVb, replayContext.mul(Vasat, dT1_dVb, 4172), 4173)), T1, 4174));
          (dVasat_dVd = replayContext.div(dT0_dVd, T1, 4175));
          (tmp1 = (here)->BSIM4vtfbphi2);
          (tmp2 = replayContext.mul(replayContext.literal(0x1.7d78400000000p+27), (model)->BSIM4toxp, 4176));
          (dT0_dVg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), tmp2, 4177));
          (T0 = replayContext.mul((replayContext.add(Vgsteff, tmp1, 4178)), dT0_dVg, 4179));
          (tmp3 = replayContext.exp(replayContext.mul(replayContext.literal(0x1.6666666666666p-1), replayContext.log(T0, 4180), 4181), 4182));
          (T1 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), tmp3, 4183));
          (T2 = replayContext.div(replayContext.mul(replayContext.literal(0x1.6666666666666p-1), tmp3, 4184), T0, 4185));
          (Tcen = replayContext.div(replayContext.literal(0x1.05224e95818a7p-29), T1, 4186));
          (dTcen_dVg = replayContext.div(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), Tcen, 4187), T2, 4188), dT0_dVg, 4189), T1, 4190));
          (Coxeff = replayContext.div(replayContext.mul(replayContext.literal(0x1.c79c799649979p-34), (model)->BSIM4coxp, 4191), (replayContext.add(replayContext.literal(0x1.c79c799649979p-34), replayContext.mul((model)->BSIM4coxp, Tcen, 4192), 4193)), 4194));
          (dCoxeff_dVg = replayContext.div(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), Coxeff, 4195), Coxeff, 4196), dTcen_dVg, 4197), replayContext.literal(0x1.c79c799649979p-34), 4198));
          (CoxeffWovL = replayContext.div(replayContext.mul(Coxeff, Weff, 4199), Leff, 4200));
          (beta = replayContext.mul(ueff, CoxeffWovL, 4201));
          (T3 = replayContext.div(ueff, Leff, 4202));
          (dbeta_dVg = replayContext.add(replayContext.mul(CoxeffWovL, dueff_dVg, 4203), replayContext.mul(T3, (replayContext.add(replayContext.mul(Weff, dCoxeff_dVg, 4204), replayContext.mul(Coxeff, dWeff_dVg, 4205), 4206)), 4207), 4208));
          (dbeta_dVd = replayContext.mul(CoxeffWovL, dueff_dVd, 4209));
          (dbeta_dVb = replayContext.add(replayContext.mul(CoxeffWovL, dueff_dVb, 4210), replayContext.mul(replayContext.mul(T3, Coxeff, 4211), dWeff_dVb, 4212), 4213));
          ((here)->BSIM4AbovVgst2Vtm = replayContext.div(Abulk, Vgst2Vtm, 4214));
          (T0 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Vdseff, 4215), (here)->BSIM4AbovVgst2Vtm, 4216), 4217));
          (dT0_dVg = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 4218), (replayContext.add(replayContext.sub(replayContext.mul(Abulk, dVdseff_dVg, 4219), replayContext.div(replayContext.mul(Abulk, Vdseff, 4220), Vgst2Vtm, 4221), 4222), replayContext.mul(Vdseff, dAbulk_dVg, 4223), 4224)), 4225), Vgst2Vtm, 4226));
          (dT0_dVd = replayContext.div(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 4227), Abulk, 4228), dVdseff_dVd, 4229), Vgst2Vtm, 4230));
          (dT0_dVb = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 4231), (replayContext.add(replayContext.mul(Abulk, dVdseff_dVb, 4232), replayContext.mul(dAbulk_dVb, Vdseff, 4233), 4234)), 4235), Vgst2Vtm, 4236));
          (fgche1 = replayContext.mul(Vgsteff, T0, 4237));
          (dfgche1_dVg = replayContext.add(replayContext.mul(Vgsteff, dT0_dVg, 4238), T0, 4239));
          (dfgche1_dVd = replayContext.mul(Vgsteff, dT0_dVd, 4240));
          (dfgche1_dVb = replayContext.mul(Vgsteff, dT0_dVb, 4241));
          (T9 = replayContext.div(Vdseff, EsatL, 4242));
          (fgche2 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4243));
          (dfgche2_dVg = replayContext.div((replayContext.sub(dVdseff_dVg, replayContext.mul(T9, dEsatL_dVg, 4244), 4245)), EsatL, 4246));
          (dfgche2_dVd = replayContext.div((replayContext.sub(dVdseff_dVd, replayContext.mul(T9, dEsatL_dVd, 4247), 4248)), EsatL, 4249));
          (dfgche2_dVb = replayContext.div((replayContext.sub(dVdseff_dVb, replayContext.mul(T9, dEsatL_dVb, 4250), 4251)), EsatL, 4252));
          (gche = replayContext.div(replayContext.mul(beta, fgche1, 4253), fgche2, 4254));
          (dgche_dVg = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(beta, dfgche1_dVg, 4255), replayContext.mul(fgche1, dbeta_dVg, 4256), 4257), replayContext.mul(gche, dfgche2_dVg, 4258), 4259)), fgche2, 4260));
          (dgche_dVd = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(beta, dfgche1_dVd, 4261), replayContext.mul(fgche1, dbeta_dVd, 4262), 4263), replayContext.mul(gche, dfgche2_dVd, 4264), 4265)), fgche2, 4266));
          (dgche_dVb = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(beta, dfgche1_dVb, 4267), replayContext.mul(fgche1, dbeta_dVb, 4268), 4269), replayContext.mul(gche, dfgche2_dVb, 4270), 4271)), fgche2, 4272));
          (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(gche, Rds, 4273), 4274));
          (Idl = replayContext.div(gche, T0, 4275));
          (T1 = replayContext.div((replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Idl, Rds, 4276), 4277)), T0, 4278));
          (T2 = replayContext.mul(Idl, Idl, 4279));
          (dIdl_dVg = replayContext.sub(replayContext.mul(T1, dgche_dVg, 4280), replayContext.mul(T2, dRds_dVg, 4281), 4282));
          (dIdl_dVd = replayContext.mul(T1, dgche_dVd, 4283));
          (dIdl_dVb = replayContext.sub(replayContext.mul(T1, dgche_dVb, 4284), replayContext.mul(T2, dRds_dVb, 4285), 4286));
          if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4fprout, replayContext.literal(0x0.0p+0), 4287)) {
            (FP = replayContext.literal(0x1.0000000000000p+0));
            (dFP_dVg = replayContext.literal(0x0.0p+0));
          } else {
            (T9 = replayContext.div(replayContext.mul((pParam)->BSIM4fprout, replayContext.sqrt(Leff, 4288), 4289), Vgst2Vtm, 4290));
            (FP = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4291)), 4292));
            (dFP_dVg = replayContext.div(replayContext.mul(replayContext.mul(FP, FP, 4293), T9, 4294), Vgst2Vtm, 4295));
          }
          (T8 = replayContext.div((pParam)->BSIM4pvag, EsatL, 4296));
          (T9 = replayContext.mul(T8, Vgsteff, 4297));
          if (replayContext.compare(Comparison::greater, T9, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.ccccccccccccdp-1), 4298), 4299)) {
            (PvagTerm = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4300));
            (dPvagTerm_dVg = replayContext.mul(T8, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(Vgsteff, dEsatL_dVg, 4301), EsatL, 4302), 4303)), 4304));
            (dPvagTerm_dVb = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), T9, 4305), dEsatL_dVb, 4306), EsatL, 4307));
            (dPvagTerm_dVd = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), T9, 4308), dEsatL_dVd, 4309), EsatL, 4310));
          } else {
            (T4 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.1000000000000p+4), replayContext.mul(replayContext.literal(0x1.4000000000000p+4), T9, 4311), 4312)), 4313));
            (PvagTerm = replayContext.mul((replayContext.add(replayContext.literal(0x1.999999999999ap-1), T9, 4314)), T4, 4315));
            (T4 = replayContext.mul(T4, T4, 4316));
            (dPvagTerm_dVg = replayContext.mul(replayContext.mul(T8, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(Vgsteff, dEsatL_dVg, 4317), EsatL, 4318), 4319)), 4320), T4, 4321));
            (T9 = replayContext.mul(T9, replayContext.div(T4, EsatL, 4322), 4323));
            (dPvagTerm_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T9, 4324), dEsatL_dVb, 4325));
            (dPvagTerm_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), T9, 4326), dEsatL_dVd, 4327));
          }
          if (((replayContext.compare(Comparison::greater, (pParam)->BSIM4pclm, replayContext.literal(0x1.ee001eeac3af4p-50), 4328)) && (replayContext.compare(Comparison::greater, diffVds, replayContext.literal(0x1.b7cdfd9d7bdbbp-34), 4329)))) {
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Rds, Idl, 4330), 4331));
            (dT0_dVg = replayContext.add(replayContext.mul(dRds_dVg, Idl, 4332), replayContext.mul(Rds, dIdl_dVg, 4333), 4334));
            (dT0_dVd = replayContext.mul(Rds, dIdl_dVd, 4335));
            (dT0_dVb = replayContext.add(replayContext.mul(dRds_dVb, Idl, 4336), replayContext.mul(Rds, dIdl_dVb, 4337), 4338));
            (T2 = replayContext.div(Vdsat, Esat, 4339));
            (T1 = replayContext.add(Leff, T2, 4340));
            (dT1_dVg = replayContext.div((replayContext.sub(dVdsat_dVg, replayContext.div(replayContext.mul(T2, dEsatL_dVg, 4341), Leff, 4342), 4343)), Esat, 4344));
            (dT1_dVd = replayContext.div((replayContext.sub(dVdsat_dVd, replayContext.div(replayContext.mul(T2, dEsatL_dVd, 4345), Leff, 4346), 4347)), Esat, 4348));
            (dT1_dVb = replayContext.div((replayContext.sub(dVdsat_dVb, replayContext.div(replayContext.mul(T2, dEsatL_dVb, 4349), Leff, 4350), 4351)), Esat, 4352));
            (Cclm = replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(FP, PvagTerm, 4353), T0, 4354), T1, 4355), (replayContext.mul((pParam)->BSIM4pclm, (pParam)->BSIM4litl, 4356)), 4357));
            (dCclm_dVg = replayContext.mul(Cclm, (replayContext.add(replayContext.add(replayContext.add(replayContext.div(dFP_dVg, FP, 4358), replayContext.div(dPvagTerm_dVg, PvagTerm, 4359), 4360), replayContext.div(dT0_dVg, T0, 4361), 4362), replayContext.div(dT1_dVg, T1, 4363), 4364)), 4365));
            (dCclm_dVb = replayContext.mul(Cclm, (replayContext.add(replayContext.add(replayContext.div(dPvagTerm_dVb, PvagTerm, 4366), replayContext.div(dT0_dVb, T0, 4367), 4368), replayContext.div(dT1_dVb, T1, 4369), 4370)), 4371));
            (dCclm_dVd = replayContext.mul(Cclm, (replayContext.add(replayContext.add(replayContext.div(dPvagTerm_dVd, PvagTerm, 4372), replayContext.div(dT0_dVd, T0, 4373), 4374), replayContext.div(dT1_dVd, T1, 4375), 4376)), 4377));
            (VACLM = replayContext.mul(Cclm, diffVds, 4378));
            (dVACLM_dVg = replayContext.sub(replayContext.mul(dCclm_dVg, diffVds, 4379), replayContext.mul(dVdseff_dVg, Cclm, 4380), 4381));
            (dVACLM_dVb = replayContext.sub(replayContext.mul(dCclm_dVb, diffVds, 4382), replayContext.mul(dVdseff_dVb, Cclm, 4383), 4384));
            (dVACLM_dVd = replayContext.add(replayContext.mul(dCclm_dVd, diffVds, 4385), replayContext.mul((replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4386)), Cclm, 4387), 4388));
          } else {
            (VACLM = (Cclm = replayContext.literal(0x1.0953e2f36c500p+49)));
            (dVACLM_dVd = (dVACLM_dVg = (dVACLM_dVb = replayContext.literal(0x0.0p+0))));
            (dCclm_dVd = (dCclm_dVg = (dCclm_dVb = replayContext.literal(0x0.0p+0))));
          }
          if (replayContext.compare(Comparison::greater, (pParam)->BSIM4thetaRout, replayContext.literal(0x1.ee001eeac3af4p-50), 4389)) {
            (T8 = replayContext.mul(Abulk, Vdsat, 4390));
            (T0 = replayContext.mul(Vgst2Vtm, T8, 4391));
            (dT0_dVg = replayContext.add(replayContext.add(replayContext.mul(replayContext.mul(Vgst2Vtm, Abulk, 4392), dVdsat_dVg, 4393), T8, 4394), replayContext.mul(replayContext.mul(Vgst2Vtm, Vdsat, 4395), dAbulk_dVg, 4396), 4397));
            (dT0_dVb = replayContext.mul(Vgst2Vtm, (replayContext.add(replayContext.mul(dAbulk_dVb, Vdsat, 4398), replayContext.mul(Abulk, dVdsat_dVb, 4399), 4400)), 4401));
            (dT0_dVd = replayContext.mul(replayContext.mul(Vgst2Vtm, Abulk, 4402), dVdsat_dVd, 4403));
            (T1 = replayContext.add(Vgst2Vtm, T8, 4404));
            (dT1_dVg = replayContext.add(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Abulk, dVdsat_dVg, 4405), 4406), replayContext.mul(Vdsat, dAbulk_dVg, 4407), 4408));
            (dT1_dVb = replayContext.add(replayContext.mul(Abulk, dVdsat_dVb, 4409), replayContext.mul(dAbulk_dVb, Vdsat, 4410), 4411));
            (dT1_dVd = replayContext.mul(Abulk, dVdsat_dVd, 4412));
            (T9 = replayContext.mul(T1, T1, 4413));
            (T2 = (pParam)->BSIM4thetaRout);
            (VADIBL = replayContext.div((replayContext.sub(Vgst2Vtm, replayContext.div(T0, T1, 4414), 4415)), T2, 4416));
            (dVADIBL_dVg = replayContext.div((replayContext.add(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(dT0_dVg, T1, 4417), 4418), replayContext.div(replayContext.mul(T0, dT1_dVg, 4419), T9, 4420), 4421)), T2, 4422));
            (dVADIBL_dVb = replayContext.div((replayContext.add(replayContext.div(replayContext.sub(replayContext.literal(0), dT0_dVb, 4423), T1, 4424), replayContext.div(replayContext.mul(T0, dT1_dVb, 4425), T9, 4426), 4427)), T2, 4428));
            (dVADIBL_dVd = replayContext.div((replayContext.add(replayContext.div(replayContext.sub(replayContext.literal(0), dT0_dVd, 4429), T1, 4430), replayContext.div(replayContext.mul(T0, dT1_dVd, 4431), T9, 4432), 4433)), T2, 4434));
            (T7 = replayContext.mul((pParam)->BSIM4pdiblb, Vbseff, 4435));
            if (replayContext.compare(Comparison::greaterEqual, T7, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.ccccccccccccdp-1), 4436), 4437)) {
              (T3 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T7, 4438)), 4439));
              (VADIBL = replayContext.mul(VADIBL, T3, 4440));
              (dVADIBL_dVg = replayContext.mul(dVADIBL_dVg, T3, 4441));
              (dVADIBL_dVb = replayContext.mul((replayContext.sub(dVADIBL_dVb, replayContext.mul(VADIBL, (pParam)->BSIM4pdiblb, 4442), 4443)), T3, 4444));
              (dVADIBL_dVd = replayContext.mul(dVADIBL_dVd, T3, 4445));
            } else {
              (T4 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.add(replayContext.literal(0x1.999999999999ap-1), T7, 4446)), 4447));
              (T3 = replayContext.mul((replayContext.add(replayContext.literal(0x1.1000000000000p+4), replayContext.mul(replayContext.literal(0x1.4000000000000p+4), T7, 4448), 4449)), T4, 4450));
              (dVADIBL_dVg = replayContext.mul(dVADIBL_dVg, T3, 4451));
              (dVADIBL_dVb = replayContext.sub(replayContext.mul(dVADIBL_dVb, T3, 4452), replayContext.mul(replayContext.mul(replayContext.mul(VADIBL, (pParam)->BSIM4pdiblb, 4453), T4, 4454), T4, 4455), 4456));
              (dVADIBL_dVd = replayContext.mul(dVADIBL_dVd, T3, 4457));
              (VADIBL = replayContext.mul(VADIBL, T3, 4458));
            }
            (dVADIBL_dVg = replayContext.add(replayContext.mul(dVADIBL_dVg, PvagTerm, 4459), replayContext.mul(VADIBL, dPvagTerm_dVg, 4460), 4461));
            (dVADIBL_dVb = replayContext.add(replayContext.mul(dVADIBL_dVb, PvagTerm, 4462), replayContext.mul(VADIBL, dPvagTerm_dVb, 4463), 4464));
            (dVADIBL_dVd = replayContext.add(replayContext.mul(dVADIBL_dVd, PvagTerm, 4465), replayContext.mul(VADIBL, dPvagTerm_dVd, 4466), 4467));
            (VADIBL = replayContext.mul(VADIBL, PvagTerm, 4468));
          } else {
            (VADIBL = replayContext.literal(0x1.0953e2f36c500p+49));
            (dVADIBL_dVd = (dVADIBL_dVg = (dVADIBL_dVb = replayContext.literal(0x0.0p+0))));
          }
          (Va = replayContext.add(Vasat, VACLM, 4469));
          (dVa_dVg = replayContext.add(dVasat_dVg, dVACLM_dVg, 4470));
          (dVa_dVb = replayContext.add(dVasat_dVb, dVACLM_dVb, 4471));
          (dVa_dVd = replayContext.add(dVasat_dVd, dVACLM_dVd, 4472));
          (T0 = replayContext.mul((pParam)->BSIM4pditsd, Vds, 4473));
          if (replayContext.compare(Comparison::greater, T0, replayContext.literal(0x1.1000000000000p+5), 4474)) {
            (T1 = replayContext.literal(0x1.0953e2f36c500p+49));
            (dT1_dVd = replayContext.scalar(0));
          } else {
            (T1 = replayContext.exp(T0, 4475));
            (dT1_dVd = replayContext.mul(T1, (pParam)->BSIM4pditsd, 4476));
          }
          if (replayContext.compare(Comparison::greater, (pParam)->BSIM4pdits, replayContext.literal(0x1.ee001eeac3af4p-50), 4477)) {
            (T2 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((model)->BSIM4pditsl, Leff, 4478), 4479));
            (VADITS = replayContext.div((replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T2, T1, 4480), 4481)), (pParam)->BSIM4pdits, 4482));
            (dVADITS_dVg = replayContext.mul(VADITS, dFP_dVg, 4483));
            (dVADITS_dVd = replayContext.div(replayContext.mul(replayContext.mul(FP, T2, 4484), dT1_dVd, 4485), (pParam)->BSIM4pdits, 4486));
            (VADITS = replayContext.mul(VADITS, FP, 4487));
          } else {
            (VADITS = replayContext.literal(0x1.0953e2f36c500p+49));
            (dVADITS_dVg = (dVADITS_dVd = replayContext.scalar(0)));
          }
          if (replayContext.compare(Comparison::greater, (pParam)->BSIM4pscbe2, replayContext.literal(0x0.0p+0), 4488)) {
            if (replayContext.compare(Comparison::greater, diffVds, replayContext.div(replayContext.mul((pParam)->BSIM4pscbe1, (pParam)->BSIM4litl, 4489), replayContext.literal(0x1.1000000000000p+5), 4490), 4491)) {
              (T0 = replayContext.div(replayContext.mul((pParam)->BSIM4pscbe1, (pParam)->BSIM4litl, 4492), diffVds, 4493));
              (VASCBE = replayContext.div(replayContext.mul(Leff, replayContext.exp(T0, 4494), 4495), (pParam)->BSIM4pscbe2, 4496));
              (T1 = replayContext.div(replayContext.mul(T0, VASCBE, 4497), diffVds, 4498));
              (dVASCBE_dVg = replayContext.mul(T1, dVdseff_dVg, 4499));
              (dVASCBE_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), T1, 4500), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4501)), 4502));
              (dVASCBE_dVb = replayContext.mul(T1, dVdseff_dVb, 4503));
            } else {
              (VASCBE = replayContext.div(replayContext.mul(replayContext.literal(0x1.0953e2f36c500p+49), Leff, 4504), (pParam)->BSIM4pscbe2, 4505));
              (dVASCBE_dVg = (dVASCBE_dVd = (dVASCBE_dVb = replayContext.literal(0x0.0p+0))));
            }
          } else {
            (VASCBE = replayContext.literal(0x1.0953e2f36c500p+49));
            (dVASCBE_dVg = (dVASCBE_dVd = (dVASCBE_dVb = replayContext.literal(0x0.0p+0))));
          }
          (T9 = replayContext.div(diffVds, VADIBL, 4506));
          (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4507));
          (Idsa = replayContext.mul(Idl, T0, 4508));
          (dIdsa_dVg = replayContext.sub(replayContext.mul(T0, dIdl_dVg, 4509), replayContext.div(replayContext.mul(Idl, (replayContext.add(dVdseff_dVg, replayContext.mul(T9, dVADIBL_dVg, 4510), 4511)), 4512), VADIBL, 4513), 4514));
          (dIdsa_dVd = replayContext.add(replayContext.mul(T0, dIdl_dVd, 4515), replayContext.div(replayContext.mul(Idl, (replayContext.sub(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4516), replayContext.mul(T9, dVADIBL_dVd, 4517), 4518)), 4519), VADIBL, 4520), 4521));
          (dIdsa_dVb = replayContext.sub(replayContext.mul(T0, dIdl_dVb, 4522), replayContext.div(replayContext.mul(Idl, (replayContext.add(dVdseff_dVb, replayContext.mul(T9, dVADIBL_dVb, 4523), 4524)), 4525), VADIBL, 4526), 4527));
          (T9 = replayContext.div(diffVds, VADITS, 4528));
          (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4529));
          (dIdsa_dVg = replayContext.sub(replayContext.mul(T0, dIdsa_dVg, 4530), replayContext.div(replayContext.mul(Idsa, (replayContext.add(dVdseff_dVg, replayContext.mul(T9, dVADITS_dVg, 4531), 4532)), 4533), VADITS, 4534), 4535));
          (dIdsa_dVd = replayContext.add(replayContext.mul(T0, dIdsa_dVd, 4536), replayContext.div(replayContext.mul(Idsa, (replayContext.sub(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4537), replayContext.mul(T9, dVADITS_dVd, 4538), 4539)), 4540), VADITS, 4541), 4542));
          (dIdsa_dVb = replayContext.sub(replayContext.mul(T0, dIdsa_dVb, 4543), replayContext.div(replayContext.mul(Idsa, dVdseff_dVb, 4544), VADITS, 4545), 4546));
          (Idsa = replayContext.mul(Idsa, T0, 4547));
          (T0 = replayContext.log(replayContext.div(Va, Vasat, 4548), 4549));
          (dT0_dVg = replayContext.sub(replayContext.div(dVa_dVg, Va, 4550), replayContext.div(dVasat_dVg, Vasat, 4551), 4552));
          (dT0_dVb = replayContext.sub(replayContext.div(dVa_dVb, Va, 4553), replayContext.div(dVasat_dVb, Vasat, 4554), 4555));
          (dT0_dVd = replayContext.sub(replayContext.div(dVa_dVd, Va, 4556), replayContext.div(dVasat_dVd, Vasat, 4557), 4558));
          (T1 = replayContext.div(T0, Cclm, 4559));
          (T9 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T1, 4560));
          (dT9_dVg = replayContext.div((replayContext.sub(dT0_dVg, replayContext.mul(T1, dCclm_dVg, 4561), 4562)), Cclm, 4563));
          (dT9_dVb = replayContext.div((replayContext.sub(dT0_dVb, replayContext.mul(T1, dCclm_dVb, 4564), 4565)), Cclm, 4566));
          (dT9_dVd = replayContext.div((replayContext.sub(dT0_dVd, replayContext.mul(T1, dCclm_dVd, 4567), 4568)), Cclm, 4569));
          (dIdsa_dVg = replayContext.add(replayContext.mul(dIdsa_dVg, T9, 4570), replayContext.mul(Idsa, dT9_dVg, 4571), 4572));
          (dIdsa_dVb = replayContext.add(replayContext.mul(dIdsa_dVb, T9, 4573), replayContext.mul(Idsa, dT9_dVb, 4574), 4575));
          (dIdsa_dVd = replayContext.add(replayContext.mul(dIdsa_dVd, T9, 4576), replayContext.mul(Idsa, dT9_dVd, 4577), 4578));
          (Idsa = replayContext.mul(Idsa, T9, 4579));
          (tmp = replayContext.add((pParam)->BSIM4alpha0, replayContext.mul((pParam)->BSIM4alpha1, Leff, 4580), 4581));
          if (((replayContext.compare(Comparison::lessEqual, tmp, replayContext.literal(0x0.0p+0), 4582)) || (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4beta0, replayContext.literal(0x0.0p+0), 4583)))) {
            (Isub = (Gbd = (Gbb = (Gbg = replayContext.literal(0x0.0p+0)))));
          } else {
            (T2 = replayContext.div(tmp, Leff, 4584));
            if (replayContext.compare(Comparison::greater, diffVds, replayContext.div((pParam)->BSIM4beta0, replayContext.literal(0x1.1000000000000p+5), 4585), 4586)) {
              (T0 = replayContext.div(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4beta0, 4587), diffVds, 4588));
              (T1 = replayContext.mul(replayContext.mul(T2, diffVds, 4589), replayContext.exp(T0, 4590), 4591));
              (T3 = replayContext.mul(replayContext.div(T1, diffVds, 4592), (replayContext.sub(T0, replayContext.literal(0x1.0000000000000p+0), 4593)), 4594));
              (dT1_dVg = replayContext.mul(T3, dVdseff_dVg, 4595));
              (dT1_dVd = replayContext.mul(T3, (replayContext.sub(dVdseff_dVd, replayContext.literal(0x1.0000000000000p+0), 4596)), 4597));
              (dT1_dVb = replayContext.mul(T3, dVdseff_dVb, 4598));
            } else {
              (T3 = replayContext.mul(T2, replayContext.literal(0x1.ee001eeac3af4p-50), 4599));
              (T1 = replayContext.mul(T3, diffVds, 4600));
              (dT1_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), T3, 4601), dVdseff_dVg, 4602));
              (dT1_dVd = replayContext.mul(T3, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4603)), 4604));
              (dT1_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T3, 4605), dVdseff_dVb, 4606));
            }
            (T4 = replayContext.mul(Idsa, Vdseff, 4607));
            (Isub = replayContext.mul(T1, T4, 4608));
            (Gbg = replayContext.add(replayContext.mul(T1, (replayContext.add(replayContext.mul(dIdsa_dVg, Vdseff, 4609), replayContext.mul(Idsa, dVdseff_dVg, 4610), 4611)), 4612), replayContext.mul(T4, dT1_dVg, 4613), 4614));
            (Gbd = replayContext.add(replayContext.mul(T1, (replayContext.add(replayContext.mul(dIdsa_dVd, Vdseff, 4615), replayContext.mul(Idsa, dVdseff_dVd, 4616), 4617)), 4618), replayContext.mul(T4, dT1_dVd, 4619), 4620));
            (Gbb = replayContext.add(replayContext.mul(T1, (replayContext.add(replayContext.mul(dIdsa_dVb, Vdseff, 4621), replayContext.mul(Idsa, dVdseff_dVb, 4622), 4623)), 4624), replayContext.mul(T4, dT1_dVb, 4625), 4626));
            (Gbd = replayContext.add(Gbd, replayContext.mul(Gbg, dVgsteff_dVd, 4627), 4628));
            (Gbb = replayContext.add(Gbb, replayContext.mul(Gbg, dVgsteff_dVb, 4629), 4630));
            (Gbg = replayContext.mul(Gbg, dVgsteff_dVg, 4631));
            (Gbb = replayContext.mul(Gbb, dVbseff_dVb, 4632));
          }
          ((here)->BSIM4csub = Isub);
          ((here)->BSIM4gbbs = Gbb);
          ((here)->BSIM4gbgs = Gbg);
          ((here)->BSIM4gbds = Gbd);
          (T9 = replayContext.div(diffVds, VASCBE, 4633));
          (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), T9, 4634));
          (Ids = replayContext.mul(Idsa, T0, 4635));
          (Gm = replayContext.sub(replayContext.mul(T0, dIdsa_dVg, 4636), replayContext.div(replayContext.mul(Idsa, (replayContext.add(dVdseff_dVg, replayContext.mul(T9, dVASCBE_dVg, 4637), 4638)), 4639), VASCBE, 4640), 4641));
          (Gds = replayContext.add(replayContext.mul(T0, dIdsa_dVd, 4642), replayContext.div(replayContext.mul(Idsa, (replayContext.sub(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dVdseff_dVd, 4643), replayContext.mul(T9, dVASCBE_dVd, 4644), 4645)), 4646), VASCBE, 4647), 4648));
          (Gmb = replayContext.sub(replayContext.mul(T0, dIdsa_dVb, 4649), replayContext.div(replayContext.mul(Idsa, (replayContext.add(dVdseff_dVb, replayContext.mul(T9, dVASCBE_dVb, 4650), 4651)), 4652), VASCBE, 4653), 4654));
          (tmp1 = replayContext.add(Gds, replayContext.mul(Gm, dVgsteff_dVd, 4655), 4656));
          (tmp2 = replayContext.add(Gmb, replayContext.mul(Gm, dVgsteff_dVb, 4657), 4658));
          (tmp3 = Gm);
          (Gm = replayContext.mul((replayContext.add(replayContext.mul(Ids, dVdseff_dVg, 4659), replayContext.mul(Vdseff, tmp3, 4660), 4661)), dVgsteff_dVg, 4662));
          (Gds = replayContext.add(replayContext.mul(Ids, (replayContext.add(dVdseff_dVd, replayContext.mul(dVdseff_dVg, dVgsteff_dVd, 4663), 4664)), 4665), replayContext.mul(Vdseff, tmp1, 4666), 4667));
          (Gmb = replayContext.mul((replayContext.add(replayContext.mul(Ids, (replayContext.add(dVdseff_dVb, replayContext.mul(dVdseff_dVg, dVgsteff_dVb, 4668), 4669)), 4670), replayContext.mul(Vdseff, tmp2, 4671), 4672)), dVbseff_dVb, 4673));
          (cdrain = replayContext.mul(Ids, Vdseff, 4674));
          if ((static_cast<int>(((model)->BSIM4vtlGiven)) && (replayContext.compare(Comparison::greater, (model)->BSIM4vtl, replayContext.literal(0x0.0p+0), 4675)))) {
            (T12 = replayContext.div(replayContext.div(replayContext.literal(0x1.0000000000000p+0), Leff, 4676), CoxeffWovL, 4677));
            (T11 = replayContext.div(T12, Vgsteff, 4678));
            (T9 = replayContext.add(replayContext.div(dCoxeff_dVg, Coxeff, 4679), replayContext.div(dWeff_dVg, Weff, 4680), 4681));
            (vs = replayContext.mul(cdrain, T11, 4682));
            (dvs_dVg = replayContext.sub(replayContext.mul(Gm, T11, 4683), replayContext.mul(replayContext.mul(vs, (replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vgsteff, 4684), T9, 4685)), 4686), dVgsteff_dVg, 4687), 4688));
            (dvs_dVd = replayContext.sub(replayContext.mul(Gds, T11, 4689), replayContext.mul(replayContext.mul(vs, (replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vgsteff, 4690), T9, 4691)), 4692), dVgsteff_dVd, 4693), 4694));
            (dvs_dVb = replayContext.sub(replayContext.mul(Gmb, T11, 4695), replayContext.mul(replayContext.mul(vs, (replayContext.add(replayContext.mul((replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vgsteff, 4696), T9, 4697)), dVgsteff_dVb, 4698), replayContext.div(dWeff_dVb, Weff, 4699), 4700)), 4701), dVbseff_dVb, 4702), 4703));
            (T0 = replayContext.scalar((2 * 3)));
            (T1 = replayContext.div(vs, (replayContext.mul((pParam)->BSIM4vtl, (pParam)->BSIM4tfactor, 4704)), 4705));
            if (replayContext.compare(Comparison::greater, T1, replayContext.literal(0x0.0p+0), 4706)) {
              (T2 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.exp(replayContext.mul(T0, replayContext.log(T1, 4707), 4708), 4709), 4710));
              (T3 = replayContext.div(replayContext.mul((replayContext.sub(T2, replayContext.literal(0x1.0000000000000p+0), 4711)), T0, 4712), vs, 4713));
              (Fsevl = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.exp(replayContext.div(replayContext.log(T2, 4714), T0, 4715), 4716), 4717));
              (dT2_dVg = replayContext.mul(T3, dvs_dVg, 4718));
              (dT2_dVd = replayContext.mul(T3, dvs_dVd, 4719));
              (dT2_dVb = replayContext.mul(T3, dvs_dVb, 4720));
              (T4 = replayContext.div(replayContext.mul(replayContext.div(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+0), 4721), T0, 4722), Fsevl, 4723), T2, 4724));
              (dFsevl_dVg = replayContext.mul(T4, dT2_dVg, 4725));
              (dFsevl_dVd = replayContext.mul(T4, dT2_dVd, 4726));
              (dFsevl_dVb = replayContext.mul(T4, dT2_dVb, 4727));
            } else {
              (Fsevl = replayContext.literal(0x1.0000000000000p+0));
              (dFsevl_dVg = replayContext.literal(0x0.0p+0));
              (dFsevl_dVd = replayContext.literal(0x0.0p+0));
              (dFsevl_dVb = replayContext.literal(0x0.0p+0));
            }
            (Gm = replayContext.mul(Gm, Fsevl, 4728));
            (Gm = replayContext.add(Gm, replayContext.mul(cdrain, dFsevl_dVg, 4729), 4730));
            (Gmb = replayContext.mul(Gmb, Fsevl, 4731));
            (Gmb = replayContext.add(Gmb, replayContext.mul(cdrain, dFsevl_dVb, 4732), 4733));
            (Gds = replayContext.mul(Gds, Fsevl, 4734));
            (Gds = replayContext.add(Gds, replayContext.mul(cdrain, dFsevl_dVd, 4735), 4736));
            (cdrain = replayContext.mul(cdrain, Fsevl, 4737));
          }
          ((here)->BSIM4gds = Gds);
          ((here)->BSIM4gm = Gm);
          ((here)->BSIM4gmbs = Gmb);
          ((here)->BSIM4IdovVds = Ids);
          if (replayContext.compare(Comparison::lessEqual, (here)->BSIM4IdovVds, replayContext.literal(0x1.12e0be826d695p-30), 4738))           ((here)->BSIM4IdovVds = replayContext.literal(0x1.12e0be826d695p-30));
          if ((((((here)->BSIM4rgateMod > 1)) || (((here)->BSIM4trnqsMod != 0))) || (((here)->BSIM4acnqsMod != 0)))) {
            (T9 = replayContext.mul((pParam)->BSIM4xrcrg2, (model)->BSIM4vtm, 4739));
            (T0 = replayContext.mul(T9, beta, 4740));
            (dT0_dVd = replayContext.mul((replayContext.add(dbeta_dVd, replayContext.mul(dbeta_dVg, dVgsteff_dVd, 4741), 4742)), T9, 4743));
            (dT0_dVb = replayContext.mul((replayContext.add(dbeta_dVb, replayContext.mul(dbeta_dVg, dVgsteff_dVb, 4744), 4745)), T9, 4746));
            (dT0_dVg = replayContext.mul(dbeta_dVg, T9, 4747));
            ((here)->BSIM4gcrg = replayContext.mul((pParam)->BSIM4xrcrg1, (replayContext.add(T0, Ids, 4748)), 4749));
            ((here)->BSIM4gcrgd = replayContext.mul((pParam)->BSIM4xrcrg1, (replayContext.add(dT0_dVd, tmp1, 4750)), 4751));
            ((here)->BSIM4gcrgb = replayContext.mul(replayContext.mul((pParam)->BSIM4xrcrg1, (replayContext.add(dT0_dVb, tmp2, 4752)), 4753), dVbseff_dVb, 4754));
            ((here)->BSIM4gcrgg = replayContext.mul(replayContext.mul((pParam)->BSIM4xrcrg1, (replayContext.add(dT0_dVg, tmp3, 4755)), 4756), dVgsteff_dVg, 4757));
            if (replayContext.compare(Comparison::notEqual, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 4758)) {
              ((here)->BSIM4gcrg = replayContext.mul((here)->BSIM4gcrg, (here)->BSIM4nf, 4759));
              ((here)->BSIM4gcrgg = replayContext.mul((here)->BSIM4gcrgg, (here)->BSIM4nf, 4760));
              ((here)->BSIM4gcrgd = replayContext.mul((here)->BSIM4gcrgd, (here)->BSIM4nf, 4761));
              ((here)->BSIM4gcrgb = replayContext.mul((here)->BSIM4gcrgb, (here)->BSIM4nf, 4762));
            }
            if (((here)->BSIM4rgateMod == 2)) {
              (T10 = replayContext.mul((here)->BSIM4grgeltd, (here)->BSIM4grgeltd, 4763));
              (T11 = replayContext.add((here)->BSIM4grgeltd, (here)->BSIM4gcrg, 4764));
              ((here)->BSIM4gcrg = replayContext.div(replayContext.mul((here)->BSIM4grgeltd, (here)->BSIM4gcrg, 4765), T11, 4766));
              (T12 = replayContext.div(replayContext.div(T10, T11, 4767), T11, 4768));
              ((here)->BSIM4gcrgg = replayContext.mul((here)->BSIM4gcrgg, T12, 4769));
              ((here)->BSIM4gcrgd = replayContext.mul((here)->BSIM4gcrgd, T12, 4770));
              ((here)->BSIM4gcrgb = replayContext.mul((here)->BSIM4gcrgb, T12, 4771));
            }
            ((here)->BSIM4gcrgs = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4gcrgg, (here)->BSIM4gcrgd, 4772), (here)->BSIM4gcrgb, 4773)), 4774));
          }
          if ((model)->BSIM4rdsMod) {
            (T0 = replayContext.sub(vgs, (pParam)->BSIM4vfbsd, 4775));
            (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 4776), replayContext.literal(0x1.a36e2eb1c432dp-14), 4777), 4778));
            (vgs_eff = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 4779)), 4780));
            (dvgs_eff_dvg = replayContext.div(vgs_eff, T1, 4781));
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4prwg, vgs_eff, 4782), 4783));
            (dT0_dvg = replayContext.mul(replayContext.div(replayContext.div(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwg, 4784), T0, 4785), T0, 4786), dvgs_eff_dvg, 4787));
            (T1 = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwb, 4788), vbs, 4789));
            (dT1_dvb = replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwb, 4790));
            (T2 = replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), T0, 4791), T1, 4792));
            (T3 = replayContext.add(T2, replayContext.sqrt(replayContext.add(replayContext.mul(T2, T2, 4793), replayContext.literal(0x1.47ae147ae147bp-7), 4794), 4795), 4796));
            (dT3_dvg = replayContext.div(T3, (replayContext.sub(T3, T2, 4797)), 4798));
            (dT3_dvb = replayContext.mul(dT3_dvg, dT1_dvb, 4799));
            (dT3_dvg = replayContext.mul(dT3_dvg, dT0_dvg, 4800));
            (T4 = replayContext.mul((pParam)->BSIM4rs0, replayContext.literal(0x1.0000000000000p-1), 4801));
            (Rs = replayContext.add((pParam)->BSIM4rswmin, replayContext.mul(T3, T4, 4802), 4803));
            (dRs_dvg = replayContext.mul(T4, dT3_dvg, 4804));
            (dRs_dvb = replayContext.mul(T4, dT3_dvb, 4805));
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((here)->BSIM4sourceConductance, Rs, 4806), 4807));
            ((here)->BSIM4gstot = replayContext.div((here)->BSIM4sourceConductance, T0, 4808));
            (T0 = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4gstot, 4809), (here)->BSIM4gstot, 4810));
            (dgstot_dvd = replayContext.literal(0x0.0p+0));
            (dgstot_dvg = replayContext.mul(T0, dRs_dvg, 4811));
            (dgstot_dvb = replayContext.mul(T0, dRs_dvb, 4812));
            (dgstot_dvs = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(dgstot_dvg, dgstot_dvb, 4813), dgstot_dvd, 4814)), 4815));
            (T0 = replayContext.sub(vgd, (pParam)->BSIM4vfbsd, 4816));
            (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 4817), replayContext.literal(0x1.a36e2eb1c432dp-14), 4818), 4819));
            (vgd_eff = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 4820)), 4821));
            (dvgd_eff_dvg = replayContext.div(vgd_eff, T1, 4822));
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((pParam)->BSIM4prwg, vgd_eff, 4823), 4824));
            (dT0_dvg = replayContext.mul(replayContext.div(replayContext.div(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwg, 4825), T0, 4826), T0, 4827), dvgd_eff_dvg, 4828));
            (T1 = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwb, 4829), vbd, 4830));
            (dT1_dvb = replayContext.sub(replayContext.literal(0), (pParam)->BSIM4prwb, 4831));
            (T2 = replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), T0, 4832), T1, 4833));
            (T3 = replayContext.add(T2, replayContext.sqrt(replayContext.add(replayContext.mul(T2, T2, 4834), replayContext.literal(0x1.47ae147ae147bp-7), 4835), 4836), 4837));
            (dT3_dvg = replayContext.div(T3, (replayContext.sub(T3, T2, 4838)), 4839));
            (dT3_dvb = replayContext.mul(dT3_dvg, dT1_dvb, 4840));
            (dT3_dvg = replayContext.mul(dT3_dvg, dT0_dvg, 4841));
            (T4 = replayContext.mul((pParam)->BSIM4rd0, replayContext.literal(0x1.0000000000000p-1), 4842));
            (Rd = replayContext.add((pParam)->BSIM4rdwmin, replayContext.mul(T3, T4, 4843), 4844));
            (dRd_dvg = replayContext.mul(T4, dT3_dvg, 4845));
            (dRd_dvb = replayContext.mul(T4, dT3_dvb, 4846));
            (T0 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((here)->BSIM4drainConductance, Rd, 4847), 4848));
            ((here)->BSIM4gdtot = replayContext.div((here)->BSIM4drainConductance, T0, 4849));
            (T0 = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4gdtot, 4850), (here)->BSIM4gdtot, 4851));
            (dgdtot_dvs = replayContext.literal(0x0.0p+0));
            (dgdtot_dvg = replayContext.mul(T0, dRd_dvg, 4852));
            (dgdtot_dvb = replayContext.mul(T0, dRd_dvb, 4853));
            (dgdtot_dvd = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(dgdtot_dvg, dgdtot_dvb, 4854), dgdtot_dvs, 4855)), 4856));
            ((here)->BSIM4gstotd = replayContext.mul(vses, dgstot_dvd, 4857));
            ((here)->BSIM4gstotg = replayContext.mul(vses, dgstot_dvg, 4858));
            ((here)->BSIM4gstots = replayContext.mul(vses, dgstot_dvs, 4859));
            ((here)->BSIM4gstotb = replayContext.mul(vses, dgstot_dvb, 4860));
            (T2 = replayContext.sub(vdes, vds, 4861));
            ((here)->BSIM4gdtotd = replayContext.mul(T2, dgdtot_dvd, 4862));
            ((here)->BSIM4gdtotg = replayContext.mul(T2, dgdtot_dvg, 4863));
            ((here)->BSIM4gdtots = replayContext.mul(T2, dgdtot_dvs, 4864));
            ((here)->BSIM4gdtotb = replayContext.mul(T2, dgdtot_dvb, 4865));
          } else {
            ((here)->BSIM4gstot = ((here)->BSIM4gstotd = ((here)->BSIM4gstotg = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4gstots = ((here)->BSIM4gstotb = replayContext.literal(0x0.0p+0)));
            ((here)->BSIM4gdtot = ((here)->BSIM4gdtotd = ((here)->BSIM4gdtotg = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4gdtots = ((here)->BSIM4gdtotb = replayContext.literal(0x0.0p+0)));
          }
          (vgs_eff = (here)->BSIM4vgs_eff);
          (dvgs_eff_dvg = (here)->BSIM4dvgs_eff_dvg);
          (T0 = replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (model)->BSIM4toxe, 4866));
          (T1 = replayContext.div((replayContext.sub(replayContext.sub(vds, vgs_eff, 4867), (pParam)->BSIM4egidl, 4868)), T0, 4869));
          if ((((((replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4agidl, replayContext.literal(0x0.0p+0), 4870)) || (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4bgidl, replayContext.literal(0x0.0p+0), 4871))) || (replayContext.compare(Comparison::lessEqual, T1, replayContext.literal(0x0.0p+0), 4872))) || (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4cgidl, replayContext.literal(0x0.0p+0), 4873))) || (replayContext.compare(Comparison::greater, vbd, replayContext.literal(0x0.0p+0), 4874))))           (Igidl = (Ggidld = (Ggidlg = (Ggidlb = replayContext.literal(0x0.0p+0))))); else {
            (dT1_dVd = replayContext.div(replayContext.literal(0x1.0000000000000p+0), T0, 4875));
            (dT1_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), dvgs_eff_dvg, 4876), dT1_dVd, 4877));
            (T2 = replayContext.div((pParam)->BSIM4bgidl, T1, 4878));
            if (replayContext.compare(Comparison::less, T2, replayContext.literal(0x1.9000000000000p+6), 4879)) {
              (Igidl = replayContext.mul(replayContext.mul(replayContext.mul((pParam)->BSIM4agidl, (pParam)->BSIM4weffCJ, 4880), T1, 4881), replayContext.exp(replayContext.sub(replayContext.literal(0), T2, 4882), 4883), 4884));
              (T3 = replayContext.div(replayContext.mul(Igidl, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T2, 4885)), 4886), T1, 4887));
              (Ggidld = replayContext.mul(T3, dT1_dVd, 4888));
              (Ggidlg = replayContext.mul(T3, dT1_dVg, 4889));
            } else {
              (Igidl = replayContext.mul(replayContext.mul((pParam)->BSIM4agidl, (pParam)->BSIM4weffCJ, 4890), replayContext.literal(0x1.a8c1f14e20be0p-145), 4891));
              (Ggidld = replayContext.mul(Igidl, dT1_dVd, 4892));
              (Ggidlg = replayContext.mul(Igidl, dT1_dVg, 4893));
              (Igidl = replayContext.mul(Igidl, T1, 4894));
            }
            (T4 = replayContext.mul(vbd, vbd, 4895));
            (T5 = replayContext.mul(replayContext.sub(replayContext.literal(0), vbd, 4896), T4, 4897));
            (T6 = replayContext.add((pParam)->BSIM4cgidl, T5, 4898));
            (T7 = replayContext.div(T5, T6, 4899));
            (T8 = replayContext.div(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (pParam)->BSIM4cgidl, 4900), T4, 4901), T6, 4902), T6, 4903));
            (Ggidld = replayContext.add(replayContext.mul(Ggidld, T7, 4904), replayContext.mul(Igidl, T8, 4905), 4906));
            (Ggidlg = replayContext.mul(Ggidlg, T7, 4907));
            (Ggidlb = replayContext.mul(replayContext.sub(replayContext.literal(0), Igidl, 4908), T8, 4909));
            (Igidl = replayContext.mul(Igidl, T7, 4910));
          }
          ((here)->BSIM4Igidl = Igidl);
          ((here)->BSIM4ggidld = Ggidld);
          ((here)->BSIM4ggidlg = Ggidlg);
          ((here)->BSIM4ggidlb = Ggidlb);
          (vgd_eff = (here)->BSIM4vgd_eff);
          (dvgd_eff_dvg = (here)->BSIM4dvgd_eff_dvg);
          (T1 = replayContext.div((replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), vds, 4911), vgd_eff, 4912), (pParam)->BSIM4egidl, 4913)), T0, 4914));
          if ((((((replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4agidl, replayContext.literal(0x0.0p+0), 4915)) || (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4bgidl, replayContext.literal(0x0.0p+0), 4916))) || (replayContext.compare(Comparison::lessEqual, T1, replayContext.literal(0x0.0p+0), 4917))) || (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4cgidl, replayContext.literal(0x0.0p+0), 4918))) || (replayContext.compare(Comparison::greater, vbs, replayContext.literal(0x0.0p+0), 4919))))           (Igisl = (Ggisls = (Ggislg = (Ggislb = replayContext.literal(0x0.0p+0))))); else {
            (dT1_dVd = replayContext.div(replayContext.literal(0x1.0000000000000p+0), T0, 4920));
            (dT1_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), dvgd_eff_dvg, 4921), dT1_dVd, 4922));
            (T2 = replayContext.div((pParam)->BSIM4bgidl, T1, 4923));
            if (replayContext.compare(Comparison::less, T2, replayContext.literal(0x1.9000000000000p+6), 4924)) {
              (Igisl = replayContext.mul(replayContext.mul(replayContext.mul((pParam)->BSIM4agidl, (pParam)->BSIM4weffCJ, 4925), T1, 4926), replayContext.exp(replayContext.sub(replayContext.literal(0), T2, 4927), 4928), 4929));
              (T3 = replayContext.div(replayContext.mul(Igisl, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T2, 4930)), 4931), T1, 4932));
              (Ggisls = replayContext.mul(T3, dT1_dVd, 4933));
              (Ggislg = replayContext.mul(T3, dT1_dVg, 4934));
            } else {
              (Igisl = replayContext.mul(replayContext.mul((pParam)->BSIM4agidl, (pParam)->BSIM4weffCJ, 4935), replayContext.literal(0x1.a8c1f14e20be0p-145), 4936));
              (Ggisls = replayContext.mul(Igisl, dT1_dVd, 4937));
              (Ggislg = replayContext.mul(Igisl, dT1_dVg, 4938));
              (Igisl = replayContext.mul(Igisl, T1, 4939));
            }
            (T4 = replayContext.mul(vbs, vbs, 4940));
            (T5 = replayContext.mul(replayContext.sub(replayContext.literal(0), vbs, 4941), T4, 4942));
            (T6 = replayContext.add((pParam)->BSIM4cgidl, T5, 4943));
            (T7 = replayContext.div(T5, T6, 4944));
            (T8 = replayContext.div(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), (pParam)->BSIM4cgidl, 4945), T4, 4946), T6, 4947), T6, 4948));
            (Ggisls = replayContext.add(replayContext.mul(Ggisls, T7, 4949), replayContext.mul(Igisl, T8, 4950), 4951));
            (Ggislg = replayContext.mul(Ggislg, T7, 4952));
            (Ggislb = replayContext.mul(replayContext.sub(replayContext.literal(0), Igisl, 4953), T8, 4954));
            (Igisl = replayContext.mul(Igisl, T7, 4955));
          }
          ((here)->BSIM4Igisl = Igisl);
          ((here)->BSIM4ggisls = Ggisls);
          ((here)->BSIM4ggislg = Ggislg);
          ((here)->BSIM4ggislb = Ggislb);
          if (((((model)->BSIM4igcMod != 0)) || (((model)->BSIM4igbMod != 0)))) {
            (Vfb = (here)->BSIM4vfbzb);
            (V3 = replayContext.sub(replayContext.add(replayContext.sub(Vfb, Vgs_eff, 4956), Vbseff, 4957), replayContext.literal(0x1.47ae147ae147bp-6), 4958));
            if (replayContext.compare(Comparison::lessEqual, Vfb, replayContext.literal(0x0.0p+0), 4959))             (T0 = replayContext.sqrt(replayContext.sub(replayContext.mul(V3, V3, 4960), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 4961), Vfb, 4962), 4963), 4964)); else             (T0 = replayContext.sqrt(replayContext.add(replayContext.mul(V3, V3, 4965), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 4966), Vfb, 4967), 4968), 4969));
            (T1 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(V3, T0, 4970), 4971)), 4972));
            (Vfbeff = replayContext.sub(Vfb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(V3, T0, 4973)), 4974), 4975));
            (dVfbeff_dVg = replayContext.mul(T1, dVgs_eff_dVg, 4976));
            (dVfbeff_dVb = replayContext.sub(replayContext.literal(0), T1, 4977));
            (Voxacc = replayContext.sub(Vfb, Vfbeff, 4978));
            (dVoxacc_dVg = replayContext.sub(replayContext.literal(0), dVfbeff_dVg, 4979));
            (dVoxacc_dVb = replayContext.sub(replayContext.literal(0), dVfbeff_dVb, 4980));
            if (replayContext.compare(Comparison::less, Voxacc, replayContext.literal(0x0.0p+0), 4981))             (Voxacc = (dVoxacc_dVg = (dVoxacc_dVb = replayContext.literal(0x0.0p+0))));
            (T0 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1ox, 4982));
            (T3 = replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfbeff, 4983), Vbseff, 4984), Vgsteff, 4985));
            if (replayContext.compare(Comparison::equal, (pParam)->BSIM4k1ox, replayContext.literal(0x0.0p+0), 4986))             (Voxdepinv = (dVoxdepinv_dVg = (dVoxdepinv_dVd = (dVoxdepinv_dVb = replayContext.literal(0x0.0p+0))))); else             if (replayContext.compare(Comparison::less, T3, replayContext.literal(0x0.0p+0), 4987)) {
              (Voxdepinv = replayContext.sub(replayContext.literal(0), T3, 4988));
              (dVoxdepinv_dVg = replayContext.add(replayContext.add(replayContext.sub(replayContext.literal(0), dVgs_eff_dVg, 4989), dVfbeff_dVg, 4990), dVgsteff_dVg, 4991));
              (dVoxdepinv_dVd = dVgsteff_dVd);
              (dVoxdepinv_dVb = replayContext.add(replayContext.add(dVfbeff_dVb, replayContext.literal(0x1.0000000000000p+0), 4992), dVgsteff_dVb, 4993));
            } else {
              (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 4994), T3, 4995), 4996));
              (T2 = replayContext.div(T0, T1, 4997));
              (Voxdepinv = replayContext.mul((pParam)->BSIM4k1ox, (replayContext.sub(T1, T0, 4998)), 4999));
              (dVoxdepinv_dVg = replayContext.mul(T2, (replayContext.sub(replayContext.sub(dVgs_eff_dVg, dVfbeff_dVg, 5000), dVgsteff_dVg, 5001)), 5002));
              (dVoxdepinv_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 5003), dVgsteff_dVd, 5004));
              (dVoxdepinv_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 5005), (replayContext.add(replayContext.add(dVfbeff_dVb, replayContext.literal(0x1.0000000000000p+0), 5006), dVgsteff_dVb, 5007)), 5008));
            }
            (Voxdepinv = replayContext.add(Voxdepinv, Vgsteff, 5009));
            (dVoxdepinv_dVg = replayContext.add(dVoxdepinv_dVg, dVgsteff_dVg, 5010));
            (dVoxdepinv_dVd = replayContext.add(dVoxdepinv_dVd, dVgsteff_dVd, 5011));
            (dVoxdepinv_dVb = replayContext.add(dVoxdepinv_dVb, dVgsteff_dVb, 5012));
          }
          if (((model)->BSIM4tempMod < 2))           (tmp = Vtm); else           (tmp = Vtm0);
          if ((model)->BSIM4igcMod) {
            (T0 = replayContext.mul(tmp, (pParam)->BSIM4nigc, 5013));
            if (((model)->BSIM4igcMod == 1)) {
              (VxNVt = replayContext.div((replayContext.sub(Vgs_eff, replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 5014), 5015)), T0, 5016));
              if (replayContext.compare(Comparison::greater, VxNVt, replayContext.literal(0x1.1000000000000p+5), 5017)) {
                (Vaux = replayContext.sub(Vgs_eff, replayContext.mul(replayContext.scalar((model)->BSIM4type), (here)->BSIM4vth0, 5018), 5019));
                (dVaux_dVg = dVgs_eff_dVg);
                (dVaux_dVd = replayContext.literal(0x0.0p+0));
                (dVaux_dVb = replayContext.literal(0x0.0p+0));
              }
            } else             if (((model)->BSIM4igcMod == 2)) {
              (VxNVt = replayContext.div((replayContext.sub(Vgs_eff, (here)->BSIM4von, 5020)), T0, 5021));
              if (replayContext.compare(Comparison::greater, VxNVt, replayContext.literal(0x1.1000000000000p+5), 5022)) {
                (Vaux = replayContext.sub(Vgs_eff, (here)->BSIM4von, 5023));
                (dVaux_dVg = dVgs_eff_dVg);
                (dVaux_dVd = replayContext.sub(replayContext.literal(0), dVth_dVd, 5024));
                (dVaux_dVb = replayContext.sub(replayContext.literal(0), dVth_dVb, 5025));
              }
            }
            if (replayContext.compare(Comparison::less, VxNVt, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5026), 5027)) {
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.literal(0x1.ee001eeac3af4p-50), 5028), 5029), 5030));
              (dVaux_dVg = (dVaux_dVd = (dVaux_dVb = replayContext.literal(0x0.0p+0))));
            } else             if (((replayContext.compare(Comparison::greaterEqual, VxNVt, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5031), 5032)) && (replayContext.compare(Comparison::lessEqual, VxNVt, replayContext.literal(0x1.1000000000000p+5), 5033)))) {
              (ExpVxNVt = replayContext.exp(VxNVt, 5034));
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5035), 5036), 5037));
              (dVaux_dVg = replayContext.div(ExpVxNVt, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5038)), 5039));
              if (((model)->BSIM4igcMod == 1)) {
                (dVaux_dVd = replayContext.literal(0x0.0p+0));
                (dVaux_dVb = replayContext.literal(0x0.0p+0));
              } else               if (((model)->BSIM4igcMod == 2)) {
                (dVaux_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), dVgs_eff_dVg, 5040), dVth_dVd, 5041));
                (dVaux_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), dVgs_eff_dVg, 5042), dVth_dVb, 5043));
              }
              (dVaux_dVg = replayContext.mul(dVaux_dVg, dVgs_eff_dVg, 5044));
            }
            (T2 = replayContext.mul(Vgs_eff, Vaux, 5045));
            (dT2_dVg = replayContext.add(replayContext.mul(dVgs_eff_dVg, Vaux, 5046), replayContext.mul(Vgs_eff, dVaux_dVg, 5047), 5048));
            (dT2_dVd = replayContext.mul(Vgs_eff, dVaux_dVd, 5049));
            (dT2_dVb = replayContext.mul(Vgs_eff, dVaux_dVb, 5050));
            (T11 = (pParam)->BSIM4Aechvb);
            (T12 = (pParam)->BSIM4Bechvb);
            (T3 = replayContext.sub(replayContext.mul((pParam)->BSIM4aigc, (pParam)->BSIM4cigc, 5051), (pParam)->BSIM4bigc, 5052));
            (T4 = replayContext.mul((pParam)->BSIM4bigc, (pParam)->BSIM4cigc, 5053));
            (T5 = replayContext.mul(T12, (replayContext.sub(replayContext.add((pParam)->BSIM4aigc, replayContext.mul(T3, Voxdepinv, 5054), 5055), replayContext.mul(replayContext.mul(T4, Voxdepinv, 5056), Voxdepinv, 5057), 5058)), 5059));
            if (replayContext.compare(Comparison::greater, T5, replayContext.literal(0x1.1000000000000p+5), 5060)) {
              (T6 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT6_dVg = (dT6_dVd = (dT6_dVb = replayContext.literal(0x0.0p+0))));
            } else             if (replayContext.compare(Comparison::less, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5061), 5062)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT6_dVg = (dT6_dVd = (dT6_dVb = replayContext.literal(0x0.0p+0))));
            } else {
              (T6 = replayContext.exp(T5, 5063));
              (dT6_dVg = replayContext.mul(replayContext.mul(T6, T12, 5064), (replayContext.sub(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5065), Voxdepinv, 5066), 5067)), 5068));
              (dT6_dVd = replayContext.mul(dT6_dVg, dVoxdepinv_dVd, 5069));
              (dT6_dVb = replayContext.mul(dT6_dVg, dVoxdepinv_dVb, 5070));
              (dT6_dVg = replayContext.mul(dT6_dVg, dVoxdepinv_dVg, 5071));
            }
            (Igc = replayContext.mul(replayContext.mul(T11, T2, 5072), T6, 5073));
            (dIgc_dVg = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVg, 5074), replayContext.mul(T6, dT2_dVg, 5075), 5076)), 5077));
            (dIgc_dVd = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVd, 5078), replayContext.mul(T6, dT2_dVd, 5079), 5080)), 5081));
            (dIgc_dVb = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVb, 5082), replayContext.mul(T6, dT2_dVb, 5083), 5084)), 5085));
            if ((model)->BSIM4pigcdGiven) {
              (Pigcd = (pParam)->BSIM4pigcd);
              (dPigcd_dVg = (dPigcd_dVd = (dPigcd_dVb = replayContext.literal(0x0.0p+0))));
            } else {
              (T11 = replayContext.mul((pParam)->BSIM4Bechvb, (model)->BSIM4toxe, 5086));
              (T12 = replayContext.add(Vgsteff, replayContext.literal(0x1.79ca10c924223p-67), 5087));
              (T13 = replayContext.div(replayContext.div(T11, T12, 5088), T12, 5089));
              (T14 = replayContext.div(replayContext.sub(replayContext.literal(0), T13, 5090), T12, 5091));
              (Pigcd = replayContext.mul(T13, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Vdseff, 5092), T12, 5093), 5094)), 5095));
              (dPigcd_dVg = replayContext.mul(T14, (replayContext.add(replayContext.literal(0x1.0000000000000p+1), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(dVdseff_dVg, replayContext.div(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), Vdseff, 5096), T12, 5097), 5098)), 5099), 5100)), 5101));
              (dPigcd_dVd = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T14, 5102), dVdseff_dVd, 5103));
              (dPigcd_dVb = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T14, 5104), dVdseff_dVb, 5105));
            }
            (T7 = replayContext.mul(replayContext.sub(replayContext.literal(0), Pigcd, 5106), Vdseff, 5107));
            (dT7_dVg = replayContext.sub(replayContext.mul(replayContext.sub(replayContext.literal(0), Vdseff, 5108), dPigcd_dVg, 5109), replayContext.mul(Pigcd, dVdseff_dVg, 5110), 5111));
            (dT7_dVd = replayContext.add(replayContext.sub(replayContext.mul(replayContext.sub(replayContext.literal(0), Vdseff, 5112), dPigcd_dVd, 5113), replayContext.mul(Pigcd, dVdseff_dVd, 5114), 5115), replayContext.mul(dT7_dVg, dVgsteff_dVd, 5116), 5117));
            (dT7_dVb = replayContext.add(replayContext.sub(replayContext.mul(replayContext.sub(replayContext.literal(0), Vdseff, 5118), dPigcd_dVb, 5119), replayContext.mul(Pigcd, dVdseff_dVb, 5120), 5121), replayContext.mul(dT7_dVg, dVgsteff_dVb, 5122), 5123));
            (dT7_dVg = replayContext.mul(dT7_dVg, dVgsteff_dVg, 5124));
            (dT7_dVb = replayContext.mul(dT7_dVb, dVbseff_dVb, 5125));
            (T8 = replayContext.add(replayContext.mul(T7, T7, 5126), replayContext.literal(0x1.a36e2eb1c432dp-13), 5127));
            (dT8_dVg = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T7, 5128));
            (dT8_dVd = replayContext.mul(dT8_dVg, dT7_dVd, 5129));
            (dT8_dVb = replayContext.mul(dT8_dVg, dT7_dVb, 5130));
            (dT8_dVg = replayContext.mul(dT8_dVg, dT7_dVg, 5131));
            if (replayContext.compare(Comparison::greater, T7, replayContext.literal(0x1.1000000000000p+5), 5132)) {
              (T9 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT9_dVg = (dT9_dVd = (dT9_dVb = replayContext.literal(0x0.0p+0))));
            } else             if (replayContext.compare(Comparison::less, T7, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5133), 5134)) {
              (T9 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT9_dVg = (dT9_dVd = (dT9_dVb = replayContext.literal(0x0.0p+0))));
            } else {
              (T9 = replayContext.exp(T7, 5135));
              (dT9_dVg = replayContext.mul(T9, dT7_dVg, 5136));
              (dT9_dVd = replayContext.mul(T9, dT7_dVd, 5137));
              (dT9_dVb = replayContext.mul(T9, dT7_dVb, 5138));
            }
            (T0 = replayContext.mul(T8, T8, 5139));
            (T1 = replayContext.add(replayContext.sub(T9, replayContext.literal(0x1.0000000000000p+0), 5140), replayContext.literal(0x1.a36e2eb1c432dp-14), 5141));
            (T10 = replayContext.div((replayContext.sub(T1, T7, 5142)), T8, 5143));
            (dT10_dVg = replayContext.div((replayContext.sub(replayContext.sub(dT9_dVg, dT7_dVg, 5144), replayContext.mul(T10, dT8_dVg, 5145), 5146)), T8, 5147));
            (dT10_dVd = replayContext.div((replayContext.sub(replayContext.sub(dT9_dVd, dT7_dVd, 5148), replayContext.mul(T10, dT8_dVd, 5149), 5150)), T8, 5151));
            (dT10_dVb = replayContext.div((replayContext.sub(replayContext.sub(dT9_dVb, dT7_dVb, 5152), replayContext.mul(T10, dT8_dVb, 5153), 5154)), T8, 5155));
            (Igcs = replayContext.mul(Igc, T10, 5156));
            (dIgcs_dVg = replayContext.add(replayContext.mul(dIgc_dVg, T10, 5157), replayContext.mul(Igc, dT10_dVg, 5158), 5159));
            (dIgcs_dVd = replayContext.add(replayContext.mul(dIgc_dVd, T10, 5160), replayContext.mul(Igc, dT10_dVd, 5161), 5162));
            (dIgcs_dVb = replayContext.add(replayContext.mul(dIgc_dVb, T10, 5163), replayContext.mul(Igc, dT10_dVb, 5164), 5165));
            (T1 = replayContext.sub(replayContext.sub(T9, replayContext.literal(0x1.0000000000000p+0), 5166), replayContext.literal(0x1.a36e2eb1c432dp-14), 5167));
            (T10 = replayContext.div((replayContext.sub(replayContext.mul(T7, T9, 5168), T1, 5169)), T8, 5170));
            (dT10_dVg = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(dT7_dVg, T9, 5171), replayContext.mul((replayContext.sub(T7, replayContext.literal(0x1.0000000000000p+0), 5172)), dT9_dVg, 5173), 5174), replayContext.mul(T10, dT8_dVg, 5175), 5176)), T8, 5177));
            (dT10_dVd = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(dT7_dVd, T9, 5178), replayContext.mul((replayContext.sub(T7, replayContext.literal(0x1.0000000000000p+0), 5179)), dT9_dVd, 5180), 5181), replayContext.mul(T10, dT8_dVd, 5182), 5183)), T8, 5184));
            (dT10_dVb = replayContext.div((replayContext.sub(replayContext.add(replayContext.mul(dT7_dVb, T9, 5185), replayContext.mul((replayContext.sub(T7, replayContext.literal(0x1.0000000000000p+0), 5186)), dT9_dVb, 5187), 5188), replayContext.mul(T10, dT8_dVb, 5189), 5190)), T8, 5191));
            (Igcd = replayContext.mul(Igc, T10, 5192));
            (dIgcd_dVg = replayContext.add(replayContext.mul(dIgc_dVg, T10, 5193), replayContext.mul(Igc, dT10_dVg, 5194), 5195));
            (dIgcd_dVd = replayContext.add(replayContext.mul(dIgc_dVd, T10, 5196), replayContext.mul(Igc, dT10_dVd, 5197), 5198));
            (dIgcd_dVb = replayContext.add(replayContext.mul(dIgc_dVb, T10, 5199), replayContext.mul(Igc, dT10_dVb, 5200), 5201));
            ((here)->BSIM4Igcs = Igcs);
            ((here)->BSIM4gIgcsg = dIgcs_dVg);
            ((here)->BSIM4gIgcsd = dIgcs_dVd);
            ((here)->BSIM4gIgcsb = replayContext.mul(dIgcs_dVb, dVbseff_dVb, 5202));
            ((here)->BSIM4Igcd = Igcd);
            ((here)->BSIM4gIgcdg = dIgcd_dVg);
            ((here)->BSIM4gIgcdd = dIgcd_dVd);
            ((here)->BSIM4gIgcdb = replayContext.mul(dIgcd_dVb, dVbseff_dVb, 5203));
            (T0 = replayContext.sub(vgs, (replayContext.add((pParam)->BSIM4vfbsd, (pParam)->BSIM4vfbsdoff, 5204)), 5205));
            (vgs_eff = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 5206), replayContext.literal(0x1.a36e2eb1c432dp-14), 5207), 5208));
            (dvgs_eff_dvg = replayContext.div(T0, vgs_eff, 5209));
            (T2 = replayContext.mul(vgs, vgs_eff, 5210));
            (dT2_dVg = replayContext.add(replayContext.mul(vgs, dvgs_eff_dvg, 5211), vgs_eff, 5212));
            (T11 = (pParam)->BSIM4AechvbEdge);
            (T12 = (pParam)->BSIM4BechvbEdge);
            (T3 = replayContext.sub(replayContext.mul((pParam)->BSIM4aigsd, (pParam)->BSIM4cigsd, 5213), (pParam)->BSIM4bigsd, 5214));
            (T4 = replayContext.mul((pParam)->BSIM4bigsd, (pParam)->BSIM4cigsd, 5215));
            (T5 = replayContext.mul(T12, (replayContext.sub(replayContext.add((pParam)->BSIM4aigsd, replayContext.mul(T3, vgs_eff, 5216), 5217), replayContext.mul(replayContext.mul(T4, vgs_eff, 5218), vgs_eff, 5219), 5220)), 5221));
            if (replayContext.compare(Comparison::greater, T5, replayContext.literal(0x1.1000000000000p+5), 5222)) {
              (T6 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT6_dVg = replayContext.literal(0x0.0p+0));
            } else             if (replayContext.compare(Comparison::less, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5223), 5224)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT6_dVg = replayContext.literal(0x0.0p+0));
            } else {
              (T6 = replayContext.exp(T5, 5225));
              (dT6_dVg = replayContext.mul(replayContext.mul(replayContext.mul(T6, T12, 5226), (replayContext.sub(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5227), vgs_eff, 5228), 5229)), 5230), dvgs_eff_dvg, 5231));
            }
            (Igs = replayContext.mul(replayContext.mul(T11, T2, 5232), T6, 5233));
            (dIgs_dVg = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVg, 5234), replayContext.mul(T6, dT2_dVg, 5235), 5236)), 5237));
            (dIgs_dVs = replayContext.sub(replayContext.literal(0), dIgs_dVg, 5238));
            (T0 = replayContext.sub(vgd, (replayContext.add((pParam)->BSIM4vfbsd, (pParam)->BSIM4vfbsdoff, 5239)), 5240));
            (vgd_eff = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 5241), replayContext.literal(0x1.a36e2eb1c432dp-14), 5242), 5243));
            (dvgd_eff_dvg = replayContext.div(T0, vgd_eff, 5244));
            (T2 = replayContext.mul(vgd, vgd_eff, 5245));
            (dT2_dVg = replayContext.add(replayContext.mul(vgd, dvgd_eff_dvg, 5246), vgd_eff, 5247));
            (T5 = replayContext.mul(T12, (replayContext.sub(replayContext.add((pParam)->BSIM4aigsd, replayContext.mul(T3, vgd_eff, 5248), 5249), replayContext.mul(replayContext.mul(T4, vgd_eff, 5250), vgd_eff, 5251), 5252)), 5253));
            if (replayContext.compare(Comparison::greater, T5, replayContext.literal(0x1.1000000000000p+5), 5254)) {
              (T6 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT6_dVg = replayContext.literal(0x0.0p+0));
            } else             if (replayContext.compare(Comparison::less, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5255), 5256)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT6_dVg = replayContext.literal(0x0.0p+0));
            } else {
              (T6 = replayContext.exp(T5, 5257));
              (dT6_dVg = replayContext.mul(replayContext.mul(replayContext.mul(T6, T12, 5258), (replayContext.sub(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5259), vgd_eff, 5260), 5261)), 5262), dvgd_eff_dvg, 5263));
            }
            (Igd = replayContext.mul(replayContext.mul(T11, T2, 5264), T6, 5265));
            (dIgd_dVg = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVg, 5266), replayContext.mul(T6, dT2_dVg, 5267), 5268)), 5269));
            (dIgd_dVd = replayContext.sub(replayContext.literal(0), dIgd_dVg, 5270));
            ((here)->BSIM4Igs = Igs);
            ((here)->BSIM4gIgsg = dIgs_dVg);
            ((here)->BSIM4gIgss = dIgs_dVs);
            ((here)->BSIM4Igd = Igd);
            ((here)->BSIM4gIgdg = dIgd_dVg);
            ((here)->BSIM4gIgdd = dIgd_dVd);
          } else {
            ((here)->BSIM4Igcs = ((here)->BSIM4gIgcsg = ((here)->BSIM4gIgcsd = ((here)->BSIM4gIgcsb = replayContext.literal(0x0.0p+0)))));
            ((here)->BSIM4Igcd = ((here)->BSIM4gIgcdg = ((here)->BSIM4gIgcdd = ((here)->BSIM4gIgcdb = replayContext.literal(0x0.0p+0)))));
            ((here)->BSIM4Igs = ((here)->BSIM4gIgsg = ((here)->BSIM4gIgss = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4Igd = ((here)->BSIM4gIgdg = ((here)->BSIM4gIgdd = replayContext.literal(0x0.0p+0))));
          }
          if ((model)->BSIM4igbMod) {
            (T0 = replayContext.mul(tmp, (pParam)->BSIM4nigbacc, 5271));
            (T1 = replayContext.add(replayContext.add(replayContext.sub(replayContext.literal(0), Vgs_eff, 5272), Vbseff, 5273), Vfb, 5274));
            (VxNVt = replayContext.div(T1, T0, 5275));
            if (replayContext.compare(Comparison::greater, VxNVt, replayContext.literal(0x1.1000000000000p+5), 5276)) {
              (Vaux = T1);
              (dVaux_dVg = replayContext.sub(replayContext.literal(0), dVgs_eff_dVg, 5277));
              (dVaux_dVb = replayContext.literal(0x1.0000000000000p+0));
            } else             if (replayContext.compare(Comparison::less, VxNVt, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5278), 5279)) {
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.literal(0x1.ee001eeac3af4p-50), 5280), 5281), 5282));
              (dVaux_dVg = (dVaux_dVb = replayContext.literal(0x0.0p+0)));
            } else {
              (ExpVxNVt = replayContext.exp(VxNVt, 5283));
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5284), 5285), 5286));
              (dVaux_dVb = replayContext.div(ExpVxNVt, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5287)), 5288));
              (dVaux_dVg = replayContext.mul(replayContext.sub(replayContext.literal(0), dVaux_dVb, 5289), dVgs_eff_dVg, 5290));
            }
            (T2 = replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5291)), Vaux, 5292));
            (dT2_dVg = replayContext.add(replayContext.mul(dVgs_eff_dVg, Vaux, 5293), replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5294)), dVaux_dVg, 5295), 5296));
            (dT2_dVb = replayContext.add(replayContext.sub(replayContext.literal(0), Vaux, 5297), replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5298)), dVaux_dVb, 5299), 5300));
            (T11 = replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0af30bb3d557fp-21), (pParam)->BSIM4weff, 5301), (pParam)->BSIM4leff, 5302), (pParam)->BSIM4ToxRatio, 5303));
            (T12 = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.5b3aabf680000p+39), 5304), (model)->BSIM4toxe, 5305));
            (T3 = replayContext.sub(replayContext.mul((pParam)->BSIM4aigbacc, (pParam)->BSIM4cigbacc, 5306), (pParam)->BSIM4bigbacc, 5307));
            (T4 = replayContext.mul((pParam)->BSIM4bigbacc, (pParam)->BSIM4cigbacc, 5308));
            (T5 = replayContext.mul(T12, (replayContext.sub(replayContext.add((pParam)->BSIM4aigbacc, replayContext.mul(T3, Voxacc, 5309), 5310), replayContext.mul(replayContext.mul(T4, Voxacc, 5311), Voxacc, 5312), 5313)), 5314));
            if (replayContext.compare(Comparison::greater, T5, replayContext.literal(0x1.1000000000000p+5), 5315)) {
              (T6 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT6_dVg = (dT6_dVb = replayContext.literal(0x0.0p+0)));
            } else             if (replayContext.compare(Comparison::less, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5316), 5317)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT6_dVg = (dT6_dVb = replayContext.literal(0x0.0p+0)));
            } else {
              (T6 = replayContext.exp(T5, 5318));
              (dT6_dVg = replayContext.mul(replayContext.mul(T6, T12, 5319), (replayContext.sub(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5320), Voxacc, 5321), 5322)), 5323));
              (dT6_dVb = replayContext.mul(dT6_dVg, dVoxacc_dVb, 5324));
              (dT6_dVg = replayContext.mul(dT6_dVg, dVoxacc_dVg, 5325));
            }
            (Igbacc = replayContext.mul(replayContext.mul(T11, T2, 5326), T6, 5327));
            (dIgbacc_dVg = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVg, 5328), replayContext.mul(T6, dT2_dVg, 5329), 5330)), 5331));
            (dIgbacc_dVb = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVb, 5332), replayContext.mul(T6, dT2_dVb, 5333), 5334)), 5335));
            (T0 = replayContext.mul(tmp, (pParam)->BSIM4nigbinv, 5336));
            (T1 = replayContext.sub(Voxdepinv, (pParam)->BSIM4eigbinv, 5337));
            (VxNVt = replayContext.div(T1, T0, 5338));
            if (replayContext.compare(Comparison::greater, VxNVt, replayContext.literal(0x1.1000000000000p+5), 5339)) {
              (Vaux = T1);
              (dVaux_dVg = dVoxdepinv_dVg);
              (dVaux_dVd = dVoxdepinv_dVd);
              (dVaux_dVb = dVoxdepinv_dVb);
            } else             if (replayContext.compare(Comparison::less, VxNVt, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5340), 5341)) {
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.literal(0x1.ee001eeac3af4p-50), 5342), 5343), 5344));
              (dVaux_dVg = (dVaux_dVd = (dVaux_dVb = replayContext.literal(0x0.0p+0))));
            } else {
              (ExpVxNVt = replayContext.exp(VxNVt, 5345));
              (Vaux = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5346), 5347), 5348));
              (dVaux_dVg = replayContext.div(ExpVxNVt, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVxNVt, 5349)), 5350));
              (dVaux_dVd = replayContext.mul(dVaux_dVg, dVoxdepinv_dVd, 5351));
              (dVaux_dVb = replayContext.mul(dVaux_dVg, dVoxdepinv_dVb, 5352));
              (dVaux_dVg = replayContext.mul(dVaux_dVg, dVoxdepinv_dVg, 5353));
            }
            (T2 = replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5354)), Vaux, 5355));
            (dT2_dVg = replayContext.add(replayContext.mul(dVgs_eff_dVg, Vaux, 5356), replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5357)), dVaux_dVg, 5358), 5359));
            (dT2_dVd = replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5360)), dVaux_dVd, 5361));
            (dT2_dVb = replayContext.add(replayContext.sub(replayContext.literal(0), Vaux, 5362), replayContext.mul((replayContext.sub(Vgs_eff, Vbseff, 5363)), dVaux_dVb, 5364), 5365));
            (T11 = replayContext.mul(T11, replayContext.literal(0x1.831f8a0902de0p-1), 5366));
            (T12 = replayContext.mul(T12, replayContext.literal(0x1.5136a400fba88p+0), 5367));
            (T3 = replayContext.sub(replayContext.mul((pParam)->BSIM4aigbinv, (pParam)->BSIM4cigbinv, 5368), (pParam)->BSIM4bigbinv, 5369));
            (T4 = replayContext.mul((pParam)->BSIM4bigbinv, (pParam)->BSIM4cigbinv, 5370));
            (T5 = replayContext.mul(T12, (replayContext.sub(replayContext.add((pParam)->BSIM4aigbinv, replayContext.mul(T3, Voxdepinv, 5371), 5372), replayContext.mul(replayContext.mul(T4, Voxdepinv, 5373), Voxdepinv, 5374), 5375)), 5376));
            if (replayContext.compare(Comparison::greater, T5, replayContext.literal(0x1.1000000000000p+5), 5377)) {
              (T6 = replayContext.literal(0x1.0953e2f36c500p+49));
              (dT6_dVg = (dT6_dVd = (dT6_dVb = replayContext.literal(0x0.0p+0))));
            } else             if (replayContext.compare(Comparison::less, T5, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5378), 5379)) {
              (T6 = replayContext.literal(0x1.ee001eeac3af4p-50));
              (dT6_dVg = (dT6_dVd = (dT6_dVb = replayContext.literal(0x0.0p+0))));
            } else {
              (T6 = replayContext.exp(T5, 5380));
              (dT6_dVg = replayContext.mul(replayContext.mul(T6, T12, 5381), (replayContext.sub(T3, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5382), Voxdepinv, 5383), 5384)), 5385));
              (dT6_dVd = replayContext.mul(dT6_dVg, dVoxdepinv_dVd, 5386));
              (dT6_dVb = replayContext.mul(dT6_dVg, dVoxdepinv_dVb, 5387));
              (dT6_dVg = replayContext.mul(dT6_dVg, dVoxdepinv_dVg, 5388));
            }
            (Igbinv = replayContext.mul(replayContext.mul(T11, T2, 5389), T6, 5390));
            (dIgbinv_dVg = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVg, 5391), replayContext.mul(T6, dT2_dVg, 5392), 5393)), 5394));
            (dIgbinv_dVd = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVd, 5395), replayContext.mul(T6, dT2_dVd, 5396), 5397)), 5398));
            (dIgbinv_dVb = replayContext.mul(T11, (replayContext.add(replayContext.mul(T2, dT6_dVb, 5399), replayContext.mul(T6, dT2_dVb, 5400), 5401)), 5402));
            ((here)->BSIM4Igb = replayContext.add(Igbinv, Igbacc, 5403));
            ((here)->BSIM4gIgbg = replayContext.add(dIgbinv_dVg, dIgbacc_dVg, 5404));
            ((here)->BSIM4gIgbd = dIgbinv_dVd);
            ((here)->BSIM4gIgbb = replayContext.mul((replayContext.add(dIgbinv_dVb, dIgbacc_dVb, 5405)), dVbseff_dVb, 5406));
          } else {
            ((here)->BSIM4Igb = ((here)->BSIM4gIgbg = ((here)->BSIM4gIgbd = ((here)->BSIM4gIgbs = ((here)->BSIM4gIgbb = replayContext.literal(0x0.0p+0))))));
          }
          if (replayContext.compare(Comparison::notEqual, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 5407)) {
            (cdrain = replayContext.mul(cdrain, (here)->BSIM4nf, 5408));
            ((here)->BSIM4gds = replayContext.mul((here)->BSIM4gds, (here)->BSIM4nf, 5409));
            ((here)->BSIM4gm = replayContext.mul((here)->BSIM4gm, (here)->BSIM4nf, 5410));
            ((here)->BSIM4gmbs = replayContext.mul((here)->BSIM4gmbs, (here)->BSIM4nf, 5411));
            ((here)->BSIM4IdovVds = replayContext.mul((here)->BSIM4IdovVds, (here)->BSIM4nf, 5412));
            ((here)->BSIM4gbbs = replayContext.mul((here)->BSIM4gbbs, (here)->BSIM4nf, 5413));
            ((here)->BSIM4gbgs = replayContext.mul((here)->BSIM4gbgs, (here)->BSIM4nf, 5414));
            ((here)->BSIM4gbds = replayContext.mul((here)->BSIM4gbds, (here)->BSIM4nf, 5415));
            ((here)->BSIM4csub = replayContext.mul((here)->BSIM4csub, (here)->BSIM4nf, 5416));
            ((here)->BSIM4Igidl = replayContext.mul((here)->BSIM4Igidl, (here)->BSIM4nf, 5417));
            ((here)->BSIM4ggidld = replayContext.mul((here)->BSIM4ggidld, (here)->BSIM4nf, 5418));
            ((here)->BSIM4ggidlg = replayContext.mul((here)->BSIM4ggidlg, (here)->BSIM4nf, 5419));
            ((here)->BSIM4ggidlb = replayContext.mul((here)->BSIM4ggidlb, (here)->BSIM4nf, 5420));
            ((here)->BSIM4Igisl = replayContext.mul((here)->BSIM4Igisl, (here)->BSIM4nf, 5421));
            ((here)->BSIM4ggisls = replayContext.mul((here)->BSIM4ggisls, (here)->BSIM4nf, 5422));
            ((here)->BSIM4ggislg = replayContext.mul((here)->BSIM4ggislg, (here)->BSIM4nf, 5423));
            ((here)->BSIM4ggislb = replayContext.mul((here)->BSIM4ggislb, (here)->BSIM4nf, 5424));
            ((here)->BSIM4Igcs = replayContext.mul((here)->BSIM4Igcs, (here)->BSIM4nf, 5425));
            ((here)->BSIM4gIgcsg = replayContext.mul((here)->BSIM4gIgcsg, (here)->BSIM4nf, 5426));
            ((here)->BSIM4gIgcsd = replayContext.mul((here)->BSIM4gIgcsd, (here)->BSIM4nf, 5427));
            ((here)->BSIM4gIgcsb = replayContext.mul((here)->BSIM4gIgcsb, (here)->BSIM4nf, 5428));
            ((here)->BSIM4Igcd = replayContext.mul((here)->BSIM4Igcd, (here)->BSIM4nf, 5429));
            ((here)->BSIM4gIgcdg = replayContext.mul((here)->BSIM4gIgcdg, (here)->BSIM4nf, 5430));
            ((here)->BSIM4gIgcdd = replayContext.mul((here)->BSIM4gIgcdd, (here)->BSIM4nf, 5431));
            ((here)->BSIM4gIgcdb = replayContext.mul((here)->BSIM4gIgcdb, (here)->BSIM4nf, 5432));
            ((here)->BSIM4Igs = replayContext.mul((here)->BSIM4Igs, (here)->BSIM4nf, 5433));
            ((here)->BSIM4gIgsg = replayContext.mul((here)->BSIM4gIgsg, (here)->BSIM4nf, 5434));
            ((here)->BSIM4gIgss = replayContext.mul((here)->BSIM4gIgss, (here)->BSIM4nf, 5435));
            ((here)->BSIM4Igd = replayContext.mul((here)->BSIM4Igd, (here)->BSIM4nf, 5436));
            ((here)->BSIM4gIgdg = replayContext.mul((here)->BSIM4gIgdg, (here)->BSIM4nf, 5437));
            ((here)->BSIM4gIgdd = replayContext.mul((here)->BSIM4gIgdd, (here)->BSIM4nf, 5438));
            ((here)->BSIM4Igb = replayContext.mul((here)->BSIM4Igb, (here)->BSIM4nf, 5439));
            ((here)->BSIM4gIgbg = replayContext.mul((here)->BSIM4gIgbg, (here)->BSIM4nf, 5440));
            ((here)->BSIM4gIgbd = replayContext.mul((here)->BSIM4gIgbd, (here)->BSIM4nf, 5441));
            ((here)->BSIM4gIgbb = replayContext.mul((here)->BSIM4gIgbb, (here)->BSIM4nf, 5442));
          }
          ((here)->BSIM4ggidls = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4ggidld, (here)->BSIM4ggidlg, 5443), (here)->BSIM4ggidlb, 5444)), 5445));
          ((here)->BSIM4ggisld = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4ggisls, (here)->BSIM4ggislg, 5446), (here)->BSIM4ggislb, 5447)), 5448));
          ((here)->BSIM4gIgbs = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4gIgbg, (here)->BSIM4gIgbd, 5449), (here)->BSIM4gIgbb, 5450)), 5451));
          ((here)->BSIM4gIgcss = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4gIgcsg, (here)->BSIM4gIgcsd, 5452), (here)->BSIM4gIgcsb, 5453)), 5454));
          ((here)->BSIM4gIgcds = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4gIgcdg, (here)->BSIM4gIgcdd, 5455), (here)->BSIM4gIgcdb, 5456)), 5457));
          ((here)->BSIM4cd = cdrain);
          if (((model)->BSIM4tnoiMod == 0)) {
            (Abulk = replayContext.mul(Abulk0, (pParam)->BSIM4abulkCVfactor, 5458));
            (Vdsat = replayContext.div(Vgsteff, Abulk, 5459));
            (T0 = replayContext.sub(replayContext.sub(Vdsat, Vds, 5460), replayContext.literal(0x1.47ae147ae147bp-6), 5461));
            (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 5462), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 5463), Vdsat, 5464), 5465), 5466));
            if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.literal(0x0.0p+0), 5467))             (Vdseff = replayContext.sub(Vdsat, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 5468)), 5469), 5470)); else {
              (T3 = replayContext.div((replayContext.add(replayContext.literal(0x1.47ae147ae147bp-6), replayContext.literal(0x1.47ae147ae147bp-6), 5471)), (replayContext.sub(T1, T0, 5472)), 5473));
              (T4 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T3, 5474));
              (T5 = replayContext.div(replayContext.mul(Vdsat, T3, 5475), (replayContext.sub(T1, T0, 5476)), 5477));
              (Vdseff = replayContext.mul(Vdsat, T4, 5478));
            }
            if (replayContext.compare(Comparison::equal, Vds, replayContext.literal(0x0.0p+0), 5479))             (Vdseff = replayContext.literal(0x0.0p+0));
            (T0 = replayContext.mul(Abulk, Vdseff, 5480));
            (T1 = replayContext.mul(replayContext.literal(0x1.8000000000000p+3), (replayContext.add(replayContext.sub(Vgsteff, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 5481), 5482), replayContext.literal(0x1.79ca10c924223p-67), 5483)), 5484));
            (T2 = replayContext.div(Vdseff, T1, 5485));
            (T3 = replayContext.mul(T0, T2, 5486));
            ((here)->BSIM4qinv = replayContext.mul(replayContext.mul(replayContext.mul(replayContext.mul(Coxeff, (pParam)->BSIM4weffCV, 5487), (here)->BSIM4nf, 5488), (pParam)->BSIM4leffCV, 5489), (replayContext.add(replayContext.sub(Vgsteff, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 5490), 5491), replayContext.mul(Abulk, T3, 5492), 5493)), 5494));
          }
          if (((replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.scalar(0), 5495)) || ((!ChargeComputationNeeded)))) {
            (qgate = (qdrn = (qsrc = (qbulk = replayContext.literal(0x0.0p+0)))));
            ((here)->BSIM4cggb = ((here)->BSIM4cgsb = ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4cdgb = ((here)->BSIM4cdsb = ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4cbgb = ((here)->BSIM4cbsb = ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4csgb = ((here)->BSIM4cssb = ((here)->BSIM4csdb = replayContext.literal(0x0.0p+0))));
            ((here)->BSIM4cgbb = ((here)->BSIM4csbb = ((here)->BSIM4cdbb = ((here)->BSIM4cbbb = replayContext.literal(0x0.0p+0)))));
            ((here)->BSIM4cqdb = ((here)->BSIM4cqsb = ((here)->BSIM4cqgb = ((here)->BSIM4cqbb = replayContext.literal(0x0.0p+0)))));
            ((here)->BSIM4gtau = replayContext.literal(0x0.0p+0));
            goto finished;
          } else           if (((model)->BSIM4capMod == 0)) {
            Scalar cvBodyChain = dVbseff_dVb;
            if (replayContext.compare(Comparison::less, Vbseff, replayContext.literal(0x0.0p+0), 5496)) {
              (Vbseff = Vbs);
              (dVbseff_dVb = replayContext.literal(0x1.0000000000000p+0));
            } else {
              (Vbseff = replayContext.sub((pParam)->BSIM4phi, Phis, 5497));
              (dVbseff_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), dPhis_dVb, 5498), cvBodyChain, 5499));
            }
            (Vfb = (pParam)->BSIM4vfbcv);
            (Vth = replayContext.add(replayContext.add(Vfb, (pParam)->BSIM4phi, 5500), replayContext.mul((pParam)->BSIM4k1ox, sqrtPhis, 5501), 5502));
            (Vgst = replayContext.sub(Vgs_eff, Vth, 5503));
            (dVth_dVb = replayContext.mul(replayContext.mul((pParam)->BSIM4k1ox, dsqrtPhis_dVb, 5504), cvBodyChain, 5505));
            (dVgst_dVb = replayContext.sub(replayContext.literal(0), dVth_dVb, 5506));
            (dVgst_dVg = dVgs_eff_dVg);
            (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 5507), (pParam)->BSIM4leffCV, 5508), (here)->BSIM4nf, 5509));
            (Arg1 = replayContext.sub(replayContext.sub(Vgs_eff, Vbseff, 5510), Vfb, 5511));
            if (replayContext.compare(Comparison::lessEqual, Arg1, replayContext.literal(0x0.0p+0), 5512)) {
              (qgate = replayContext.mul(CoxWL, Arg1, 5513));
              (qbulk = replayContext.sub(replayContext.literal(0), qgate, 5514));
              (qdrn = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cggb = replayContext.mul(CoxWL, dVgs_eff_dVg, 5515));
              ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cgsb = replayContext.mul(CoxWL, (replayContext.sub(dVbseff_dVb, dVgs_eff_dVg, 5516)), 5517));
              ((here)->BSIM4cdgb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cdsb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cbgb = replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWL, 5518), dVgs_eff_dVg, 5519));
              ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (here)->BSIM4cgsb, 5520));
            } else             if (replayContext.compare(Comparison::lessEqual, Vgst, replayContext.literal(0x0.0p+0), 5521)) {
              (T1 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1ox, 5522));
              (T2 = replayContext.sqrt(replayContext.add(replayContext.mul(T1, T1, 5523), Arg1, 5524), 5525));
              (qgate = replayContext.mul(replayContext.mul(CoxWL, (pParam)->BSIM4k1ox, 5526), (replayContext.sub(T2, T1, 5527)), 5528));
              (qbulk = replayContext.sub(replayContext.literal(0), qgate, 5529));
              (qdrn = replayContext.literal(0x0.0p+0));
              (T0 = replayContext.div(replayContext.mul(CoxWL, T1, 5530), T2, 5531));
              ((here)->BSIM4cggb = replayContext.mul(T0, dVgs_eff_dVg, 5532));
              ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cgsb = replayContext.mul(T0, (replayContext.sub(dVbseff_dVb, dVgs_eff_dVg, 5533)), 5534));
              ((here)->BSIM4cdgb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cdsb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (here)->BSIM4cggb, 5535));
              ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0));
              ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (here)->BSIM4cgsb, 5536));
            } else {
              (One_Third_CoxWL = replayContext.div(CoxWL, replayContext.literal(0x1.8000000000000p+1), 5537));
              (Two_Third_CoxWL = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), One_Third_CoxWL, 5538));
              (AbulkCV = replayContext.mul(Abulk0, (pParam)->BSIM4abulkCVfactor, 5539));
              (dAbulkCV_dVb = replayContext.mul(replayContext.mul((pParam)->BSIM4abulkCVfactor, dAbulk0_dVb, 5540), cvBodyChain, 5541));
              (Vdsat = replayContext.div(Vgst, AbulkCV, 5542));
              (dVdsat_dVg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), AbulkCV, 5543));
              (dVdsat_dVb = replayContext.div(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.mul(Vdsat, dAbulkCV_dVb, 5544), dVth_dVb, 5545)), 5546), AbulkCV, 5547));
              if (replayContext.compare(Comparison::greater, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 5548)) {
                if (replayContext.compare(Comparison::lessEqual, Vdsat, Vds, 5549)) {
                  (T1 = replayContext.div(Vdsat, replayContext.literal(0x1.8000000000000p+1), 5550));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5551), (pParam)->BSIM4phi, 5552), T1, 5553)), 5554));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), Two_Third_CoxWL, 5555), Vgst, 5556));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.add(qgate, T2, 5557)), 5558));
                  (qdrn = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(One_Third_CoxWL, (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), dVdsat_dVg, 5559)), 5560), dVgs_eff_dVg, 5561));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), One_Third_CoxWL, 5562), dVdsat_dVb, 5563));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cggb, T2, 5564)), 5565));
                  ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cdgb = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cdsb = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.sub((here)->BSIM4cggb, replayContext.mul(Two_Third_CoxWL, dVgs_eff_dVg, 5566), 5567)), 5568));
                  (T3 = replayContext.sub(replayContext.literal(0), (replayContext.add(T2, replayContext.mul(Two_Third_CoxWL, dVth_dVb, 5569), 5570)), 5571));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cbgb, T3, 5572)), 5573));
                  ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0));
                } else {
                  (Alphaz = replayContext.div(Vgst, Vdsat, 5574));
                  (T1 = replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vdsat, 5575), Vds, 5576));
                  (T2 = replayContext.div(Vds, (replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 5577)), 5578));
                  (T3 = replayContext.mul(T2, Vds, 5579));
                  (T9 = replayContext.mul(replayContext.literal(0x1.0000000000000p-2), CoxWL, 5580));
                  (T4 = replayContext.mul(T9, Alphaz, 5581));
                  (T7 = replayContext.sub(replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vds, 5582), T1, 5583), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T3, 5584), 5585));
                  (T8 = replayContext.sub(replayContext.sub(T3, T1, 5586), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vds, 5587), 5588));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5589), (pParam)->BSIM4phi, 5590), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(Vds, T3, 5591)), 5592), 5593)), 5594));
                  (T10 = replayContext.mul(T4, T8, 5595));
                  (qdrn = replayContext.mul(T4, T7, 5596));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qdrn, 5597), T10, 5598)), 5599));
                  (T5 = replayContext.div(T3, T1, 5600));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(CoxWL, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T5, dVdsat_dVg, 5601), 5602)), 5603), dVgs_eff_dVg, 5604));
                  (T11 = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWL, 5605), T5, 5606), dVdsat_dVb, 5607));
                  ((here)->BSIM4cgdb = replayContext.mul(CoxWL, (replayContext.add(replayContext.sub(T2, replayContext.literal(0x1.0000000000000p-1), 5608), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T5, 5609), 5610)), 5611));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, T11, 5612), (here)->BSIM4cgdb, 5613)), 5614));
                  (T6 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vdsat, 5615));
                  (dAlphaz_dVg = replayContext.mul(T6, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Alphaz, dVdsat_dVg, 5616), 5617)), 5618));
                  (dAlphaz_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T6, 5619), (replayContext.add(dVth_dVb, replayContext.mul(Alphaz, dVdsat_dVb, 5620), 5621)), 5622));
                  (T7 = replayContext.mul(T9, T7, 5623));
                  (T8 = replayContext.mul(T9, T8, 5624));
                  (T9 = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5625), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T5, 5626), 5627)), 5628));
                  ((here)->BSIM4cdgb = replayContext.mul((replayContext.sub(replayContext.mul(T7, dAlphaz_dVg, 5629), replayContext.mul(T9, dVdsat_dVg, 5630), 5631)), dVgs_eff_dVg, 5632));
                  (T12 = replayContext.sub(replayContext.mul(T7, dAlphaz_dVb, 5633), replayContext.mul(T9, dVdsat_dVb, 5634), 5635));
                  ((here)->BSIM4cddb = replayContext.mul(T4, (replayContext.sub(replayContext.sub(replayContext.literal(0x1.8000000000000p+1), replayContext.mul(replayContext.literal(0x1.8000000000000p+2), T2, 5636), 5637), replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T5, 5638), 5639)), 5640));
                  ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cdgb, T12, 5641), (here)->BSIM4cddb, 5642)), 5643));
                  (T9 = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T4, 5644), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), T5, 5645)), 5646));
                  (T10 = replayContext.mul((replayContext.sub(replayContext.mul(T8, dAlphaz_dVg, 5647), replayContext.mul(T9, dVdsat_dVg, 5648), 5649)), dVgs_eff_dVg, 5650));
                  (T11 = replayContext.sub(replayContext.mul(T8, dAlphaz_dVb, 5651), replayContext.mul(T9, dVdsat_dVb, 5652), 5653));
                  (T12 = replayContext.mul(T4, (replayContext.sub(replayContext.add(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T2, 5654), T5, 5655), replayContext.literal(0x1.0000000000000p+0), 5656)), 5657));
                  (T0 = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(T10, T11, 5658), T12, 5659)), 5660));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cdgb, 5661), T10, 5662)), 5663));
                  ((here)->BSIM4cbdb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cddb, 5664), T12, 5665)), 5666));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cdsb, 5667), T0, 5668)), 5669));
                }
              } else               if (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 5670)) {
                if (replayContext.compare(Comparison::greaterEqual, Vds, Vdsat, 5671)) {
                  (T1 = replayContext.div(Vdsat, replayContext.literal(0x1.8000000000000p+1), 5672));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5673), (pParam)->BSIM4phi, 5674), T1, 5675)), 5676));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), Two_Third_CoxWL, 5677), Vgst, 5678));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.add(qgate, T2, 5679)), 5680));
                  (qdrn = replayContext.mul(replayContext.literal(0x1.999999999999ap-2), T2, 5681));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(One_Third_CoxWL, (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), dVdsat_dVg, 5682)), 5683), dVgs_eff_dVg, 5684));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), One_Third_CoxWL, 5685), dVdsat_dVb, 5686));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cggb, T2, 5687)), 5688));
                  ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0));
                  (T3 = replayContext.mul(replayContext.literal(0x1.999999999999ap-2), Two_Third_CoxWL, 5689));
                  ((here)->BSIM4cdgb = replayContext.mul(replayContext.sub(replayContext.literal(0), T3, 5690), dVgs_eff_dVg, 5691));
                  ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0));
                  (T4 = replayContext.mul(T3, dVth_dVb, 5692));
                  ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(T4, (here)->BSIM4cdgb, 5693)), 5694));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.sub((here)->BSIM4cggb, replayContext.mul(Two_Third_CoxWL, dVgs_eff_dVg, 5695), 5696)), 5697));
                  (T3 = replayContext.sub(replayContext.literal(0), (replayContext.add(T2, replayContext.mul(Two_Third_CoxWL, dVth_dVb, 5698), 5699)), 5700));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cbgb, T3, 5701)), 5702));
                  ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0));
                } else {
                  (Alphaz = replayContext.div(Vgst, Vdsat, 5703));
                  (T1 = replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vdsat, 5704), Vds, 5705));
                  (T2 = replayContext.div(Vds, (replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 5706)), 5707));
                  (T3 = replayContext.mul(T2, Vds, 5708));
                  (T9 = replayContext.mul(replayContext.literal(0x1.0000000000000p-2), CoxWL, 5709));
                  (T4 = replayContext.mul(T9, Alphaz, 5710));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5711), (pParam)->BSIM4phi, 5712), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(Vds, T3, 5713)), 5714), 5715)), 5716));
                  (T5 = replayContext.div(T3, T1, 5717));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(CoxWL, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T5, dVdsat_dVg, 5718), 5719)), 5720), dVgs_eff_dVg, 5721));
                  (tmp = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWL, 5722), T5, 5723), dVdsat_dVb, 5724));
                  ((here)->BSIM4cgdb = replayContext.mul(CoxWL, (replayContext.add(replayContext.sub(T2, replayContext.literal(0x1.0000000000000p-1), 5725), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T5, 5726), 5727)), 5728));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cgdb, 5729), tmp, 5730)), 5731));
                  (T6 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vdsat, 5732));
                  (dAlphaz_dVg = replayContext.mul(T6, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Alphaz, dVdsat_dVg, 5733), 5734)), 5735));
                  (dAlphaz_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T6, 5736), (replayContext.add(dVth_dVb, replayContext.mul(Alphaz, dVdsat_dVb, 5737), 5738)), 5739));
                  (T6 = replayContext.add(replayContext.sub(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+3), Vdsat, 5740), Vdsat, 5741), replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), Vdsat, 5742), Vds, 5743), 5744), replayContext.mul(replayContext.mul(replayContext.literal(0x1.3333333333333p+0), Vds, 5745), Vds, 5746), 5747));
                  (T8 = replayContext.div(T2, T1, 5748));
                  (T7 = replayContext.sub(replayContext.sub(Vds, T1, 5749), replayContext.mul(T8, T6, 5750), 5751));
                  (qdrn = replayContext.mul(T4, T7, 5752));
                  (T7 = replayContext.mul(T7, T9, 5753));
                  (tmp = replayContext.div(T8, T1, 5754));
                  (tmp1 = replayContext.mul(T4, (replayContext.add(replayContext.sub(replayContext.literal(0x1.0000000000000p+1), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), tmp, 5755), T6, 5756), 5757), replayContext.mul(T8, (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+4), Vdsat, 5758), replayContext.mul(replayContext.literal(0x1.8000000000000p+2), Vds, 5759), 5760)), 5761), 5762)), 5763));
                  ((here)->BSIM4cdgb = replayContext.mul((replayContext.sub(replayContext.mul(T7, dAlphaz_dVg, 5764), replayContext.mul(tmp1, dVdsat_dVg, 5765), 5766)), dVgs_eff_dVg, 5767));
                  (T10 = replayContext.sub(replayContext.mul(T7, dAlphaz_dVb, 5768), replayContext.mul(tmp1, dVdsat_dVb, 5769), 5770));
                  ((here)->BSIM4cddb = replayContext.mul(T4, (replayContext.add(replayContext.sub(replayContext.literal(0x1.0000000000000p+1), replayContext.mul((replayContext.add(replayContext.div(replayContext.literal(0x1.0000000000000p+0), (replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 5771), T1, 5772)), 5773), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), tmp, 5774), 5775)), T6, 5776), 5777), replayContext.mul(T8, (replayContext.sub(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), Vdsat, 5778), replayContext.mul(replayContext.literal(0x1.3333333333333p+1), Vds, 5779), 5780)), 5781), 5782)), 5783));
                  ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cdgb, T10, 5784), (here)->BSIM4cddb, 5785)), 5786));
                  (T7 = replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (replayContext.add(T1, T3, 5787)), 5788));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.sub(qgate, replayContext.mul(T4, T7, 5789), 5790)), 5791));
                  (T7 = replayContext.mul(T7, T9, 5792));
                  (T0 = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T4, 5793), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T5, 5794)), 5795));
                  (T12 = replayContext.sub(replayContext.mul((replayContext.sub(replayContext.mul(replayContext.sub(replayContext.literal(0), T7, 5796), dAlphaz_dVg, 5797), replayContext.mul(T0, dVdsat_dVg, 5798), 5799)), dVgs_eff_dVg, 5800), (here)->BSIM4cdgb, 5801));
                  (T11 = replayContext.sub(replayContext.sub(replayContext.mul(replayContext.sub(replayContext.literal(0), T7, 5802), dAlphaz_dVb, 5803), T10, 5804), replayContext.mul(T0, dVdsat_dVb, 5805), 5806));
                  (T10 = replayContext.sub(replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+2), 5807), T4, 5808), (replayContext.add(replayContext.sub(T2, replayContext.literal(0x1.0000000000000p-1), 5809), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T5, 5810), 5811)), 5812), (here)->BSIM4cddb, 5813));
                  (tmp = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(T10, T11, 5814), T12, 5815)), 5816));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cdgb, 5817), T12, 5818)), 5819));
                  ((here)->BSIM4cbdb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cddb, 5820), T10, 5821)), 5822));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cdsb, 5823), tmp, 5824)), 5825));
                }
              } else {
                if (replayContext.compare(Comparison::greaterEqual, Vds, Vdsat, 5826)) {
                  (T1 = replayContext.div(Vdsat, replayContext.literal(0x1.8000000000000p+1), 5827));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5828), (pParam)->BSIM4phi, 5829), T1, 5830)), 5831));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), Two_Third_CoxWL, 5832), Vgst, 5833));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.add(qgate, T2, 5834)), 5835));
                  (qdrn = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T2, 5836));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(One_Third_CoxWL, (replayContext.sub(replayContext.literal(0x1.8000000000000p+1), dVdsat_dVg, 5837)), 5838), dVgs_eff_dVg, 5839));
                  (T2 = replayContext.mul(replayContext.sub(replayContext.literal(0), One_Third_CoxWL, 5840), dVdsat_dVb, 5841));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cggb, T2, 5842)), 5843));
                  ((here)->BSIM4cgdb = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4cdgb = replayContext.mul(replayContext.sub(replayContext.literal(0), One_Third_CoxWL, 5844), dVgs_eff_dVg, 5845));
                  ((here)->BSIM4cddb = replayContext.literal(0x0.0p+0));
                  (T4 = replayContext.mul(One_Third_CoxWL, dVth_dVb, 5846));
                  ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(T4, (here)->BSIM4cdgb, 5847)), 5848));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.sub((here)->BSIM4cggb, replayContext.mul(Two_Third_CoxWL, dVgs_eff_dVg, 5849), 5850)), 5851));
                  (T3 = replayContext.sub(replayContext.literal(0), (replayContext.add(T2, replayContext.mul(Two_Third_CoxWL, dVth_dVb, 5852), 5853)), 5854));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cbgb, T3, 5855)), 5856));
                  ((here)->BSIM4cbdb = replayContext.literal(0x0.0p+0));
                } else {
                  (Alphaz = replayContext.div(Vgst, Vdsat, 5857));
                  (T1 = replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vdsat, 5858), Vds, 5859));
                  (T2 = replayContext.div(Vds, (replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 5860)), 5861));
                  (T3 = replayContext.mul(T2, Vds, 5862));
                  (T9 = replayContext.mul(replayContext.literal(0x1.0000000000000p-2), CoxWL, 5863));
                  (T4 = replayContext.mul(T9, Alphaz, 5864));
                  (qgate = replayContext.mul(CoxWL, (replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfb, 5865), (pParam)->BSIM4phi, 5866), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(Vds, T3, 5867)), 5868), 5869)), 5870));
                  (T5 = replayContext.div(T3, T1, 5871));
                  ((here)->BSIM4cggb = replayContext.mul(replayContext.mul(CoxWL, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(T5, dVdsat_dVg, 5872), 5873)), 5874), dVgs_eff_dVg, 5875));
                  (tmp = replayContext.mul(replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWL, 5876), T5, 5877), dVdsat_dVb, 5878));
                  ((here)->BSIM4cgdb = replayContext.mul(CoxWL, (replayContext.add(replayContext.sub(T2, replayContext.literal(0x1.0000000000000p-1), 5879), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T5, 5880), 5881)), 5882));
                  ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cgdb, 5883), tmp, 5884)), 5885));
                  (T6 = replayContext.div(replayContext.literal(0x1.0000000000000p+0), Vdsat, 5886));
                  (dAlphaz_dVg = replayContext.mul(T6, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(Alphaz, dVdsat_dVg, 5887), 5888)), 5889));
                  (dAlphaz_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T6, 5890), (replayContext.add(dVth_dVb, replayContext.mul(Alphaz, dVdsat_dVb, 5891), 5892)), 5893));
                  (T7 = replayContext.add(T1, T3, 5894));
                  (qdrn = replayContext.mul(replayContext.sub(replayContext.literal(0), T4, 5895), T7, 5896));
                  (qbulk = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qdrn, 5897), qdrn, 5898)), 5899));
                  (T7 = replayContext.mul(T7, T9, 5900));
                  (T0 = replayContext.mul(T4, (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T5, 5901), replayContext.literal(0x1.0000000000000p+1), 5902)), 5903));
                  ((here)->BSIM4cdgb = replayContext.mul((replayContext.sub(replayContext.mul(T0, dVdsat_dVg, 5904), replayContext.mul(T7, dAlphaz_dVg, 5905), 5906)), dVgs_eff_dVg, 5907));
                  (T12 = replayContext.sub(replayContext.mul(T0, dVdsat_dVb, 5908), replayContext.mul(T7, dAlphaz_dVb, 5909), 5910));
                  ((here)->BSIM4cddb = replayContext.mul(T4, (replayContext.sub(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T2, 5911), 5912), T5, 5913)), 5914));
                  ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cdgb, T12, 5915), (here)->BSIM4cddb, 5916)), 5917));
                  ((here)->BSIM4cbgb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cggb, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (here)->BSIM4cdgb, 5918), 5919)), 5920));
                  ((here)->BSIM4cbdb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cgdb, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (here)->BSIM4cddb, 5921), 5922)), 5923));
                  ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cgsb, replayContext.mul(replayContext.literal(0x1.0000000000000p+1), (here)->BSIM4cdsb, 5924), 5925)), 5926));
                }
              }
            }
          } else {
            if (replayContext.compare(Comparison::less, Vbseff, replayContext.literal(0x0.0p+0), 5927)) {
              (VbseffCV = Vbseff);
              (dVbseffCV_dVb = replayContext.literal(0x1.0000000000000p+0));
            } else {
              (VbseffCV = replayContext.sub((pParam)->BSIM4phi, Phis, 5928));
              (dVbseffCV_dVb = replayContext.sub(replayContext.literal(0), dPhis_dVb, 5929));
            }
            (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 5930), (pParam)->BSIM4leffCV, 5931), (here)->BSIM4nf, 5932));
            (noff = replayContext.mul(n, (pParam)->BSIM4noff, 5933));
            (dnoff_dVd = replayContext.mul((pParam)->BSIM4noff, dn_dVd, 5934));
            (dnoff_dVb = replayContext.mul((pParam)->BSIM4noff, dn_dVb, 5935));
            (T0 = replayContext.mul(Vtm, noff, 5936));
            (voffcv = (pParam)->BSIM4voffcv);
            (VgstNVt = replayContext.div((replayContext.sub(Vgst, voffcv, 5937)), T0, 5938));
            if (replayContext.compare(Comparison::greater, VgstNVt, replayContext.literal(0x1.1000000000000p+5), 5939)) {
              (Vgsteff = replayContext.sub(Vgst, voffcv, 5940));
              (dVgsteff_dVg = dVgs_eff_dVg);
              (dVgsteff_dVd = replayContext.sub(replayContext.literal(0), dVth_dVd, 5941));
              (dVgsteff_dVb = replayContext.sub(replayContext.literal(0), dVth_dVb, 5942));
            } else             if (replayContext.compare(Comparison::less, VgstNVt, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 5943), 5944)) {
              (Vgsteff = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.literal(0x1.ee001eeac3af4p-50), 5945), 5946), 5947));
              (dVgsteff_dVg = replayContext.literal(0x0.0p+0));
              (dVgsteff_dVd = replayContext.div(Vgsteff, noff, 5948));
              (dVgsteff_dVb = replayContext.mul(dVgsteff_dVd, dnoff_dVb, 5949));
              (dVgsteff_dVd = replayContext.mul(dVgsteff_dVd, dnoff_dVd, 5950));
            } else {
              (ExpVgst = replayContext.exp(VgstNVt, 5951));
              (Vgsteff = replayContext.mul(T0, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVgst, 5952), 5953), 5954));
              (dVgsteff_dVg = replayContext.div(ExpVgst, (replayContext.add(replayContext.literal(0x1.0000000000000p+0), ExpVgst, 5955)), 5956));
              (dVgsteff_dVd = replayContext.add(replayContext.mul(replayContext.sub(replayContext.literal(0), dVgsteff_dVg, 5957), (replayContext.add(dVth_dVd, replayContext.mul(replayContext.div((replayContext.sub(Vgst, voffcv, 5958)), noff, 5959), dnoff_dVd, 5960), 5961)), 5962), replayContext.mul(replayContext.div(Vgsteff, noff, 5963), dnoff_dVd, 5964), 5965));
              (dVgsteff_dVb = replayContext.add(replayContext.mul(replayContext.sub(replayContext.literal(0), dVgsteff_dVg, 5966), (replayContext.add(dVth_dVb, replayContext.mul(replayContext.div((replayContext.sub(Vgst, voffcv, 5967)), noff, 5968), dnoff_dVb, 5969), 5970)), 5971), replayContext.mul(replayContext.div(Vgsteff, noff, 5972), dnoff_dVb, 5973), 5974));
              (dVgsteff_dVg = replayContext.mul(dVgsteff_dVg, dVgs_eff_dVg, 5975));
            }
            if (((model)->BSIM4capMod == 1)) {
              (Vfb = (here)->BSIM4vfbzb);
              (V3 = replayContext.sub(replayContext.add(replayContext.sub(Vfb, Vgs_eff, 5976), VbseffCV, 5977), replayContext.literal(0x1.47ae147ae147bp-6), 5978));
              if (replayContext.compare(Comparison::lessEqual, Vfb, replayContext.literal(0x0.0p+0), 5979))               (T0 = replayContext.sqrt(replayContext.sub(replayContext.mul(V3, V3, 5980), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 5981), Vfb, 5982), 5983), 5984)); else               (T0 = replayContext.sqrt(replayContext.add(replayContext.mul(V3, V3, 5985), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 5986), Vfb, 5987), 5988), 5989));
              (T1 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(V3, T0, 5990), 5991)), 5992));
              (Vfbeff = replayContext.sub(Vfb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(V3, T0, 5993)), 5994), 5995));
              (dVfbeff_dVg = replayContext.mul(T1, dVgs_eff_dVg, 5996));
              (dVfbeff_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T1, 5997), dVbseffCV_dVb, 5998));
              (Qac0 = replayContext.mul(CoxWL, (replayContext.sub(Vfbeff, Vfb, 5999)), 6000));
              (dQac0_dVg = replayContext.mul(CoxWL, dVfbeff_dVg, 6001));
              (dQac0_dVb = replayContext.mul(CoxWL, dVfbeff_dVb, 6002));
              (T0 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1ox, 6003));
              (T3 = replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfbeff, 6004), VbseffCV, 6005), Vgsteff, 6006));
              if (replayContext.compare(Comparison::equal, (pParam)->BSIM4k1ox, replayContext.literal(0x0.0p+0), 6007)) {
                (T1 = replayContext.literal(0x0.0p+0));
                (T2 = replayContext.literal(0x0.0p+0));
              } else               if (replayContext.compare(Comparison::less, T3, replayContext.literal(0x0.0p+0), 6008)) {
                (T1 = replayContext.add(T0, replayContext.div(T3, (pParam)->BSIM4k1ox, 6009), 6010));
                (T2 = CoxWL);
              } else {
                (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 6011), T3, 6012), 6013));
                (T2 = replayContext.div(replayContext.mul(CoxWL, T0, 6014), T1, 6015));
              }
              (Qsub0 = replayContext.mul(replayContext.mul(CoxWL, (pParam)->BSIM4k1ox, 6016), (replayContext.sub(T1, T0, 6017)), 6018));
              (dQsub0_dVg = replayContext.mul(T2, (replayContext.sub(replayContext.sub(dVgs_eff_dVg, dVfbeff_dVg, 6019), dVgsteff_dVg, 6020)), 6021));
              (dQsub0_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 6022), dVgsteff_dVd, 6023));
              (dQsub0_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 6024), (replayContext.add(replayContext.add(dVfbeff_dVb, dVbseffCV_dVb, 6025), dVgsteff_dVb, 6026)), 6027));
              (AbulkCV = replayContext.mul(Abulk0, (pParam)->BSIM4abulkCVfactor, 6028));
              (dAbulkCV_dVb = replayContext.mul((pParam)->BSIM4abulkCVfactor, dAbulk0_dVb, 6029));
              (VdsatCV = replayContext.div(Vgsteff, AbulkCV, 6030));
              (T0 = replayContext.sub(replayContext.sub(VdsatCV, Vds, 6031), replayContext.literal(0x1.47ae147ae147bp-6), 6032));
              (dT0_dVg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), AbulkCV, 6033));
              (dT0_dVb = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), VdsatCV, 6034), dAbulkCV_dVb, 6035), AbulkCV, 6036));
              (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 6037), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 6038), VdsatCV, 6039), 6040), 6041));
              (dT1_dVg = replayContext.div((replayContext.add(replayContext.add(T0, replayContext.literal(0x1.47ae147ae147bp-6), 6042), replayContext.literal(0x1.47ae147ae147bp-6), 6043)), T1, 6044));
              (dT1_dVd = replayContext.div(replayContext.sub(replayContext.literal(0), T0, 6045), T1, 6046));
              (dT1_dVb = replayContext.mul(dT1_dVg, dT0_dVb, 6047));
              (dT1_dVg = replayContext.mul(dT1_dVg, dT0_dVg, 6048));
              if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.literal(0x0.0p+0), 6049)) {
                (VdseffCV = replayContext.sub(VdsatCV, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 6050)), 6051), 6052));
                (dVdseffCV_dVg = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(dT0_dVg, dT1_dVg, 6053)), 6054));
                (dVdseffCV_dVd = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dT1_dVd, 6055)), 6056));
                (dVdseffCV_dVb = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(dT0_dVb, dT1_dVb, 6057)), 6058));
              } else {
                (T3 = replayContext.div((replayContext.add(replayContext.literal(0x1.47ae147ae147bp-6), replayContext.literal(0x1.47ae147ae147bp-6), 6059)), (replayContext.sub(T1, T0, 6060)), 6061));
                (T4 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T3, 6062));
                (T5 = replayContext.div(replayContext.mul(VdsatCV, T3, 6063), (replayContext.sub(T1, T0, 6064)), 6065));
                (VdseffCV = replayContext.mul(VdsatCV, T4, 6066));
                (dVdseffCV_dVg = replayContext.add(replayContext.mul(dT0_dVg, T4, 6067), replayContext.mul(T5, (replayContext.sub(dT1_dVg, dT0_dVg, 6068)), 6069), 6070));
                (dVdseffCV_dVd = replayContext.mul(T5, (replayContext.add(dT1_dVd, replayContext.literal(0x1.0000000000000p+0), 6071)), 6072));
                (dVdseffCV_dVb = replayContext.add(replayContext.mul(dT0_dVb, (replayContext.sub(T4, T5, 6073)), 6074), replayContext.mul(T5, dT1_dVb, 6075), 6076));
              }
              if (replayContext.compare(Comparison::equal, Vds, replayContext.literal(0x0.0p+0), 6077)) {
                (VdseffCV = replayContext.literal(0x0.0p+0));
                (dVdseffCV_dVg = replayContext.literal(0x0.0p+0));
                (dVdseffCV_dVb = replayContext.literal(0x0.0p+0));
              }
              (T0 = replayContext.mul(AbulkCV, VdseffCV, 6078));
              (T1 = replayContext.mul(replayContext.literal(0x1.8000000000000p+3), (replayContext.add(replayContext.sub(Vgsteff, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 6079), 6080), replayContext.literal(0x1.79ca10c924223p-67), 6081)), 6082));
              (T2 = replayContext.div(VdseffCV, T1, 6083));
              (T3 = replayContext.mul(T0, T2, 6084));
              (T4 = (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T2, 6085), T2, 6086), AbulkCV, 6087), 6088)));
              (T5 = (replayContext.sub(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), T0, 6089), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), Vgsteff, 6090), T0, 6091)), 6092), (replayContext.mul(T1, T1, 6093)), 6094), replayContext.literal(0x1.0000000000000p-1), 6095)));
              (T6 = replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T2, 6096), T2, 6097), Vgsteff, 6098));
              (qgate = replayContext.mul(CoxWL, (replayContext.add(replayContext.sub(Vgsteff, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), VdseffCV, 6099), 6100), T3, 6101)), 6102));
              (Cgg1 = replayContext.mul(CoxWL, (replayContext.add(T4, replayContext.mul(T5, dVdseffCV_dVg, 6103), 6104)), 6105));
              (Cgd1 = replayContext.add(replayContext.mul(replayContext.mul(CoxWL, T5, 6106), dVdseffCV_dVd, 6107), replayContext.mul(Cgg1, dVgsteff_dVd, 6108), 6109));
              (Cgb1 = replayContext.add(replayContext.mul(CoxWL, (replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6110), replayContext.mul(T6, dAbulkCV_dVb, 6111), 6112)), 6113), replayContext.mul(Cgg1, dVgsteff_dVb, 6114), 6115));
              (Cgg1 = replayContext.mul(Cgg1, dVgsteff_dVg, 6116));
              (T7 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), AbulkCV, 6117));
              (qbulk = replayContext.mul(replayContext.mul(CoxWL, T7, 6118), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), VdseffCV, 6119), T3, 6120)), 6121));
              (T4 = replayContext.mul(replayContext.sub(replayContext.literal(0), T7, 6122), (replayContext.sub(T4, replayContext.literal(0x1.0000000000000p+0), 6123)), 6124));
              (T5 = replayContext.mul(replayContext.sub(replayContext.literal(0), T7, 6125), T5, 6126));
              (T6 = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.mul(T7, T6, 6127), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), VdseffCV, 6128), T3, 6129)), 6130)), 6131));
              (Cbg1 = replayContext.mul(CoxWL, (replayContext.add(T4, replayContext.mul(T5, dVdseffCV_dVg, 6132), 6133)), 6134));
              (Cbd1 = replayContext.add(replayContext.mul(replayContext.mul(CoxWL, T5, 6135), dVdseffCV_dVd, 6136), replayContext.mul(Cbg1, dVgsteff_dVd, 6137), 6138));
              (Cbb1 = replayContext.add(replayContext.mul(CoxWL, (replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6139), replayContext.mul(T6, dAbulkCV_dVb, 6140), 6141)), 6142), replayContext.mul(Cbg1, dVgsteff_dVb, 6143), 6144));
              (Cbg1 = replayContext.mul(Cbg1, dVgsteff_dVg, 6145));
              if (replayContext.compare(Comparison::greater, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 6146)) {
                (T1 = replayContext.add(T1, T1, 6147));
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWL, 6148), (replayContext.sub(replayContext.add(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), Vgsteff, 6149), replayContext.mul(replayContext.literal(0x1.0000000000000p-2), T0, 6150), 6151), replayContext.div(replayContext.mul(T0, T0, 6152), T1, 6153), 6154)), 6155));
                (T7 = replayContext.div((replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), Vgsteff, 6156), T0, 6157)), (replayContext.mul(T1, T1, 6158)), 6159));
                (T4 = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+4), T0, 6160), T0, 6161), (replayContext.mul(T1, T1, 6162)), 6163), 6164)), 6165));
                (T5 = replayContext.sub(replayContext.literal(0), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p-2), AbulkCV, 6166), replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), AbulkCV, 6167), T0, 6168), T7, 6169), 6170)), 6171));
                (T6 = replayContext.sub(replayContext.literal(0), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p-2), VdseffCV, 6172), replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T0, 6173), VdseffCV, 6174), T7, 6175), 6176)), 6177));
                (Csg = replayContext.mul(CoxWL, (replayContext.add(T4, replayContext.mul(T5, dVdseffCV_dVg, 6178), 6179)), 6180));
                (Csd = replayContext.add(replayContext.mul(replayContext.mul(CoxWL, T5, 6181), dVdseffCV_dVd, 6182), replayContext.mul(Csg, dVgsteff_dVd, 6183), 6184));
                (Csb = replayContext.add(replayContext.mul(CoxWL, (replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6185), replayContext.mul(T6, dAbulkCV_dVb, 6186), 6187)), 6188), replayContext.mul(Csg, dVgsteff_dVb, 6189), 6190));
                (Csg = replayContext.mul(Csg, dVgsteff_dVg, 6191));
              } else               if (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 6192)) {
                (T1 = replayContext.div(T1, replayContext.literal(0x1.8000000000000p+3), 6193));
                (T2 = replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), CoxWL, 6194), (replayContext.mul(T1, T1, 6195)), 6196));
                (T3 = replayContext.sub(replayContext.mul(Vgsteff, (replayContext.add(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6197), T0, 6198), replayContext.literal(0x1.8000000000000p+1), 6199), replayContext.mul(Vgsteff, (replayContext.sub(Vgsteff, replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T0, 6200), replayContext.literal(0x1.8000000000000p+1), 6201), 6202)), 6203), 6204)), 6205), replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6206), T0, 6207), T0, 6208), replayContext.literal(0x1.e000000000000p+3), 6209), 6210));
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 6211), T3, 6212));
                (T7 = replayContext.add(replayContext.mul(replayContext.mul(replayContext.div(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.8000000000000p+1), 6213), Vgsteff, 6214), (replayContext.sub(Vgsteff, T0, 6215)), 6216), replayContext.mul(replayContext.mul(replayContext.literal(0x1.999999999999ap-2), T0, 6217), T0, 6218), 6219));
                (T4 = replayContext.sub(replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 6220), qsrc, 6221), T1, 6222), replayContext.mul(T2, (replayContext.add(replayContext.mul(Vgsteff, (replayContext.sub(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), Vgsteff, 6223), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+3), T0, 6224), replayContext.literal(0x1.8000000000000p+1), 6225), 6226)), 6227), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6228), T0, 6229), replayContext.literal(0x1.8000000000000p+1), 6230), 6231)), 6232), 6233));
                (T5 = replayContext.mul((replayContext.add(replayContext.div(qsrc, T1, 6234), replayContext.mul(T2, T7, 6235), 6236)), AbulkCV, 6237));
                (T6 = (replayContext.add(replayContext.mul(replayContext.div(qsrc, T1, 6238), VdseffCV, 6239), replayContext.mul(replayContext.mul(T2, T7, 6240), VdseffCV, 6241), 6242)));
                (Csg = (replayContext.add(T4, replayContext.mul(T5, dVdseffCV_dVg, 6243), 6244)));
                (Csd = replayContext.add(replayContext.mul(T5, dVdseffCV_dVd, 6245), replayContext.mul(Csg, dVgsteff_dVd, 6246), 6247));
                (Csb = replayContext.add((replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6248), replayContext.mul(T6, dAbulkCV_dVb, 6249), 6250)), replayContext.mul(Csg, dVgsteff_dVb, 6251), 6252));
                (Csg = replayContext.mul(Csg, dVgsteff_dVg, 6253));
              } else {
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6254), (replayContext.add(qgate, qbulk, 6255)), 6256));
                (Csg = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6257), (replayContext.add(Cgg1, Cbg1, 6258)), 6259));
                (Csb = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6260), (replayContext.add(Cgb1, Cbb1, 6261)), 6262));
                (Csd = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6263), (replayContext.add(Cgd1, Cbd1, 6264)), 6265));
              }
              (stableChannelCharge = replayContext.add(qgate, qbulk, 6266));
              (stableChannelGate = replayContext.add(Cgg1, Cbg1, 6267));
              (stableChannelDrain = replayContext.add(Cgd1, Cbd1, 6268));
              (stableChannelBody = replayContext.mul((replayContext.add(Cgb1, Cbb1, 6269)), dVbseff_dVb, 6270));
              (stableSourceGate = Csg);
              (stableSourceDrain = Csd);
              (stableSourceBody = replayContext.mul(Csb, dVbseff_dVb, 6271));
              (qgate = replayContext.add(qgate, replayContext.add(Qac0, Qsub0, 6272), 6273));
              (qbulk = replayContext.sub(qbulk, (replayContext.add(Qac0, Qsub0, 6274)), 6275));
              (qdrn = replayContext.sub(replayContext.sub(replayContext.literal(0), stableChannelCharge, 6276), qsrc, 6277));
              (Cgg = replayContext.add(replayContext.add(dQac0_dVg, dQsub0_dVg, 6278), Cgg1, 6279));
              (Cgd = replayContext.add(dQsub0_dVd, Cgd1, 6280));
              (Cgb = replayContext.add(replayContext.add(dQac0_dVb, dQsub0_dVb, 6281), Cgb1, 6282));
              (Cbg = replayContext.sub(replayContext.sub(Cbg1, dQac0_dVg, 6283), dQsub0_dVg, 6284));
              (Cbd = replayContext.sub(Cbd1, dQsub0_dVd, 6285));
              (Cbb = replayContext.sub(replayContext.sub(Cbb1, dQac0_dVb, 6286), dQsub0_dVb, 6287));
              (Cgb = replayContext.mul(Cgb, dVbseff_dVb, 6288));
              (Cbb = replayContext.mul(Cbb, dVbseff_dVb, 6289));
              (Csb = replayContext.mul(Csb, dVbseff_dVb, 6290));
              ((here)->BSIM4cggb = Cgg);
              ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgg, Cgd, 6291), Cgb, 6292)), 6293));
              ((here)->BSIM4cgdb = Cgd);
              ((here)->BSIM4cdgb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgg, Cbg, 6294), Csg, 6295)), 6296));
              ((here)->BSIM4cdsb = (replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(Cgg, Cgd, 6297), Cgb, 6298), Cbg, 6299), Cbd, 6300), Cbb, 6301), Csg, 6302), Csd, 6303), Csb, 6304)));
              ((here)->BSIM4cddb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgd, Cbd, 6305), Csd, 6306)), 6307));
              ((here)->BSIM4cbgb = Cbg);
              ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cbg, Cbd, 6308), Cbb, 6309)), 6310));
              ((here)->BSIM4cbdb = Cbd);
            } else             if (((model)->BSIM4capMod == 2)) {
              (V3 = replayContext.sub(replayContext.add(replayContext.sub((here)->BSIM4vfbzb, Vgs_eff, 6311), VbseffCV, 6312), replayContext.literal(0x1.47ae147ae147bp-6), 6313));
              if (replayContext.compare(Comparison::lessEqual, (here)->BSIM4vfbzb, replayContext.literal(0x0.0p+0), 6314))               (T0 = replayContext.sqrt(replayContext.sub(replayContext.mul(V3, V3, 6315), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 6316), (here)->BSIM4vfbzb, 6317), 6318), 6319)); else               (T0 = replayContext.sqrt(replayContext.add(replayContext.mul(V3, V3, 6320), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 6321), (here)->BSIM4vfbzb, 6322), 6323), 6324));
              (T1 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(V3, T0, 6325), 6326)), 6327));
              (Vfbeff = replayContext.sub((here)->BSIM4vfbzb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(V3, T0, 6328)), 6329), 6330));
              (dVfbeff_dVg = replayContext.mul(T1, dVgs_eff_dVg, 6331));
              (dVfbeff_dVb = replayContext.mul(replayContext.sub(replayContext.literal(0), T1, 6332), dVbseffCV_dVb, 6333));
              (Cox = (model)->BSIM4coxp);
              (Tox = replayContext.mul(replayContext.literal(0x1.7d78400000000p+26), (model)->BSIM4toxp, 6334));
              (T0 = replayContext.div((replayContext.sub(replayContext.sub(Vgs_eff, VbseffCV, 6335), (here)->BSIM4vfbzb, 6336)), Tox, 6337));
              (dT0_dVg = replayContext.div(dVgs_eff_dVg, Tox, 6338));
              (dT0_dVb = replayContext.div(replayContext.sub(replayContext.literal(0), dVbseffCV_dVb, 6339), Tox, 6340));
              (tmp = replayContext.mul(T0, (pParam)->BSIM4acde, 6341));
              if (((replayContext.compare(Comparison::less, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 6342), tmp, 6343)) && (replayContext.compare(Comparison::less, tmp, replayContext.literal(0x1.1000000000000p+5), 6344)))) {
                (Tcen = replayContext.mul((pParam)->BSIM4ldeb, replayContext.exp(tmp, 6345), 6346));
                (dTcen_dVg = replayContext.mul((pParam)->BSIM4acde, Tcen, 6347));
                (dTcen_dVb = replayContext.mul(dTcen_dVg, dT0_dVb, 6348));
                (dTcen_dVg = replayContext.mul(dTcen_dVg, dT0_dVg, 6349));
              } else               if (replayContext.compare(Comparison::lessEqual, tmp, replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.1000000000000p+5), 6350), 6351)) {
                (Tcen = replayContext.mul((pParam)->BSIM4ldeb, replayContext.literal(0x1.ee001eeac3af4p-50), 6352));
                (dTcen_dVg = (dTcen_dVb = replayContext.literal(0x0.0p+0)));
              } else {
                (Tcen = replayContext.mul((pParam)->BSIM4ldeb, replayContext.literal(0x1.0953e2f36c500p+49), 6353));
                (dTcen_dVg = (dTcen_dVb = replayContext.literal(0x0.0p+0)));
              }
              (LINK = replayContext.mul(replayContext.literal(0x1.0624dd2f1a9fcp-10), (model)->BSIM4toxp, 6354));
              (V3 = replayContext.sub(replayContext.sub((pParam)->BSIM4ldeb, Tcen, 6355), LINK, 6356));
              (V4 = replayContext.sqrt(replayContext.add(replayContext.mul(V3, V3, 6357), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), LINK, 6358), (pParam)->BSIM4ldeb, 6359), 6360), 6361));
              (Tcen = replayContext.sub((pParam)->BSIM4ldeb, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(V3, V4, 6362)), 6363), 6364));
              (T1 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(V3, V4, 6365), 6366)), 6367));
              (dTcen_dVg = replayContext.mul(dTcen_dVg, T1, 6368));
              (dTcen_dVb = replayContext.mul(dTcen_dVb, T1, 6369));
              (Ccen = replayContext.div(replayContext.literal(0x1.c79c799649979p-34), Tcen, 6370));
              (T2 = replayContext.div(Cox, (replayContext.add(Cox, Ccen, 6371)), 6372));
              (Coxeff = replayContext.mul(T2, Ccen, 6373));
              (T3 = replayContext.div(replayContext.sub(replayContext.literal(0), Ccen, 6374), Tcen, 6375));
              (dCoxeff_dVg = replayContext.mul(replayContext.mul(T2, T2, 6376), T3, 6377));
              (dCoxeff_dVb = replayContext.mul(dCoxeff_dVg, dTcen_dVb, 6378));
              (dCoxeff_dVg = replayContext.mul(dCoxeff_dVg, dTcen_dVg, 6379));
              (CoxWLcen = replayContext.div(replayContext.mul(CoxWL, Coxeff, 6380), (model)->BSIM4coxe, 6381));
              (Qac0 = replayContext.mul(CoxWLcen, (replayContext.sub(Vfbeff, (here)->BSIM4vfbzb, 6382)), 6383));
              (QovCox = replayContext.div(Qac0, Coxeff, 6384));
              (dQac0_dVg = replayContext.add(replayContext.mul(CoxWLcen, dVfbeff_dVg, 6385), replayContext.mul(QovCox, dCoxeff_dVg, 6386), 6387));
              (dQac0_dVb = replayContext.add(replayContext.mul(CoxWLcen, dVfbeff_dVb, 6388), replayContext.mul(QovCox, dCoxeff_dVb, 6389), 6390));
              (T0 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4k1ox, 6391));
              (T3 = replayContext.sub(replayContext.sub(replayContext.sub(Vgs_eff, Vfbeff, 6392), VbseffCV, 6393), Vgsteff, 6394));
              if (replayContext.compare(Comparison::equal, (pParam)->BSIM4k1ox, replayContext.literal(0x0.0p+0), 6395)) {
                (T1 = replayContext.literal(0x0.0p+0));
                (T2 = replayContext.literal(0x0.0p+0));
              } else               if (replayContext.compare(Comparison::less, T3, replayContext.literal(0x0.0p+0), 6396)) {
                (T1 = replayContext.add(T0, replayContext.div(T3, (pParam)->BSIM4k1ox, 6397), 6398));
                (T2 = CoxWLcen);
              } else {
                (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 6399), T3, 6400), 6401));
                (T2 = replayContext.div(replayContext.mul(CoxWLcen, T0, 6402), T1, 6403));
              }
              (Qsub0 = replayContext.mul(replayContext.mul(CoxWLcen, (pParam)->BSIM4k1ox, 6404), (replayContext.sub(T1, T0, 6405)), 6406));
              (QovCox = replayContext.div(Qsub0, Coxeff, 6407));
              (dQsub0_dVg = replayContext.add(replayContext.mul(T2, (replayContext.sub(replayContext.sub(dVgs_eff_dVg, dVfbeff_dVg, 6408), dVgsteff_dVg, 6409)), 6410), replayContext.mul(QovCox, dCoxeff_dVg, 6411), 6412));
              (dQsub0_dVd = replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 6413), dVgsteff_dVd, 6414));
              (dQsub0_dVb = replayContext.add(replayContext.mul(replayContext.sub(replayContext.literal(0), T2, 6415), (replayContext.add(replayContext.add(dVfbeff_dVb, dVbseffCV_dVb, 6416), dVgsteff_dVb, 6417)), 6418), replayContext.mul(QovCox, dCoxeff_dVb, 6419), 6420));
              if (replayContext.compare(Comparison::lessEqual, (pParam)->BSIM4k1ox, replayContext.literal(0x0.0p+0), 6421)) {
                (Denomi = replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-2), (pParam)->BSIM4moin, 6422), Vtm, 6423));
                (T0 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4sqrtPhi, 6424));
              } else {
                (Denomi = replayContext.mul(replayContext.mul(replayContext.mul((pParam)->BSIM4moin, Vtm, 6425), (pParam)->BSIM4k1ox, 6426), (pParam)->BSIM4k1ox, 6427));
                (T0 = replayContext.mul((pParam)->BSIM4k1ox, (pParam)->BSIM4sqrtPhi, 6428));
              }
              (T1 = replayContext.add(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6429), Vgsteff, 6430));
              (DeltaPhi = replayContext.mul(Vtm, replayContext.log(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(T1, Vgsteff, 6431), Denomi, 6432), 6433), 6434), 6435));
              (dDeltaPhi_dVg = replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), Vtm, 6436), (replayContext.sub(T1, T0, 6437)), 6438), (replayContext.add(Denomi, replayContext.mul(T1, Vgsteff, 6439), 6440)), 6441));
              (T0 = replayContext.sub(replayContext.sub(Vgsteff, DeltaPhi, 6442), replayContext.literal(0x1.0624dd2f1a9fcp-10), 6443));
              (dT0_dVg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dDeltaPhi_dVg, 6444));
              (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 6445), replayContext.mul(Vgsteff, replayContext.literal(0x1.0624dd2f1a9fcp-8), 6446), 6447), 6448));
              (VgDP = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 6449)), 6450));
              (dVgDP_dVg = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(dT0_dVg, replayContext.div((replayContext.add(replayContext.mul(T0, dT0_dVg, 6451), replayContext.literal(0x1.0624dd2f1a9fcp-9), 6452)), T1, 6453), 6454)), 6455));
              (Tox = replayContext.add(Tox, Tox, 6456));
              (T0 = replayContext.div((replayContext.add(Vgsteff, (here)->BSIM4vtfbphi2, 6457)), Tox, 6458));
              (tmp = replayContext.exp(replayContext.mul(replayContext.literal(0x1.6666666666666p-1), replayContext.log(T0, 6459), 6460), 6461));
              (T1 = replayContext.add(replayContext.literal(0x1.0000000000000p+0), tmp, 6462));
              (T2 = replayContext.div(replayContext.mul(replayContext.literal(0x1.6666666666666p-1), tmp, 6463), (replayContext.mul(T0, Tox, 6464)), 6465));
              (Tcen = replayContext.div(replayContext.literal(0x1.05224e95818a7p-29), T1, 6466));
              (dTcen_dVg = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), Tcen, 6467), T2, 6468), T1, 6469));
              (dTcen_dVd = replayContext.mul(dTcen_dVg, dVgsteff_dVd, 6470));
              (dTcen_dVb = replayContext.mul(dTcen_dVg, dVgsteff_dVb, 6471));
              (dTcen_dVg = replayContext.mul(dTcen_dVg, dVgsteff_dVg, 6472));
              (Ccen = replayContext.div(replayContext.literal(0x1.c79c799649979p-34), Tcen, 6473));
              (T0 = replayContext.div(Cox, (replayContext.add(Cox, Ccen, 6474)), 6475));
              (Coxeff = replayContext.mul(T0, Ccen, 6476));
              (T1 = replayContext.div(replayContext.sub(replayContext.literal(0), Ccen, 6477), Tcen, 6478));
              (dCoxeff_dVg = replayContext.mul(replayContext.mul(T0, T0, 6479), T1, 6480));
              (dCoxeff_dVd = replayContext.mul(dCoxeff_dVg, dTcen_dVd, 6481));
              (dCoxeff_dVb = replayContext.mul(dCoxeff_dVg, dTcen_dVb, 6482));
              (dCoxeff_dVg = replayContext.mul(dCoxeff_dVg, dTcen_dVg, 6483));
              (CoxWLcen = replayContext.div(replayContext.mul(CoxWL, Coxeff, 6484), (model)->BSIM4coxe, 6485));
              (AbulkCV = replayContext.mul(Abulk0, (pParam)->BSIM4abulkCVfactor, 6486));
              (dAbulkCV_dVb = replayContext.mul((pParam)->BSIM4abulkCVfactor, dAbulk0_dVb, 6487));
              (VdsatCV = replayContext.div(VgDP, AbulkCV, 6488));
              (T0 = replayContext.sub(replayContext.sub(VdsatCV, Vds, 6489), replayContext.literal(0x1.47ae147ae147bp-6), 6490));
              (dT0_dVg = replayContext.div(dVgDP_dVg, AbulkCV, 6491));
              (dT0_dVb = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), VdsatCV, 6492), dAbulkCV_dVb, 6493), AbulkCV, 6494));
              (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 6495), replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 6496), VdsatCV, 6497), 6498), 6499));
              (dT1_dVg = replayContext.div((replayContext.add(replayContext.add(T0, replayContext.literal(0x1.47ae147ae147bp-6), 6500), replayContext.literal(0x1.47ae147ae147bp-6), 6501)), T1, 6502));
              (dT1_dVd = replayContext.div(replayContext.sub(replayContext.literal(0), T0, 6503), T1, 6504));
              (dT1_dVb = replayContext.mul(dT1_dVg, dT0_dVb, 6505));
              (dT1_dVg = replayContext.mul(dT1_dVg, dT0_dVg, 6506));
              if (replayContext.compare(Comparison::greaterEqual, T0, replayContext.literal(0x0.0p+0), 6507)) {
                (VdseffCV = replayContext.sub(VdsatCV, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T0, T1, 6508)), 6509), 6510));
                (dVdseffCV_dVg = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(dT0_dVg, dT1_dVg, 6511)), 6512));
                (dVdseffCV_dVd = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dT1_dVd, 6513)), 6514));
                (dVdseffCV_dVb = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(dT0_dVb, dT1_dVb, 6515)), 6516));
              } else {
                (T3 = replayContext.div((replayContext.add(replayContext.literal(0x1.47ae147ae147bp-6), replayContext.literal(0x1.47ae147ae147bp-6), 6517)), (replayContext.sub(T1, T0, 6518)), 6519));
                (T4 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), T3, 6520));
                (T5 = replayContext.div(replayContext.mul(VdsatCV, T3, 6521), (replayContext.sub(T1, T0, 6522)), 6523));
                (VdseffCV = replayContext.mul(VdsatCV, T4, 6524));
                (dVdseffCV_dVg = replayContext.add(replayContext.mul(dT0_dVg, T4, 6525), replayContext.mul(T5, (replayContext.sub(dT1_dVg, dT0_dVg, 6526)), 6527), 6528));
                (dVdseffCV_dVd = replayContext.mul(T5, (replayContext.add(dT1_dVd, replayContext.literal(0x1.0000000000000p+0), 6529)), 6530));
                (dVdseffCV_dVb = replayContext.add(replayContext.mul(dT0_dVb, (replayContext.sub(T4, T5, 6531)), 6532), replayContext.mul(T5, dT1_dVb, 6533), 6534));
              }
              if (replayContext.compare(Comparison::equal, Vds, replayContext.literal(0x0.0p+0), 6535)) {
                (VdseffCV = replayContext.literal(0x0.0p+0));
                (dVdseffCV_dVg = replayContext.literal(0x0.0p+0));
                (dVdseffCV_dVb = replayContext.literal(0x0.0p+0));
              }
              (T0 = replayContext.mul(AbulkCV, VdseffCV, 6536));
              (T1 = VgDP);
              (T2 = replayContext.mul(replayContext.literal(0x1.8000000000000p+3), (replayContext.add(replayContext.sub(T1, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 6537), 6538), replayContext.literal(0x1.79ca10c924223p-67), 6539)), 6540));
              (T3 = replayContext.div(T0, T2, 6541));
              (T4 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T3, 6542), T3, 6543), 6544));
              (T5 = replayContext.mul(AbulkCV, (replayContext.sub(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+2), T0, 6545), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T1, 6546), T0, 6547)), 6548), (replayContext.mul(T2, T2, 6549)), 6550), replayContext.literal(0x1.0000000000000p-1), 6551)), 6552));
              (T6 = replayContext.div(replayContext.mul(T5, VdseffCV, 6553), AbulkCV, 6554));
              (qgate = replayContext.mul(CoxWLcen, (replayContext.sub(T1, replayContext.mul(T0, (replayContext.sub(replayContext.literal(0x1.0000000000000p-1), T3, 6555)), 6556), 6557)), 6558));
              (QovCox = replayContext.div(qgate, Coxeff, 6559));
              (Cgg1 = replayContext.mul(CoxWLcen, (replayContext.add(replayContext.mul(T4, dVgDP_dVg, 6560), replayContext.mul(T5, dVdseffCV_dVg, 6561), 6562)), 6563));
              (Cgd1 = replayContext.add(replayContext.add(replayContext.mul(replayContext.mul(CoxWLcen, T5, 6564), dVdseffCV_dVd, 6565), replayContext.mul(Cgg1, dVgsteff_dVd, 6566), 6567), replayContext.mul(QovCox, dCoxeff_dVd, 6568), 6569));
              (Cgb1 = replayContext.add(replayContext.add(replayContext.mul(CoxWLcen, (replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6570), replayContext.mul(T6, dAbulkCV_dVb, 6571), 6572)), 6573), replayContext.mul(Cgg1, dVgsteff_dVb, 6574), 6575), replayContext.mul(QovCox, dCoxeff_dVb, 6576), 6577));
              (Cgg1 = replayContext.add(replayContext.mul(Cgg1, dVgsteff_dVg, 6578), replayContext.mul(QovCox, dCoxeff_dVg, 6579), 6580));
              (T7 = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), AbulkCV, 6581));
              (T8 = replayContext.mul(T2, T2, 6582));
              (T9 = replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T7, 6583), T0, 6584), T0, 6585), (replayContext.mul(T8, AbulkCV, 6586)), 6587));
              (T10 = replayContext.mul(T9, dVgDP_dVg, 6588));
              (T11 = replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), T7, 6589), T5, 6590), AbulkCV, 6591));
              (T12 = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.div(replayContext.mul(T9, T1, 6592), AbulkCV, 6593), replayContext.mul(VdseffCV, (replayContext.sub(replayContext.literal(0x1.0000000000000p-1), replayContext.div(T0, T2, 6594), 6595)), 6596), 6597)), 6598));
              (qbulk = replayContext.mul(replayContext.mul(CoxWLcen, T7, 6599), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), VdseffCV, 6600), replayContext.div(replayContext.mul(T0, VdseffCV, 6601), T2, 6602), 6603)), 6604));
              (QovCox = replayContext.div(qbulk, Coxeff, 6605));
              (Cbg1 = replayContext.mul(CoxWLcen, (replayContext.add(T10, replayContext.mul(T11, dVdseffCV_dVg, 6606), 6607)), 6608));
              (Cbd1 = replayContext.add(replayContext.add(replayContext.mul(replayContext.mul(CoxWLcen, T11, 6609), dVdseffCV_dVd, 6610), replayContext.mul(Cbg1, dVgsteff_dVd, 6611), 6612), replayContext.mul(QovCox, dCoxeff_dVd, 6613), 6614));
              (Cbb1 = replayContext.add(replayContext.add(replayContext.mul(CoxWLcen, (replayContext.add(replayContext.mul(T11, dVdseffCV_dVb, 6615), replayContext.mul(T12, dAbulkCV_dVb, 6616), 6617)), 6618), replayContext.mul(Cbg1, dVgsteff_dVb, 6619), 6620), replayContext.mul(QovCox, dCoxeff_dVb, 6621), 6622));
              (Cbg1 = replayContext.add(replayContext.mul(Cbg1, dVgsteff_dVg, 6623), replayContext.mul(QovCox, dCoxeff_dVg, 6624), 6625));
              if (replayContext.compare(Comparison::greater, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 6626)) {
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), CoxWLcen, 6627), (replayContext.sub(replayContext.add(replayContext.div(T1, replayContext.literal(0x1.0000000000000p+1), 6628), replayContext.div(T0, replayContext.literal(0x1.0000000000000p+2), 6629), 6630), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 6631), T0, 6632), T2, 6633), 6634)), 6635));
                (QovCox = replayContext.div(qsrc, Coxeff, 6636));
                (T2 = replayContext.add(T2, T2, 6637));
                (T3 = replayContext.mul(T2, T2, 6638));
                (T7 = replayContext.sub(replayContext.literal(0), (replayContext.sub(replayContext.literal(0x1.0000000000000p-2), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+3), T0, 6639), (replayContext.sub(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T1, 6640), T0, 6641)), 6642), T3, 6643), 6644)), 6645));
                (T4 = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.8000000000000p+4), T0, 6646), T0, 6647), T3, 6648), 6649)), 6650), dVgDP_dVg, 6651));
                (T5 = replayContext.mul(T7, AbulkCV, 6652));
                (T6 = replayContext.mul(T7, VdseffCV, 6653));
                (Csg = replayContext.mul(CoxWLcen, (replayContext.add(T4, replayContext.mul(T5, dVdseffCV_dVg, 6654), 6655)), 6656));
                (Csd = replayContext.add(replayContext.add(replayContext.mul(replayContext.mul(CoxWLcen, T5, 6657), dVdseffCV_dVd, 6658), replayContext.mul(Csg, dVgsteff_dVd, 6659), 6660), replayContext.mul(QovCox, dCoxeff_dVd, 6661), 6662));
                (Csb = replayContext.add(replayContext.add(replayContext.mul(CoxWLcen, (replayContext.add(replayContext.mul(T5, dVdseffCV_dVb, 6663), replayContext.mul(T6, dAbulkCV_dVb, 6664), 6665)), 6666), replayContext.mul(Csg, dVgsteff_dVb, 6667), 6668), replayContext.mul(QovCox, dCoxeff_dVb, 6669), 6670));
                (Csg = replayContext.add(replayContext.mul(Csg, dVgsteff_dVg, 6671), replayContext.mul(QovCox, dCoxeff_dVg, 6672), 6673));
              } else               if (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 6674)) {
                (T2 = replayContext.div(T2, replayContext.literal(0x1.8000000000000p+3), 6675));
                (T3 = replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), CoxWLcen, 6676), (replayContext.mul(T2, T2, 6677)), 6678));
                (T4 = replayContext.sub(replayContext.mul(T1, (replayContext.add(replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6679), T0, 6680), replayContext.literal(0x1.8000000000000p+1), 6681), replayContext.mul(T1, (replayContext.sub(T1, replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T0, 6682), replayContext.literal(0x1.8000000000000p+1), 6683), 6684)), 6685), 6686)), 6687), replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6688), T0, 6689), T0, 6690), replayContext.literal(0x1.e000000000000p+3), 6691), 6692));
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), T3, 6693), T4, 6694));
                (QovCox = replayContext.div(qsrc, Coxeff, 6695));
                (T8 = replayContext.add(replayContext.mul(replayContext.mul(replayContext.div(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.8000000000000p+1), 6696), T1, 6697), (replayContext.sub(T1, T0, 6698)), 6699), replayContext.mul(replayContext.mul(replayContext.literal(0x1.999999999999ap-2), T0, 6700), T0, 6701), 6702));
                (T5 = replayContext.sub(replayContext.div(replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p+1), 6703), qsrc, 6704), T2, 6705), replayContext.mul(T3, (replayContext.add(replayContext.mul(T1, (replayContext.sub(replayContext.mul(replayContext.literal(0x1.8000000000000p+1), T1, 6706), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+3), T0, 6707), replayContext.literal(0x1.8000000000000p+1), 6708), 6709)), 6710), replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T0, 6711), T0, 6712), replayContext.literal(0x1.8000000000000p+1), 6713), 6714)), 6715), 6716));
                (T6 = replayContext.mul(AbulkCV, (replayContext.add(replayContext.div(qsrc, T2, 6717), replayContext.mul(T3, T8, 6718), 6719)), 6720));
                (T7 = replayContext.div(replayContext.mul(T6, VdseffCV, 6721), AbulkCV, 6722));
                (Csg = replayContext.add(replayContext.mul(T5, dVgDP_dVg, 6723), replayContext.mul(T6, dVdseffCV_dVg, 6724), 6725));
                (Csd = replayContext.add(replayContext.add(replayContext.mul(Csg, dVgsteff_dVd, 6726), replayContext.mul(T6, dVdseffCV_dVd, 6727), 6728), replayContext.mul(QovCox, dCoxeff_dVd, 6729), 6730));
                (Csb = replayContext.add(replayContext.add(replayContext.add(replayContext.mul(Csg, dVgsteff_dVb, 6731), replayContext.mul(T6, dVdseffCV_dVb, 6732), 6733), replayContext.mul(T7, dAbulkCV_dVb, 6734), 6735), replayContext.mul(QovCox, dCoxeff_dVb, 6736), 6737));
                (Csg = replayContext.add(replayContext.mul(Csg, dVgsteff_dVg, 6738), replayContext.mul(QovCox, dCoxeff_dVg, 6739), 6740));
              } else {
                (qsrc = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6741), qgate, 6742));
                (Csg = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6743), Cgg1, 6744));
                (Csd = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6745), Cgd1, 6746));
                (Csb = replayContext.mul(replayContext.sub(replayContext.literal(0), replayContext.literal(0x1.0000000000000p-1), 6747), Cgb1, 6748));
              }
              (stableChannelCharge = qgate);
              (stableChannelGate = Cgg1);
              (stableChannelDrain = Cgd1);
              (stableChannelBody = replayContext.mul((Cgb1), dVbseff_dVb, 6749));
              (stableSourceGate = Csg);
              (stableSourceDrain = Csd);
              (stableSourceBody = replayContext.mul(Csb, dVbseff_dVb, 6750));
              (qgate = replayContext.add(qgate, replayContext.sub(replayContext.add(Qac0, Qsub0, 6751), qbulk, 6752), 6753));
              (qbulk = replayContext.sub(qbulk, (replayContext.add(Qac0, Qsub0, 6754)), 6755));
              (qdrn = replayContext.sub(replayContext.sub(replayContext.literal(0), stableChannelCharge, 6756), qsrc, 6757));
              (Cbg = replayContext.sub(replayContext.sub(Cbg1, dQac0_dVg, 6758), dQsub0_dVg, 6759));
              (Cbd = replayContext.sub(Cbd1, dQsub0_dVd, 6760));
              (Cbb = replayContext.sub(replayContext.sub(Cbb1, dQac0_dVb, 6761), dQsub0_dVb, 6762));
              (Cgg = replayContext.sub(Cgg1, Cbg, 6763));
              (Cgd = replayContext.sub(Cgd1, Cbd, 6764));
              (Cgb = replayContext.sub(Cgb1, Cbb, 6765));
              (Cgb = replayContext.mul(Cgb, dVbseff_dVb, 6766));
              (Cbb = replayContext.mul(Cbb, dVbseff_dVb, 6767));
              (Csb = replayContext.mul(Csb, dVbseff_dVb, 6768));
              ((here)->BSIM4cggb = Cgg);
              ((here)->BSIM4cgsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgg, Cgd, 6769), Cgb, 6770)), 6771));
              ((here)->BSIM4cgdb = Cgd);
              ((here)->BSIM4cdgb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgg, Cbg, 6772), Csg, 6773)), 6774));
              ((here)->BSIM4cdsb = (replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(Cgg, Cgd, 6775), Cgb, 6776), Cbg, 6777), Cbd, 6778), Cbb, 6779), Csg, 6780), Csd, 6781), Csb, 6782)));
              ((here)->BSIM4cddb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cgd, Cbd, 6783), Csd, 6784)), 6785));
              ((here)->BSIM4cbgb = Cbg);
              ((here)->BSIM4cbsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(Cbg, Cbd, 6786), Cbb, 6787)), 6788));
              ((here)->BSIM4cbdb = Cbd);
            }
          }
          ((here)->BSIM4csgb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cggb, 6789), (here)->BSIM4cdgb, 6790), (here)->BSIM4cbgb, 6791));
          ((here)->BSIM4csdb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cgdb, 6792), (here)->BSIM4cddb, 6793), (here)->BSIM4cbdb, 6794));
          ((here)->BSIM4cssb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cgsb, 6795), (here)->BSIM4cdsb, 6796), (here)->BSIM4cbsb, 6797));
          ((here)->BSIM4cgbb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cgdb, 6798), (here)->BSIM4cggb, 6799), (here)->BSIM4cgsb, 6800));
          ((here)->BSIM4cdbb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cddb, 6801), (here)->BSIM4cdgb, 6802), (here)->BSIM4cdsb, 6803));
          ((here)->BSIM4cbbb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cbgb, 6804), (here)->BSIM4cbdb, 6805), (here)->BSIM4cbsb, 6806));
          ((here)->BSIM4csbb = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.literal(0), (here)->BSIM4cgbb, 6807), (here)->BSIM4cdbb, 6808), (here)->BSIM4cbbb, 6809));
          ((here)->BSIM4qgate = qgate);
          ((here)->BSIM4qbulk = qbulk);
          ((here)->BSIM4qdrn = qdrn);
          ((here)->BSIM4qsrc = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qbulk, 6810), qdrn, 6811)), 6812));
          if (((model)->BSIM4capMod >= 1)) {
            ((here)->BSIM4qsrc = qsrc);
            ((here)->BSIM4cdgb = replayContext.sub(replayContext.sub(replayContext.literal(0), stableChannelGate, 6813), stableSourceGate, 6814));
            ((here)->BSIM4cddb = replayContext.sub(replayContext.sub(replayContext.literal(0), stableChannelDrain, 6815), stableSourceDrain, 6816));
            ((here)->BSIM4cdbb = replayContext.sub(replayContext.sub(replayContext.literal(0), stableChannelBody, 6817), stableSourceBody, 6818));
            ((here)->BSIM4cdsb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cdgb, (here)->BSIM4cddb, 6819), (here)->BSIM4cdbb, 6820)), 6821));
            ((here)->BSIM4csgb = stableSourceGate);
            ((here)->BSIM4csdb = stableSourceDrain);
            ((here)->BSIM4csbb = stableSourceBody);
            ((here)->BSIM4cssb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(stableSourceGate, stableSourceDrain, 6822), stableSourceBody, 6823)), 6824));
          }
          if ((((here)->BSIM4trnqsMod) || ((here)->BSIM4acnqsMod))) {
            ((here)->BSIM4qchqs = (qcheq = replayContext.sub(replayContext.literal(0), (replayContext.add(qbulk, qgate, 6825)), 6826)));
            ((here)->BSIM4cqgb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cggb, (here)->BSIM4cbgb, 6827)), 6828));
            ((here)->BSIM4cqdb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cbdb, 6829)), 6830));
            ((here)->BSIM4cqsb = replayContext.sub(replayContext.literal(0), (replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cbsb, 6831)), 6832));
            ((here)->BSIM4cqbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cqgb, (here)->BSIM4cqdb, 6833), (here)->BSIM4cqsb, 6834)), 6835));
            if (((model)->BSIM4capMod >= 1)) {
              ((here)->BSIM4qchqs = (qcheq = replayContext.sub(replayContext.literal(0), stableChannelCharge, 6836)));
              ((here)->BSIM4cqgb = replayContext.sub(replayContext.literal(0), stableChannelGate, 6837));
              ((here)->BSIM4cqdb = replayContext.sub(replayContext.literal(0), stableChannelDrain, 6838));
              ((here)->BSIM4cqbb = replayContext.sub(replayContext.literal(0), stableChannelBody, 6839));
              ((here)->BSIM4cqsb = replayContext.add(replayContext.add(stableChannelGate, stableChannelDrain, 6840), stableChannelBody, 6841));
            }
            (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 6842), (here)->BSIM4nf, 6843), (pParam)->BSIM4leffCV, 6844));
            (T1 = replayContext.div((here)->BSIM4gcrg, CoxWL, 6845));
            ((here)->BSIM4gtau = replayContext.mul(T1, ScalingFactor, 6846));
            if ((here)->BSIM4acnqsMod)             ((here)->BSIM4taunet = replayContext.div(replayContext.literal(0x1.0000000000000p+0), T1, 6847));
            ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 23))) = qcheq);
            if (((ckt)->CKTmode & ((1 << 4))))             ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 23))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 23))));
            if ((here)->BSIM4trnqsMod) {
              (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 23)));
              if (error)               return (error);
            }
          }
          finished:
            if (ChargeComputationNeeded) {
              (czbd = replayContext.mul((model)->BSIM4DunitAreaTempJctCap, (here)->BSIM4Adeff, 6848));
              (czbs = replayContext.mul((model)->BSIM4SunitAreaTempJctCap, (here)->BSIM4Aseff, 6849));
              (czbdsw = replayContext.mul((model)->BSIM4DunitLengthSidewallTempJctCap, (here)->BSIM4Pdeff, 6850));
              (czbdswg = replayContext.mul(replayContext.mul((model)->BSIM4DunitLengthGateSidewallTempJctCap, (pParam)->BSIM4weffCJ, 6851), (here)->BSIM4nf, 6852));
              (czbssw = replayContext.mul((model)->BSIM4SunitLengthSidewallTempJctCap, (here)->BSIM4Pseff, 6853));
              (czbsswg = replayContext.mul(replayContext.mul((model)->BSIM4SunitLengthGateSidewallTempJctCap, (pParam)->BSIM4weffCJ, 6854), (here)->BSIM4nf, 6855));
              (MJS = (model)->BSIM4SbulkJctBotGradingCoeff);
              (MJSWS = (model)->BSIM4SbulkJctSideGradingCoeff);
              (MJSWGS = (model)->BSIM4SbulkJctGateSideGradingCoeff);
              (MJD = (model)->BSIM4DbulkJctBotGradingCoeff);
              (MJSWD = (model)->BSIM4DbulkJctSideGradingCoeff);
              (MJSWGD = (model)->BSIM4DbulkJctGateSideGradingCoeff);
              if (replayContext.compare(Comparison::equal, vbs_jct, replayContext.literal(0x0.0p+0), 6856)) {
                ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.literal(0x0.0p+0));
                ((here)->BSIM4capbs = replayContext.add(replayContext.add(czbs, czbssw, 6857), czbsswg, 6858));
              } else               if (replayContext.compare(Comparison::less, vbs_jct, replayContext.literal(0x0.0p+0), 6859)) {
                if (replayContext.compare(Comparison::greater, czbs, replayContext.literal(0x0.0p+0), 6860)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbs_jct, (model)->BSIM4PhiBS, 6861), 6862));
                  if (replayContext.compare(Comparison::equal, MJS, replayContext.literal(0x1.0000000000000p-1), 6863))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6864), 6865)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJS, 6866), replayContext.log(arg, 6867), 6868), 6869));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBS, czbs, 6870), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6871), 6872)), 6873), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJS, 6874)), 6875));
                  ((here)->BSIM4capbs = replayContext.mul(czbs, sarg, 6876));
                } else {
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4capbs = replayContext.literal(0x0.0p+0));
                }
                if (replayContext.compare(Comparison::greater, czbssw, replayContext.literal(0x0.0p+0), 6877)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbs_jct, (model)->BSIM4PhiBSWS, 6878), 6879));
                  if (replayContext.compare(Comparison::equal, MJSWS, replayContext.literal(0x1.0000000000000p-1), 6880))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6881), 6882)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJSWS, 6883), replayContext.log(arg, 6884), 6885), 6886));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))), replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBSWS, czbssw, 6887), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6888), 6889)), 6890), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJSWS, 6891)), 6892), 6893));
                  ((here)->BSIM4capbs = replayContext.add((here)->BSIM4capbs, replayContext.mul(czbssw, sarg, 6894), 6895));
                }
                if (replayContext.compare(Comparison::greater, czbsswg, replayContext.literal(0x0.0p+0), 6896)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbs_jct, (model)->BSIM4PhiBSWGS, 6897), 6898));
                  if (replayContext.compare(Comparison::equal, MJSWGS, replayContext.literal(0x1.0000000000000p-1), 6899))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6900), 6901)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJSWGS, 6902), replayContext.log(arg, 6903), 6904), 6905));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))), replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBSWGS, czbsswg, 6906), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6907), 6908)), 6909), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJSWGS, 6910)), 6911), 6912));
                  ((here)->BSIM4capbs = replayContext.add((here)->BSIM4capbs, replayContext.mul(czbsswg, sarg, 6913), 6914));
                }
              } else {
                (T0 = replayContext.add(replayContext.add(czbs, czbssw, 6915), czbsswg, 6916));
                (T1 = replayContext.mul(vbs_jct, (replayContext.add(replayContext.add(replayContext.div(replayContext.mul(czbs, MJS, 6917), (model)->BSIM4PhiBS, 6918), replayContext.div(replayContext.mul(czbssw, MJSWS, 6919), (model)->BSIM4PhiBSWS, 6920), 6921), replayContext.div(replayContext.mul(czbsswg, MJSWGS, 6922), (model)->BSIM4PhiBSWGS, 6923), 6924)), 6925));
                ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))) = replayContext.mul(vbs_jct, (replayContext.add(T0, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T1, 6926), 6927)), 6928));
                ((here)->BSIM4capbs = replayContext.add(T0, T1, 6929));
              }
              if (replayContext.compare(Comparison::equal, vbd_jct, replayContext.literal(0x0.0p+0), 6930)) {
                ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.literal(0x0.0p+0));
                ((here)->BSIM4capbd = replayContext.add(replayContext.add(czbd, czbdsw, 6931), czbdswg, 6932));
              } else               if (replayContext.compare(Comparison::less, vbd_jct, replayContext.literal(0x0.0p+0), 6933)) {
                if (replayContext.compare(Comparison::greater, czbd, replayContext.literal(0x0.0p+0), 6934)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbd_jct, (model)->BSIM4PhiBD, 6935), 6936));
                  if (replayContext.compare(Comparison::equal, MJD, replayContext.literal(0x1.0000000000000p-1), 6937))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6938), 6939)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJD, 6940), replayContext.log(arg, 6941), 6942), 6943));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBD, czbd, 6944), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6945), 6946)), 6947), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJD, 6948)), 6949));
                  ((here)->BSIM4capbd = replayContext.mul(czbd, sarg, 6950));
                } else {
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.literal(0x0.0p+0));
                  ((here)->BSIM4capbd = replayContext.literal(0x0.0p+0));
                }
                if (replayContext.compare(Comparison::greater, czbdsw, replayContext.literal(0x0.0p+0), 6951)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbd_jct, (model)->BSIM4PhiBSWD, 6952), 6953));
                  if (replayContext.compare(Comparison::equal, MJSWD, replayContext.literal(0x1.0000000000000p-1), 6954))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6955), 6956)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJSWD, 6957), replayContext.log(arg, 6958), 6959), 6960));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))), replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBSWD, czbdsw, 6961), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6962), 6963)), 6964), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJSWD, 6965)), 6966), 6967));
                  ((here)->BSIM4capbd = replayContext.add((here)->BSIM4capbd, replayContext.mul(czbdsw, sarg, 6968), 6969));
                }
                if (replayContext.compare(Comparison::greater, czbdswg, replayContext.literal(0x0.0p+0), 6970)) {
                  (arg = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(vbd_jct, (model)->BSIM4PhiBSWGD, 6971), 6972));
                  if (replayContext.compare(Comparison::equal, MJSWGD, replayContext.literal(0x1.0000000000000p-1), 6973))                   (sarg = replayContext.div(replayContext.literal(0x1.0000000000000p+0), replayContext.sqrt(arg, 6974), 6975)); else                   (sarg = replayContext.exp(replayContext.mul(replayContext.sub(replayContext.literal(0), MJSWGD, 6976), replayContext.log(arg, 6977), 6978), 6979));
                  ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))), replayContext.div(replayContext.mul(replayContext.mul((model)->BSIM4PhiBSWGD, czbdswg, 6980), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul(arg, sarg, 6981), 6982)), 6983), (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), MJSWGD, 6984)), 6985), 6986));
                  ((here)->BSIM4capbd = replayContext.add((here)->BSIM4capbd, replayContext.mul(czbdswg, sarg, 6987), 6988));
                }
              } else {
                (T0 = replayContext.add(replayContext.add(czbd, czbdsw, 6989), czbdswg, 6990));
                (T1 = replayContext.mul(vbd_jct, (replayContext.add(replayContext.add(replayContext.div(replayContext.mul(czbd, MJD, 6991), (model)->BSIM4PhiBD, 6992), replayContext.div(replayContext.mul(czbdsw, MJSWD, 6993), (model)->BSIM4PhiBSWD, 6994), 6995), replayContext.div(replayContext.mul(czbdswg, MJSWGD, 6996), (model)->BSIM4PhiBSWGD, 6997), 6998)), 6999));
                ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))) = replayContext.mul(vbd_jct, (replayContext.add(T0, replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T1, 7000), 7001)), 7002));
                ((here)->BSIM4capbd = replayContext.add(T0, T1, 7003));
              }
            }
          {
            auto generatedConvergenceScope = replayContext.convergenceValues();
            if (((((here)->BSIM4off == 0)) || ((!(((ckt)->CKTmode & ((1 << 6)))))))) {
              if ((Check == 1)) {
                ((ckt)->CKTnoncon++);
              } else {
                if (((here)->BSIM4mode >= 0)) {
                  (Idtot = replayContext.sub(replayContext.add(replayContext.add((here)->BSIM4cd, (here)->BSIM4csub, 7004), (here)->BSIM4Igidl, 7005), (here)->BSIM4cbd, 7006));
                } else {
                  (Idtot = replayContext.sub(replayContext.add((here)->BSIM4cd, (here)->BSIM4cbd, 7007), (here)->BSIM4Igidl, 7008));
                }
                (tol0 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cdhat, 7009)), (replayContext.abs(Idtot, 7010)), 7011) ? (replayContext.abs(cdhat, 7012)) : (replayContext.abs(Idtot, 7013)))), 7014), (ckt)->CKTabstol, 7015));
                (tol1 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cseshat, 7016)), (replayContext.abs(Isestot, 7017)), 7018) ? (replayContext.abs(cseshat, 7019)) : (replayContext.abs(Isestot, 7020)))), 7021), (ckt)->CKTabstol, 7022));
                (tol2 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cdedhat, 7023)), (replayContext.abs(Idedtot, 7024)), 7025) ? (replayContext.abs(cdedhat, 7026)) : (replayContext.abs(Idedtot, 7027)))), 7028), (ckt)->CKTabstol, 7029));
                (tol3 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgshat, 7030)), (replayContext.abs(Igstot, 7031)), 7032) ? (replayContext.abs(cgshat, 7033)) : (replayContext.abs(Igstot, 7034)))), 7035), (ckt)->CKTabstol, 7036));
                (tol4 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgdhat, 7037)), (replayContext.abs(Igdtot, 7038)), 7039) ? (replayContext.abs(cgdhat, 7040)) : (replayContext.abs(Igdtot, 7041)))), 7042), (ckt)->CKTabstol, 7043));
                (tol5 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cgbhat, 7044)), (replayContext.abs(Igbtot, 7045)), 7046) ? (replayContext.abs(cgbhat, 7047)) : (replayContext.abs(Igbtot, 7048)))), 7049), (ckt)->CKTabstol, 7050));
                if ((((replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cdhat, Idtot, 7051), 7052), tol0, 7053)) || (replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cseshat, Isestot, 7054), 7055), tol1, 7056))) || (replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cdedhat, Idedtot, 7057), 7058), tol2, 7059)))) {
                  ((ckt)->CKTnoncon++);
                } else                 if ((((replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cgshat, Igstot, 7060), 7061), tol3, 7062)) || (replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cgdhat, Igdtot, 7063), 7064), tol4, 7065))) || (replayContext.compare(Comparison::greaterEqual, replayContext.abs(replayContext.sub(cgbhat, Igbtot, 7066), 7067), tol5, 7068)))) {
                  ((ckt)->CKTnoncon++);
                } else {
                  (Ibtot = replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4cbs, (here)->BSIM4cbd, 7069), (here)->BSIM4Igidl, 7070), (here)->BSIM4Igisl, 7071), (here)->BSIM4csub, 7072));
                  (tol6 = replayContext.add(replayContext.mul((ckt)->CKTreltol, ((replayContext.compare(Comparison::greater, (replayContext.abs(cbhat, 7073)), (replayContext.abs(Ibtot, 7074)), 7075) ? (replayContext.abs(cbhat, 7076)) : (replayContext.abs(Ibtot, 7077)))), 7078), (ckt)->CKTabstol, 7079));
                  if (replayContext.compare(Comparison::greater, replayContext.abs(replayContext.sub(cbhat, Ibtot, 7080), 7081), tol6, 7082)) {
                    ((ckt)->CKTnoncon++);
                  }
                }
              }
            }
          }
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 3))) = vds);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 2))) = vgs);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 1))) = vbs);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 0))) = vbd);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 7))) = vges);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 8))) = vgms);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 4))) = vdbs);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 5))) = vdbd);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 6))) = vsbs);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 9))) = vses);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 10))) = vdes);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 27))) = qdef);
          if ((!ChargeComputationNeeded))           goto line850;
          if (((here)->BSIM4rgateMod == 3)) {
            (vgdx = vgmd);
            (vgsx = vgms);
          } else {
            (vgdx = vgd);
            (vgsx = vgs);
          }
          if (((model)->BSIM4capMod == 0)) {
            (cgdo = (pParam)->BSIM4cgdo);
            (qgdo = replayContext.mul((pParam)->BSIM4cgdo, vgdx, 7083));
            (cgso = (pParam)->BSIM4cgso);
            (qgso = replayContext.mul((pParam)->BSIM4cgso, vgsx, 7084));
          } else {
            (T0 = replayContext.add(vgdx, replayContext.literal(0x1.47ae147ae147bp-6), 7085));
            (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 7086), replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 7087), 7088), 7089));
            (T2 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(T0, T1, 7090)), 7091));
            (T3 = replayContext.mul((pParam)->BSIM4weffCV, (pParam)->BSIM4cgdl, 7092));
            (T4 = replayContext.sqrt(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T2, 7093), (pParam)->BSIM4ckappad, 7094), 7095), 7096));
            (cgdo = replayContext.sub(replayContext.add((pParam)->BSIM4cgdo, T3, 7097), replayContext.mul(replayContext.mul(T3, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.literal(0x1.0000000000000p+0), T4, 7098), 7099)), 7100), (replayContext.sub(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 7101), T1, 7102), 7103)), 7104), 7105));
            (qgdo = replayContext.sub(replayContext.mul((replayContext.add((pParam)->BSIM4cgdo, T3, 7106)), vgdx, 7107), replayContext.mul(T3, (replayContext.add(T2, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4ckappad, 7108), (replayContext.sub(T4, replayContext.literal(0x1.0000000000000p+0), 7109)), 7110), 7111)), 7112), 7113));
            (T0 = replayContext.add(vgsx, replayContext.literal(0x1.47ae147ae147bp-6), 7114));
            (T1 = replayContext.sqrt(replayContext.add(replayContext.mul(T0, T0, 7115), replayContext.mul(replayContext.literal(0x1.0000000000000p+2), replayContext.literal(0x1.47ae147ae147bp-6), 7116), 7117), 7118));
            (T2 = replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.sub(T0, T1, 7119)), 7120));
            (T3 = replayContext.mul((pParam)->BSIM4weffCV, (pParam)->BSIM4cgsl, 7121));
            (T4 = replayContext.sqrt(replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+2), T2, 7122), (pParam)->BSIM4ckappas, 7123), 7124), 7125));
            (cgso = replayContext.sub(replayContext.add((pParam)->BSIM4cgso, T3, 7126), replayContext.mul(replayContext.mul(T3, (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.literal(0x1.0000000000000p+0), T4, 7127), 7128)), 7129), (replayContext.sub(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T0, 7130), T1, 7131), 7132)), 7133), 7134));
            (qgso = replayContext.sub(replayContext.mul((replayContext.add((pParam)->BSIM4cgso, T3, 7135)), vgsx, 7136), replayContext.mul(T3, (replayContext.add(T2, replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (pParam)->BSIM4ckappas, 7137), (replayContext.sub(T4, replayContext.literal(0x1.0000000000000p+0), 7138)), 7139), 7140)), 7141), 7142));
          }
          if (replayContext.compare(Comparison::notEqual, (here)->BSIM4nf, replayContext.literal(0x1.0000000000000p+0), 7143)) {
            (cgdo = replayContext.mul(cgdo, (here)->BSIM4nf, 7144));
            (cgso = replayContext.mul(cgso, (here)->BSIM4nf, 7145));
            (qgdo = replayContext.mul(qgdo, (here)->BSIM4nf, 7146));
            (qgso = replayContext.mul(qgso, (here)->BSIM4nf, 7147));
          }
          ((here)->BSIM4cgdo = cgdo);
          ((here)->BSIM4qgdo = qgdo);
          ((here)->BSIM4cgso = cgso);
          ((here)->BSIM4qgso = qgso);
          line755:
            (ag0 = ((ckt)->CKTag)[0]);
          if (((here)->BSIM4mode > 0)) {
            if (((here)->BSIM4trnqsMod == 0)) {
              (qdrn = replayContext.sub(qdrn, qgdo, 7148));
              if (((here)->BSIM4rgateMod == 3)) {
                (gcgmgmb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7149), (pParam)->BSIM4cgbo, 7150)), ag0, 7151));
                (gcgmdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7152), ag0, 7153));
                (gcgmsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7154), ag0, 7155));
                (gcgmbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7156), ag0, 7157));
                (gcdgmb = gcgmdb);
                (gcsgmb = gcgmsb);
                (gcbgmb = gcgmbb);
                (gcggb = replayContext.mul((here)->BSIM4cggb, ag0, 7158));
                (gcgdb = replayContext.mul((here)->BSIM4cgdb, ag0, 7159));
                (gcgsb = replayContext.mul((here)->BSIM4cgsb, ag0, 7160));
                (gcgbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcggb, gcgdb, 7161), gcgsb, 7162)), 7163));
                (gcdgb = replayContext.mul((here)->BSIM4cdgb, ag0, 7164));
                (gcsgb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cbgb, 7165), (here)->BSIM4cdgb, 7166)), 7167), ag0, 7168));
                (gcbgb = replayContext.mul((here)->BSIM4cbgb, ag0, 7169));
                (qgmb = replayContext.mul((pParam)->BSIM4cgbo, vgmb, 7170));
                (qgmid = replayContext.add(replayContext.add(qgdo, qgso, 7171), qgmb, 7172));
                (qbulk = replayContext.sub(qbulk, qgmb, 7173));
                (qsrc = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(qgate, qgmid, 7174), qbulk, 7175), qdrn, 7176)), 7177));
              } else {
                (gcggb = replayContext.mul((replayContext.add(replayContext.add(replayContext.add((here)->BSIM4cggb, cgdo, 7178), cgso, 7179), (pParam)->BSIM4cgbo, 7180)), ag0, 7181));
                (gcgdb = replayContext.mul((replayContext.sub((here)->BSIM4cgdb, cgdo, 7182)), ag0, 7183));
                (gcgsb = replayContext.mul((replayContext.sub((here)->BSIM4cgsb, cgso, 7184)), ag0, 7185));
                (gcgbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcggb, gcgdb, 7186), gcgsb, 7187)), 7188));
                (gcdgb = replayContext.mul((replayContext.sub((here)->BSIM4cdgb, cgdo, 7189)), ag0, 7190));
                (gcsgb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cbgb, 7191), (here)->BSIM4cdgb, 7192), cgso, 7193)), 7194), ag0, 7195));
                (gcbgb = replayContext.mul((replayContext.sub((here)->BSIM4cbgb, (pParam)->BSIM4cgbo, 7196)), ag0, 7197));
                (gcdgmb = (gcsgmb = (gcbgmb = replayContext.literal(0x0.0p+0))));
                (qgb = replayContext.mul((pParam)->BSIM4cgbo, vgb, 7198));
                (qgate = replayContext.add(qgate, replayContext.add(replayContext.add(qgdo, qgso, 7199), qgb, 7200), 7201));
                (qbulk = replayContext.sub(qbulk, qgb, 7202));
                (qsrc = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qbulk, 7203), qdrn, 7204)), 7205));
              }
              (gcddb = replayContext.mul((replayContext.add(replayContext.add((here)->BSIM4cddb, (here)->BSIM4capbd, 7206), cgdo, 7207)), ag0, 7208));
              (gcdsb = replayContext.mul((here)->BSIM4cdsb, ag0, 7209));
              (gcsdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cbdb, 7210), (here)->BSIM4cddb, 7211)), 7212), ag0, 7213));
              (gcssb = replayContext.mul((replayContext.sub(replayContext.add((here)->BSIM4capbs, cgso, 7214), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cbsb, 7215), (here)->BSIM4cdsb, 7216)), 7217)), ag0, 7218));
              if ((!(here)->BSIM4rbodyMod)) {
                (gcdbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcdgb, gcddb, 7219), gcdsb, 7220), gcdgmb, 7221)), 7222));
                (gcsbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcsgb, gcsdb, 7223), gcssb, 7224), gcsgmb, 7225)), 7226));
                (gcbdb = replayContext.mul((replayContext.sub((here)->BSIM4cbdb, (here)->BSIM4capbd, 7227)), ag0, 7228));
                (gcbsb = replayContext.mul((replayContext.sub((here)->BSIM4cbsb, (here)->BSIM4capbs, 7229)), ag0, 7230));
                (gcdbdb = replayContext.literal(0x0.0p+0));
                (gcsbsb = replayContext.literal(0x0.0p+0));
              } else {
                (gcdbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cddb, (here)->BSIM4cdgb, 7231), (here)->BSIM4cdsb, 7232)), 7233), ag0, 7234));
                (gcsbb = replayContext.add(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcsgb, gcsdb, 7235), gcssb, 7236), gcsgmb, 7237)), 7238), replayContext.mul((here)->BSIM4capbs, ag0, 7239), 7240));
                (gcbdb = replayContext.mul((here)->BSIM4cbdb, ag0, 7241));
                (gcbsb = replayContext.mul((here)->BSIM4cbsb, ag0, 7242));
                (gcdbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7243), ag0, 7244));
                (gcsbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7245), ag0, 7246));
              }
              (gcbbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcbdb, gcbgb, 7247), gcbsb, 7248), gcbgmb, 7249)), 7250));
              (ggtg = (ggtd = (ggtb = (ggts = replayContext.literal(0x0.0p+0)))));
              (sxpart = replayContext.literal(0x1.3333333333333p-1));
              (dxpart = replayContext.literal(0x1.999999999999ap-2));
              (ddxpart_dVd = (ddxpart_dVg = (ddxpart_dVb = (ddxpart_dVs = replayContext.literal(0x0.0p+0)))));
              (dsxpart_dVd = (dsxpart_dVg = (dsxpart_dVb = (dsxpart_dVs = replayContext.literal(0x0.0p+0)))));
            } else {
              (qcheq = (here)->BSIM4qchqs);
              (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 7251), (here)->BSIM4nf, 7252), (pParam)->BSIM4leffCV, 7253));
              (T0 = (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.scalar(0), 7254) ? replayContext.literal(0x0.0p+0) : replayContext.div(replayContext.mul(qdef, ScalingFactor, 7255), CoxWL, 7256)));
              (ggtg = ((here)->BSIM4gtg = replayContext.mul(T0, (here)->BSIM4gcrgg, 7257)));
              (ggtd = ((here)->BSIM4gtd = replayContext.mul(T0, (here)->BSIM4gcrgd, 7258)));
              (ggts = ((here)->BSIM4gts = replayContext.mul(T0, (here)->BSIM4gcrgs, 7259)));
              (ggtb = ((here)->BSIM4gtb = replayContext.mul(T0, (here)->BSIM4gcrgb, 7260)));
              (gqdef = replayContext.mul(ScalingFactor, ag0, 7261));
              (gcqgb = replayContext.mul((here)->BSIM4cqgb, ag0, 7262));
              (gcqdb = replayContext.mul((here)->BSIM4cqdb, ag0, 7263));
              (gcqsb = replayContext.mul((here)->BSIM4cqsb, ag0, 7264));
              (gcqbb = replayContext.mul((here)->BSIM4cqbb, ag0, 7265));
              if (replayContext.compare(Comparison::lessEqual, replayContext.abs(qcheq, 7266), replayContext.mul(replayContext.literal(0x1.4f8b588e368f1p-17), CoxWL, 7267), 7268)) {
                if (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 7269)) {
                  (dxpart = replayContext.literal(0x1.999999999999ap-2));
                } else                 if (replayContext.compare(Comparison::greater, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 7270)) {
                  (dxpart = replayContext.literal(0x0.0p+0));
                } else {
                  (dxpart = replayContext.literal(0x1.0000000000000p-1));
                }
                (ddxpart_dVd = (ddxpart_dVg = (ddxpart_dVb = (ddxpart_dVs = replayContext.literal(0x0.0p+0)))));
              } else {
                (dxpart = replayContext.div(qdrn, qcheq, 7271));
                (Cdd = (here)->BSIM4cddb);
                (Csd = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cddb, 7272), (here)->BSIM4cbdb, 7273)), 7274));
                (ddxpart_dVd = replayContext.div((replayContext.sub(Cdd, replayContext.mul(dxpart, (replayContext.add(Cdd, Csd, 7275)), 7276), 7277)), qcheq, 7278));
                (Cdg = (here)->BSIM4cdgb);
                (Csg = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cdgb, 7279), (here)->BSIM4cbgb, 7280)), 7281));
                (ddxpart_dVg = replayContext.div((replayContext.sub(Cdg, replayContext.mul(dxpart, (replayContext.add(Cdg, Csg, 7282)), 7283), 7284)), qcheq, 7285));
                (Cds = (here)->BSIM4cdsb);
                (Css = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cdsb, 7286), (here)->BSIM4cbsb, 7287)), 7288));
                (ddxpart_dVs = replayContext.div((replayContext.sub(Cds, replayContext.mul(dxpart, (replayContext.add(Cds, Css, 7289)), 7290), 7291)), qcheq, 7292));
                (ddxpart_dVb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(ddxpart_dVd, ddxpart_dVg, 7293), ddxpart_dVs, 7294)), 7295));
              }
              (sxpart = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), dxpart, 7296));
              (dsxpart_dVd = replayContext.sub(replayContext.literal(0), ddxpart_dVd, 7297));
              (dsxpart_dVg = replayContext.sub(replayContext.literal(0), ddxpart_dVg, 7298));
              (dsxpart_dVs = replayContext.sub(replayContext.literal(0), ddxpart_dVs, 7299));
              (dsxpart_dVb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(dsxpart_dVd, dsxpart_dVg, 7300), dsxpart_dVs, 7301)), 7302));
              if (((here)->BSIM4rgateMod == 3)) {
                (gcgmgmb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7303), (pParam)->BSIM4cgbo, 7304)), ag0, 7305));
                (gcgmdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7306), ag0, 7307));
                (gcgmsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7308), ag0, 7309));
                (gcgmbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7310), ag0, 7311));
                (gcdgmb = gcgmdb);
                (gcsgmb = gcgmsb);
                (gcbgmb = gcgmbb);
                (gcdgb = (gcsgb = (gcbgb = replayContext.literal(0x0.0p+0))));
                (gcggb = (gcgdb = (gcgsb = (gcgbb = replayContext.literal(0x0.0p+0)))));
                (qgmb = replayContext.mul((pParam)->BSIM4cgbo, vgmb, 7312));
                (qgmid = replayContext.add(replayContext.add(qgdo, qgso, 7313), qgmb, 7314));
                (qgate = replayContext.literal(0x0.0p+0));
                (qbulk = replayContext.sub(replayContext.literal(0), qgmb, 7315));
                (qdrn = replayContext.sub(replayContext.literal(0), qgdo, 7316));
                (qsrc = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgmid, qbulk, 7317), qdrn, 7318)), 7319));
              } else {
                (gcggb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7320), (pParam)->BSIM4cgbo, 7321)), ag0, 7322));
                (gcgdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7323), ag0, 7324));
                (gcgsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7325), ag0, 7326));
                (gcgbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7327), ag0, 7328));
                (gcdgb = gcgdb);
                (gcsgb = gcgsb);
                (gcbgb = gcgbb);
                (gcdgmb = (gcsgmb = (gcbgmb = replayContext.literal(0x0.0p+0))));
                (qgb = replayContext.mul((pParam)->BSIM4cgbo, vgb, 7329));
                (qgate = replayContext.add(replayContext.add(qgdo, qgso, 7330), qgb, 7331));
                (qbulk = replayContext.sub(replayContext.literal(0), qgb, 7332));
                (qdrn = replayContext.sub(replayContext.literal(0), qgdo, 7333));
                (qsrc = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qbulk, 7334), qdrn, 7335)), 7336));
              }
              (gcddb = replayContext.mul((replayContext.add((here)->BSIM4capbd, cgdo, 7337)), ag0, 7338));
              (gcdsb = (gcsdb = replayContext.literal(0x0.0p+0)));
              (gcssb = replayContext.mul((replayContext.add((here)->BSIM4capbs, cgso, 7339)), ag0, 7340));
              if ((!(here)->BSIM4rbodyMod)) {
                (gcdbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcdgb, gcddb, 7341), gcdgmb, 7342)), 7343));
                (gcsbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcsgb, gcssb, 7344), gcsgmb, 7345)), 7346));
                (gcbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7347), ag0, 7348));
                (gcbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7349), ag0, 7350));
                (gcdbdb = replayContext.literal(0x0.0p+0));
                (gcsbsb = replayContext.literal(0x0.0p+0));
              } else {
                (gcdbb = (gcsbb = (gcbdb = (gcbsb = replayContext.literal(0x0.0p+0)))));
                (gcdbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7351), ag0, 7352));
                (gcsbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7353), ag0, 7354));
              }
              (gcbbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcbdb, gcbgb, 7355), gcbsb, 7356), gcbgmb, 7357)), 7358));
            }
          } else {
            if (((here)->BSIM4trnqsMod == 0)) {
              (qsrc = replayContext.sub(qdrn, qgso, 7359));
              if (((here)->BSIM4rgateMod == 3)) {
                (gcgmgmb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7360), (pParam)->BSIM4cgbo, 7361)), ag0, 7362));
                (gcgmdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7363), ag0, 7364));
                (gcgmsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7365), ag0, 7366));
                (gcgmbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7367), ag0, 7368));
                (gcdgmb = gcgmdb);
                (gcsgmb = gcgmsb);
                (gcbgmb = gcgmbb);
                (gcggb = replayContext.mul((here)->BSIM4cggb, ag0, 7369));
                (gcgdb = replayContext.mul((here)->BSIM4cgsb, ag0, 7370));
                (gcgsb = replayContext.mul((here)->BSIM4cgdb, ag0, 7371));
                (gcgbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcggb, gcgdb, 7372), gcgsb, 7373)), 7374));
                (gcdgb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cbgb, 7375), (here)->BSIM4cdgb, 7376)), 7377), ag0, 7378));
                (gcsgb = replayContext.mul((here)->BSIM4cdgb, ag0, 7379));
                (gcbgb = replayContext.mul((here)->BSIM4cbgb, ag0, 7380));
                (qgmb = replayContext.mul((pParam)->BSIM4cgbo, vgmb, 7381));
                (qgmid = replayContext.add(replayContext.add(qgdo, qgso, 7382), qgmb, 7383));
                (qbulk = replayContext.sub(qbulk, qgmb, 7384));
                (qdrn = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(qgate, qgmid, 7385), qbulk, 7386), qsrc, 7387)), 7388));
              } else {
                (gcggb = replayContext.mul((replayContext.add(replayContext.add(replayContext.add((here)->BSIM4cggb, cgdo, 7389), cgso, 7390), (pParam)->BSIM4cgbo, 7391)), ag0, 7392));
                (gcgdb = replayContext.mul((replayContext.sub((here)->BSIM4cgsb, cgdo, 7393)), ag0, 7394));
                (gcgsb = replayContext.mul((replayContext.sub((here)->BSIM4cgdb, cgso, 7395)), ag0, 7396));
                (gcgbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcggb, gcgdb, 7397), gcgsb, 7398)), 7399));
                (gcdgb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cbgb, 7400), (here)->BSIM4cdgb, 7401), cgdo, 7402)), 7403), ag0, 7404));
                (gcsgb = replayContext.mul((replayContext.sub((here)->BSIM4cdgb, cgso, 7405)), ag0, 7406));
                (gcbgb = replayContext.mul((replayContext.sub((here)->BSIM4cbgb, (pParam)->BSIM4cgbo, 7407)), ag0, 7408));
                (gcdgmb = (gcsgmb = (gcbgmb = replayContext.literal(0x0.0p+0))));
                (qgb = replayContext.mul((pParam)->BSIM4cgbo, vgb, 7409));
                (qgate = replayContext.add(qgate, replayContext.add(replayContext.add(qgdo, qgso, 7410), qgb, 7411), 7412));
                (qbulk = replayContext.sub(qbulk, qgb, 7413));
                (qdrn = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(qgate, qbulk, 7414), qsrc, 7415)), 7416));
              }
              (gcddb = replayContext.mul((replayContext.sub(replayContext.add((here)->BSIM4capbd, cgdo, 7417), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cbsb, 7418), (here)->BSIM4cdsb, 7419)), 7420)), ag0, 7421));
              (gcdsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cbdb, 7422), (here)->BSIM4cddb, 7423)), 7424), ag0, 7425));
              (gcsdb = replayContext.mul((here)->BSIM4cdsb, ag0, 7426));
              (gcssb = replayContext.mul((replayContext.add(replayContext.add((here)->BSIM4cddb, (here)->BSIM4capbs, 7427), cgso, 7428)), ag0, 7429));
              if ((!(here)->BSIM4rbodyMod)) {
                (gcdbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcdgb, gcddb, 7430), gcdsb, 7431), gcdgmb, 7432)), 7433));
                (gcsbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcsgb, gcsdb, 7434), gcssb, 7435), gcsgmb, 7436)), 7437));
                (gcbdb = replayContext.mul((replayContext.sub((here)->BSIM4cbsb, (here)->BSIM4capbd, 7438)), ag0, 7439));
                (gcbsb = replayContext.mul((replayContext.sub((here)->BSIM4cbdb, (here)->BSIM4capbs, 7440)), ag0, 7441));
                (gcdbdb = replayContext.literal(0x0.0p+0));
                (gcsbsb = replayContext.literal(0x0.0p+0));
              } else {
                (gcdbb = replayContext.add(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcdgb, gcddb, 7442), gcdsb, 7443), gcdgmb, 7444)), 7445), replayContext.mul((here)->BSIM4capbd, ag0, 7446), 7447));
                (gcsbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cddb, (here)->BSIM4cdgb, 7448), (here)->BSIM4cdsb, 7449)), 7450), ag0, 7451));
                (gcbdb = replayContext.mul((here)->BSIM4cbsb, ag0, 7452));
                (gcbsb = replayContext.mul((here)->BSIM4cbdb, ag0, 7453));
                (gcdbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7454), ag0, 7455));
                (gcsbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7456), ag0, 7457));
              }
              (gcbbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcbgb, gcbdb, 7458), gcbsb, 7459), gcbgmb, 7460)), 7461));
              (ggtg = (ggtd = (ggtb = (ggts = replayContext.literal(0x0.0p+0)))));
              (sxpart = replayContext.literal(0x1.999999999999ap-2));
              (dxpart = replayContext.literal(0x1.3333333333333p-1));
              (ddxpart_dVd = (ddxpart_dVg = (ddxpart_dVb = (ddxpart_dVs = replayContext.literal(0x0.0p+0)))));
              (dsxpart_dVd = (dsxpart_dVg = (dsxpart_dVb = (dsxpart_dVs = replayContext.literal(0x0.0p+0)))));
            } else {
              (qcheq = (here)->BSIM4qchqs);
              (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 7462), (here)->BSIM4nf, 7463), (pParam)->BSIM4leffCV, 7464));
              (T0 = (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.scalar(0), 7465) ? replayContext.literal(0x0.0p+0) : replayContext.div(replayContext.mul(qdef, ScalingFactor, 7466), CoxWL, 7467)));
              (ggtg = ((here)->BSIM4gtg = replayContext.mul(T0, (here)->BSIM4gcrgg, 7468)));
              (ggts = ((here)->BSIM4gts = replayContext.mul(T0, (here)->BSIM4gcrgd, 7469)));
              (ggtd = ((here)->BSIM4gtd = replayContext.mul(T0, (here)->BSIM4gcrgs, 7470)));
              (ggtb = ((here)->BSIM4gtb = replayContext.mul(T0, (here)->BSIM4gcrgb, 7471)));
              (gqdef = replayContext.mul(ScalingFactor, ag0, 7472));
              (gcqgb = replayContext.mul((here)->BSIM4cqgb, ag0, 7473));
              (gcqdb = replayContext.mul((here)->BSIM4cqsb, ag0, 7474));
              (gcqsb = replayContext.mul((here)->BSIM4cqdb, ag0, 7475));
              (gcqbb = replayContext.mul((here)->BSIM4cqbb, ag0, 7476));
              if (replayContext.compare(Comparison::lessEqual, replayContext.abs(qcheq, 7477), replayContext.mul(replayContext.literal(0x1.4f8b588e368f1p-17), CoxWL, 7478), 7479)) {
                if (replayContext.compare(Comparison::less, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 7480)) {
                  (sxpart = replayContext.literal(0x1.999999999999ap-2));
                } else                 if (replayContext.compare(Comparison::greater, (model)->BSIM4xpart, replayContext.literal(0x1.0000000000000p-1), 7481)) {
                  (sxpart = replayContext.literal(0x0.0p+0));
                } else {
                  (sxpart = replayContext.literal(0x1.0000000000000p-1));
                }
                (dsxpart_dVd = (dsxpart_dVg = (dsxpart_dVb = (dsxpart_dVs = replayContext.literal(0x0.0p+0)))));
              } else {
                (sxpart = replayContext.div(qdrn, qcheq, 7482));
                (Css = (here)->BSIM4cddb);
                (Cds = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgdb, (here)->BSIM4cddb, 7483), (here)->BSIM4cbdb, 7484)), 7485));
                (dsxpart_dVs = replayContext.div((replayContext.sub(Css, replayContext.mul(sxpart, (replayContext.add(Css, Cds, 7486)), 7487), 7488)), qcheq, 7489));
                (Csg = (here)->BSIM4cdgb);
                (Cdg = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cggb, (here)->BSIM4cdgb, 7490), (here)->BSIM4cbgb, 7491)), 7492));
                (dsxpart_dVg = replayContext.div((replayContext.sub(Csg, replayContext.mul(sxpart, (replayContext.add(Csg, Cdg, 7493)), 7494), 7495)), qcheq, 7496));
                (Csd = (here)->BSIM4cdsb);
                (Cdd = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add((here)->BSIM4cgsb, (here)->BSIM4cdsb, 7497), (here)->BSIM4cbsb, 7498)), 7499));
                (dsxpart_dVd = replayContext.div((replayContext.sub(Csd, replayContext.mul(sxpart, (replayContext.add(Csd, Cdd, 7500)), 7501), 7502)), qcheq, 7503));
                (dsxpart_dVb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(dsxpart_dVd, dsxpart_dVg, 7504), dsxpart_dVs, 7505)), 7506));
              }
              (dxpart = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), sxpart, 7507));
              (ddxpart_dVd = replayContext.sub(replayContext.literal(0), dsxpart_dVd, 7508));
              (ddxpart_dVg = replayContext.sub(replayContext.literal(0), dsxpart_dVg, 7509));
              (ddxpart_dVs = replayContext.sub(replayContext.literal(0), dsxpart_dVs, 7510));
              (ddxpart_dVb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(ddxpart_dVd, ddxpart_dVg, 7511), ddxpart_dVs, 7512)), 7513));
              if (((here)->BSIM4rgateMod == 3)) {
                (gcgmgmb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7514), (pParam)->BSIM4cgbo, 7515)), ag0, 7516));
                (gcgmdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7517), ag0, 7518));
                (gcgmsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7519), ag0, 7520));
                (gcgmbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7521), ag0, 7522));
                (gcdgmb = gcgmdb);
                (gcsgmb = gcgmsb);
                (gcbgmb = gcgmbb);
                (gcdgb = (gcsgb = (gcbgb = replayContext.literal(0x0.0p+0))));
                (gcggb = (gcgdb = (gcgsb = (gcgbb = replayContext.literal(0x0.0p+0)))));
                (qgmb = replayContext.mul((pParam)->BSIM4cgbo, vgmb, 7523));
                (qgmid = replayContext.add(replayContext.add(qgdo, qgso, 7524), qgmb, 7525));
                (qgate = replayContext.literal(0x0.0p+0));
                (qbulk = replayContext.sub(replayContext.literal(0), qgmb, 7526));
                (qdrn = replayContext.sub(replayContext.literal(0), qgdo, 7527));
                (qsrc = replayContext.sub(replayContext.literal(0), qgso, 7528));
              } else {
                (gcggb = replayContext.mul((replayContext.add(replayContext.add(cgdo, cgso, 7529), (pParam)->BSIM4cgbo, 7530)), ag0, 7531));
                (gcgdb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgdo, 7532), ag0, 7533));
                (gcgsb = replayContext.mul(replayContext.sub(replayContext.literal(0), cgso, 7534), ag0, 7535));
                (gcgbb = replayContext.mul(replayContext.sub(replayContext.literal(0), (pParam)->BSIM4cgbo, 7536), ag0, 7537));
                (gcdgb = gcgdb);
                (gcsgb = gcgsb);
                (gcbgb = gcgbb);
                (gcdgmb = (gcsgmb = (gcbgmb = replayContext.literal(0x0.0p+0))));
                (qgb = replayContext.mul((pParam)->BSIM4cgbo, vgb, 7538));
                (qgate = replayContext.add(replayContext.add(qgdo, qgso, 7539), qgb, 7540));
                (qbulk = replayContext.sub(replayContext.literal(0), qgb, 7541));
                (qdrn = replayContext.sub(replayContext.literal(0), qgdo, 7542));
                (qsrc = replayContext.sub(replayContext.literal(0), qgso, 7543));
              }
              (gcddb = replayContext.mul((replayContext.add((here)->BSIM4capbd, cgdo, 7544)), ag0, 7545));
              (gcdsb = (gcsdb = replayContext.literal(0x0.0p+0)));
              (gcssb = replayContext.mul((replayContext.add((here)->BSIM4capbs, cgso, 7546)), ag0, 7547));
              if ((!(here)->BSIM4rbodyMod)) {
                (gcdbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcdgb, gcddb, 7548), gcdgmb, 7549)), 7550));
                (gcsbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gcsgb, gcssb, 7551), gcsgmb, 7552)), 7553));
                (gcbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7554), ag0, 7555));
                (gcbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7556), ag0, 7557));
                (gcdbdb = replayContext.literal(0x0.0p+0));
                (gcsbsb = replayContext.literal(0x0.0p+0));
              } else {
                (gcdbb = (gcsbb = (gcbdb = (gcbsb = replayContext.literal(0x0.0p+0)))));
                (gcdbdb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbd, 7558), ag0, 7559));
                (gcsbsb = replayContext.mul(replayContext.sub(replayContext.literal(0), (here)->BSIM4capbs, 7560), ag0, 7561));
              }
              (gcbbb = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.add(gcbdb, gcbgb, 7562), gcbsb, 7563), gcbgmb, 7564)), 7565));
            }
          }
          if ((here)->BSIM4trnqsMod) {
            ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 25))) = replayContext.mul(qdef, ScalingFactor, 7566));
            if (((ckt)->CKTmode & ((1 << 4))))             ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 25))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 25))));
            (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 25)));
            if (error)             return (error);
          }
          if (ByPass)           goto line860;
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 13))) = qgate);
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 15))) = replayContext.sub(qdrn, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))), 7567));
          ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 28))) = replayContext.sub(qsrc, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))), 7568));
          if (((here)->BSIM4rgateMod == 3))           ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 17))) = qgmid);
          if ((!(here)->BSIM4rbodyMod)) {
            ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 11))) = replayContext.add(replayContext.add(qbulk, (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))), 7569), (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))), 7570));
          } else           ((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 11))) = qbulk);
          if (((ckt)->CKTmode & ((1 << 3)))) {
            goto line1000;
          }
          if ((!ChargeComputationNeeded))           goto line850;
          if (((ckt)->CKTmode & ((1 << 4)))) {
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 11))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 11))));
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 13))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 13))));
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 15))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 15))));
            if (((here)->BSIM4rgateMod == 3))             ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 17))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 17))));
            if ((here)->BSIM4rbodyMod) {
              ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 19))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 19))));
              ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 21))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 21))));
            }
          }
          (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 11)));
          if (error)           return (error);
          (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 13)));
          if (error)           return (error);
          (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 15)));
          if (error)           return (error);
          if (((here)->BSIM4rgateMod == 3)) {
            (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 17)));
            if (error)             return (error);
          }
          if ((here)->BSIM4rbodyMod) {
            (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 19)));
            if (error)             return (error);
            (error = cs_bsim45_integrate(replayContext, ckt, (&geq), (&ceq), replayContext.literal(0x0.0p+0), ((here)->BSIM4states + 21)));
            if (error)             return (error);
          }
          goto line860;
          line850:
            (ceqqg = (ceqqb = (ceqqd = replayContext.literal(0x0.0p+0))));
          (ceqqjd = (ceqqjs = replayContext.literal(0x0.0p+0)));
          (cqcheq = (cqdef = replayContext.literal(0x0.0p+0)));
          (gcdgb = (gcddb = (gcdsb = (gcdbb = replayContext.literal(0x0.0p+0)))));
          (gcsgb = (gcsdb = (gcssb = (gcsbb = replayContext.literal(0x0.0p+0)))));
          (gcggb = (gcgdb = (gcgsb = (gcgbb = replayContext.literal(0x0.0p+0)))));
          (gcbdb = (gcbgb = (gcbsb = (gcbbb = replayContext.literal(0x0.0p+0)))));
          (gcgmgmb = (gcgmdb = (gcgmsb = (gcgmbb = replayContext.literal(0x0.0p+0)))));
          (gcdgmb = (gcsgmb = (gcbgmb = (ceqqgmid = replayContext.literal(0x0.0p+0)))));
          (gcdbdb = (gcsbsb = replayContext.literal(0x0.0p+0)));
          (gqdef = (gcqgb = (gcqdb = (gcqsb = (gcqbb = replayContext.literal(0x0.0p+0))))));
          (ggtg = (ggtd = (ggtb = (ggts = replayContext.literal(0x0.0p+0)))));
          (sxpart = (replayContext.sub(replayContext.literal(0x1.0000000000000p+0), ((dxpart = ((((here)->BSIM4mode > 0)) ? replayContext.literal(0x1.999999999999ap-2) : replayContext.literal(0x1.3333333333333p-1)))), 7571)));
          (ddxpart_dVd = (ddxpart_dVg = (ddxpart_dVb = (ddxpart_dVs = replayContext.literal(0x0.0p+0)))));
          (dsxpart_dVd = (dsxpart_dVg = (dsxpart_dVb = (dsxpart_dVs = replayContext.literal(0x0.0p+0)))));
          if ((here)->BSIM4trnqsMod) {
            (CoxWL = replayContext.mul(replayContext.mul(replayContext.mul((model)->BSIM4coxe, (pParam)->BSIM4weffCV, 7572), (here)->BSIM4nf, 7573), (pParam)->BSIM4leffCV, 7574));
            (T1 = replayContext.div((here)->BSIM4gcrg, CoxWL, 7575));
            ((here)->BSIM4gtau = replayContext.mul(T1, ScalingFactor, 7576));
          } else           ((here)->BSIM4gtau = replayContext.literal(0x0.0p+0));
          goto line900;
          line860:
            (cqgate = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 14))));
          (cqbody = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 12))));
          (cqdrn = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 16))));
          (ceqqg = replayContext.add(replayContext.add(replayContext.sub(cqgate, replayContext.mul(gcggb, vgb, 7577), 7578), replayContext.mul(gcgdb, vbd, 7579), 7580), replayContext.mul(gcgsb, vbs, 7581), 7582));
          (ceqqd = replayContext.add(replayContext.sub(replayContext.add(replayContext.sub(replayContext.sub(cqdrn, replayContext.mul(gcdgb, vgb, 7583), 7584), replayContext.mul(gcdgmb, vgmb, 7585), 7586), replayContext.mul((replayContext.add(gcddb, gcdbdb, 7587)), vbd, 7588), 7589), replayContext.mul(gcdbdb, vbd_jct, 7590), 7591), replayContext.mul(gcdsb, vbs, 7592), 7593));
          (ceqqb = replayContext.add(replayContext.add(replayContext.sub(replayContext.sub(cqbody, replayContext.mul(gcbgb, vgb, 7594), 7595), replayContext.mul(gcbgmb, vgmb, 7596), 7597), replayContext.mul(gcbdb, vbd, 7598), 7599), replayContext.mul(gcbsb, vbs, 7600), 7601));
          if (((here)->BSIM4rgateMod == 3))           (ceqqgmid = replayContext.sub(replayContext.add(replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 18))), replayContext.mul(gcgmdb, vbd, 7602), 7603), replayContext.mul(gcgmsb, vbs, 7604), 7605), replayContext.mul(gcgmgmb, vgmb, 7606), 7607)); else           (ceqqgmid = replayContext.literal(0x0.0p+0));
          if ((here)->BSIM4rbodyMod) {
            (ceqqjs = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 20))), replayContext.mul(gcsbsb, vbs_jct, 7608), 7609));
            (ceqqjd = replayContext.add((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 22))), replayContext.mul(gcdbdb, vbd_jct, 7610), 7611));
          }
          if ((here)->BSIM4trnqsMod) {
            (T0 = replayContext.sub(replayContext.sub(replayContext.mul(ggtg, vgb, 7612), replayContext.mul(ggtd, vbd, 7613), 7614), replayContext.mul(ggts, vbs, 7615), 7616));
            (ceqqg = replayContext.add(ceqqg, T0, 7617));
            (T1 = replayContext.mul(qdef, (here)->BSIM4gtau, 7618));
            (ceqqd = replayContext.sub(ceqqd, replayContext.add(replayContext.mul(dxpart, T0, 7619), replayContext.mul(T1, (replayContext.sub(replayContext.sub(replayContext.mul(ddxpart_dVg, vgb, 7620), replayContext.mul(ddxpart_dVd, vbd, 7621), 7622), replayContext.mul(ddxpart_dVs, vbs, 7623), 7624)), 7625), 7626), 7627));
            (cqdef = replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 26))), replayContext.mul(gqdef, qdef, 7628), 7629));
            (cqcheq = replayContext.add(replayContext.sub((*((((ckt)->CKTstate0 + (here)->BSIM4states) + 24))), (replayContext.sub(replayContext.sub(replayContext.mul(gcqgb, vgb, 7630), replayContext.mul(gcqdb, vbd, 7631), 7632), replayContext.mul(gcqsb, vbs, 7633), 7634)), 7635), T0, 7636));
          }
          if (((ckt)->CKTmode & ((1 << 4)))) {
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 12))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 12))));
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 14))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 14))));
            ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 16))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 16))));
            if (((here)->BSIM4rgateMod == 3))             ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 18))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 18))));
            if ((here)->BSIM4rbodyMod) {
              ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 20))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 20))));
              ((*((((ckt)->CKTstate1 + (here)->BSIM4states) + 22))) = (*((((ckt)->CKTstate0 + (here)->BSIM4states) + 22))));
            }
          }
          line900:
            if (((here)->BSIM4mode >= 0)) {
              (Gm = (here)->BSIM4gm);
              (Gmbs = (here)->BSIM4gmbs);
              (FwdSum = replayContext.add(Gm, Gmbs, 7637));
              (RevSum = replayContext.literal(0x0.0p+0));
              (ceqdrn = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub(cdrain, replayContext.mul((here)->BSIM4gds, vds, 7638), 7639), replayContext.mul(Gm, vgs, 7640), 7641), replayContext.mul(Gmbs, vbs, 7642), 7643)), 7644));
              (ceqbd = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4csub, (here)->BSIM4Igidl, 7645), replayContext.mul((replayContext.add((here)->BSIM4gbds, (here)->BSIM4ggidld, 7646)), vds, 7647), 7648), replayContext.mul((replayContext.add((here)->BSIM4gbgs, (here)->BSIM4ggidlg, 7649)), vgs, 7650), 7651), replayContext.mul((replayContext.add((here)->BSIM4gbbs, (here)->BSIM4ggidlb, 7652)), vbs, 7653), 7654)), 7655));
              (ceqbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4Igisl, replayContext.mul((here)->BSIM4ggisls, vds, 7656), 7657), replayContext.mul((here)->BSIM4ggislg, vgd, 7658), 7659), replayContext.mul((here)->BSIM4ggislb, vbd, 7660), 7661)), 7662));
              (gbbdp = replayContext.sub(replayContext.literal(0), ((here)->BSIM4gbds), 7663));
              (gbbsp = replayContext.add(replayContext.add((here)->BSIM4gbds, (here)->BSIM4gbgs, 7664), (here)->BSIM4gbbs, 7665));
              (gbdpg = (here)->BSIM4gbgs);
              (gbdpdp = (here)->BSIM4gbds);
              (gbdpb = (here)->BSIM4gbbs);
              (gbdpsp = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gbdpg, gbdpdp, 7666), gbdpb, 7667)), 7668));
              (gbspg = replayContext.literal(0x0.0p+0));
              (gbspdp = replayContext.literal(0x0.0p+0));
              (gbspb = replayContext.literal(0x0.0p+0));
              (gbspsp = replayContext.literal(0x0.0p+0));
              if ((model)->BSIM4igcMod) {
                (gIstotg = replayContext.add((here)->BSIM4gIgsg, (here)->BSIM4gIgcsg, 7669));
                (gIstotd = (here)->BSIM4gIgcsd);
                (gIstots = replayContext.add((here)->BSIM4gIgss, (here)->BSIM4gIgcss, 7670));
                (gIstotb = (here)->BSIM4gIgcsb);
                (Istoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4Igs, (here)->BSIM4Igcs, 7671), replayContext.mul(gIstotg, vgs, 7672), 7673), replayContext.mul((here)->BSIM4gIgcsd, vds, 7674), 7675), replayContext.mul((here)->BSIM4gIgcsb, vbs, 7676), 7677)), 7678));
                (gIdtotg = replayContext.add((here)->BSIM4gIgdg, (here)->BSIM4gIgcdg, 7679));
                (gIdtotd = replayContext.add((here)->BSIM4gIgdd, (here)->BSIM4gIgcdd, 7680));
                (gIdtots = (here)->BSIM4gIgcds);
                (gIdtotb = (here)->BSIM4gIgcdb);
                (Idtoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4Igd, (here)->BSIM4Igcd, 7681), replayContext.mul((here)->BSIM4gIgdg, vgd, 7682), 7683), replayContext.mul((here)->BSIM4gIgcdg, vgs, 7684), 7685), replayContext.mul((here)->BSIM4gIgcdd, vds, 7686), 7687), replayContext.mul((here)->BSIM4gIgcdb, vbs, 7688), 7689)), 7690));
              } else {
                (gIstotg = (gIstotd = (gIstots = (gIstotb = (Istoteq = replayContext.literal(0x0.0p+0))))));
                (gIdtotg = (gIdtotd = (gIdtots = (gIdtotb = (Idtoteq = replayContext.literal(0x0.0p+0))))));
              }
              if ((model)->BSIM4igbMod) {
                (gIbtotg = (here)->BSIM4gIgbg);
                (gIbtotd = (here)->BSIM4gIgbd);
                (gIbtots = (here)->BSIM4gIgbs);
                (gIbtotb = (here)->BSIM4gIgbb);
                (Ibtoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub((here)->BSIM4Igb, replayContext.mul((here)->BSIM4gIgbg, vgs, 7691), 7692), replayContext.mul((here)->BSIM4gIgbd, vds, 7693), 7694), replayContext.mul((here)->BSIM4gIgbb, vbs, 7695), 7696)), 7697));
              } else               (gIbtotg = (gIbtotd = (gIbtots = (gIbtotb = (Ibtoteq = replayContext.literal(0x0.0p+0))))));
              if (((((model)->BSIM4igcMod != 0)) || (((model)->BSIM4igbMod != 0)))) {
                (gIgtotg = replayContext.add(replayContext.add(gIstotg, gIdtotg, 7698), gIbtotg, 7699));
                (gIgtotd = replayContext.add(replayContext.add(gIstotd, gIdtotd, 7700), gIbtotd, 7701));
                (gIgtots = replayContext.add(replayContext.add(gIstots, gIdtots, 7702), gIbtots, 7703));
                (gIgtotb = replayContext.add(replayContext.add(gIstotb, gIdtotb, 7704), gIbtotb, 7705));
                (Igtoteq = replayContext.add(replayContext.add(Istoteq, Idtoteq, 7706), Ibtoteq, 7707));
              } else               (gIgtotg = (gIgtotd = (gIgtots = (gIgtotb = (Igtoteq = replayContext.literal(0x0.0p+0))))));
              if (((here)->BSIM4rgateMod == 2))               (T0 = replayContext.sub(vges, vgs, 7708)); else               if (((here)->BSIM4rgateMod == 3))               (T0 = replayContext.sub(vgms, vgs, 7709));
              if (((here)->BSIM4rgateMod > 1)) {
                (gcrgd = replayContext.mul((here)->BSIM4gcrgd, T0, 7710));
                (gcrgg = replayContext.mul((here)->BSIM4gcrgg, T0, 7711));
                (gcrgs = replayContext.mul((here)->BSIM4gcrgs, T0, 7712));
                (gcrgb = replayContext.mul((here)->BSIM4gcrgb, T0, 7713));
                (ceqgcrg = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(replayContext.mul(gcrgd, vds, 7714), replayContext.mul(gcrgg, vgs, 7715), 7716), replayContext.mul(gcrgb, vbs, 7717), 7718)), 7719));
                (gcrgg = replayContext.sub(gcrgg, (here)->BSIM4gcrg, 7720));
                (gcrg = (here)->BSIM4gcrg);
              } else               (ceqgcrg = (gcrg = (gcrgd = (gcrgg = (gcrgs = (gcrgb = replayContext.literal(0x0.0p+0)))))));
            } else {
              (Gm = replayContext.sub(replayContext.literal(0), (here)->BSIM4gm, 7721));
              (Gmbs = replayContext.sub(replayContext.literal(0), (here)->BSIM4gmbs, 7722));
              (FwdSum = replayContext.literal(0x0.0p+0));
              (RevSum = replayContext.sub(replayContext.literal(0), (replayContext.add(Gm, Gmbs, 7723)), 7724));
              (ceqdrn = replayContext.mul(replayContext.scalar((-(model)->BSIM4type)), (replayContext.add(replayContext.add(replayContext.add(cdrain, replayContext.mul((here)->BSIM4gds, vds, 7725), 7726), replayContext.mul(Gm, vgd, 7727), 7728), replayContext.mul(Gmbs, vbd, 7729), 7730)), 7731));
              (ceqbs = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.add(replayContext.add((here)->BSIM4csub, (here)->BSIM4Igisl, 7732), replayContext.mul((replayContext.add((here)->BSIM4gbds, (here)->BSIM4ggisls, 7733)), vds, 7734), 7735), replayContext.mul((replayContext.add((here)->BSIM4gbgs, (here)->BSIM4ggislg, 7736)), vgd, 7737), 7738), replayContext.mul((replayContext.add((here)->BSIM4gbbs, (here)->BSIM4ggislb, 7739)), vbd, 7740), 7741)), 7742));
              (ceqbd = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.sub(replayContext.sub((here)->BSIM4Igidl, replayContext.mul((here)->BSIM4ggidld, vds, 7743), 7744), replayContext.mul((here)->BSIM4ggidlg, vgs, 7745), 7746), replayContext.mul((here)->BSIM4ggidlb, vbs, 7747), 7748)), 7749));
              (gbbsp = replayContext.sub(replayContext.literal(0), ((here)->BSIM4gbds), 7750));
              (gbbdp = replayContext.add(replayContext.add((here)->BSIM4gbds, (here)->BSIM4gbgs, 7751), (here)->BSIM4gbbs, 7752));
              (gbdpg = replayContext.literal(0x0.0p+0));
              (gbdpsp = replayContext.literal(0x0.0p+0));
              (gbdpb = replayContext.literal(0x0.0p+0));
              (gbdpdp = replayContext.literal(0x0.0p+0));
              (gbspg = (here)->BSIM4gbgs);
              (gbspsp = (here)->BSIM4gbds);
              (gbspb = (here)->BSIM4gbbs);
              (gbspdp = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.add(gbspg, gbspsp, 7753), gbspb, 7754)), 7755));
              if ((model)->BSIM4igcMod) {
                (gIstotg = replayContext.add((here)->BSIM4gIgsg, (here)->BSIM4gIgcdg, 7756));
                (gIstotd = (here)->BSIM4gIgcds);
                (gIstots = replayContext.add((here)->BSIM4gIgss, (here)->BSIM4gIgcdd, 7757));
                (gIstotb = (here)->BSIM4gIgcdb);
                (Istoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.add(replayContext.sub(replayContext.sub(replayContext.add((here)->BSIM4Igs, (here)->BSIM4Igcd, 7758), replayContext.mul((here)->BSIM4gIgsg, vgs, 7759), 7760), replayContext.mul((here)->BSIM4gIgcdg, vgd, 7761), 7762), replayContext.mul((here)->BSIM4gIgcdd, vds, 7763), 7764), replayContext.mul((here)->BSIM4gIgcdb, vbd, 7765), 7766)), 7767));
                (gIdtotg = replayContext.add((here)->BSIM4gIgdg, (here)->BSIM4gIgcsg, 7768));
                (gIdtotd = replayContext.add((here)->BSIM4gIgdd, (here)->BSIM4gIgcss, 7769));
                (gIdtots = (here)->BSIM4gIgcsd);
                (gIdtotb = (here)->BSIM4gIgcsb);
                (Idtoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.add(replayContext.sub(replayContext.add((here)->BSIM4Igd, (here)->BSIM4Igcs, 7770), replayContext.mul((replayContext.add((here)->BSIM4gIgdg, (here)->BSIM4gIgcsg, 7771)), vgd, 7772), 7773), replayContext.mul((here)->BSIM4gIgcsd, vds, 7774), 7775), replayContext.mul((here)->BSIM4gIgcsb, vbd, 7776), 7777)), 7778));
              } else {
                (gIstotg = (gIstotd = (gIstots = (gIstotb = (Istoteq = replayContext.literal(0x0.0p+0))))));
                (gIdtotg = (gIdtotd = (gIdtots = (gIdtotb = (Idtoteq = replayContext.literal(0x0.0p+0))))));
              }
              if ((model)->BSIM4igbMod) {
                (gIbtotg = (here)->BSIM4gIgbg);
                (gIbtotd = (here)->BSIM4gIgbs);
                (gIbtots = (here)->BSIM4gIgbd);
                (gIbtotb = (here)->BSIM4gIgbb);
                (Ibtoteq = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.sub(replayContext.add(replayContext.sub((here)->BSIM4Igb, replayContext.mul((here)->BSIM4gIgbg, vgd, 7779), 7780), replayContext.mul((here)->BSIM4gIgbd, vds, 7781), 7782), replayContext.mul((here)->BSIM4gIgbb, vbd, 7783), 7784)), 7785));
              } else               (gIbtotg = (gIbtotd = (gIbtots = (gIbtotb = (Ibtoteq = replayContext.literal(0x0.0p+0))))));
              if (((((model)->BSIM4igcMod != 0)) || (((model)->BSIM4igbMod != 0)))) {
                (gIgtotg = replayContext.add(replayContext.add(gIstotg, gIdtotg, 7786), gIbtotg, 7787));
                (gIgtotd = replayContext.add(replayContext.add(gIstotd, gIdtotd, 7788), gIbtotd, 7789));
                (gIgtots = replayContext.add(replayContext.add(gIstots, gIdtots, 7790), gIbtots, 7791));
                (gIgtotb = replayContext.add(replayContext.add(gIstotb, gIdtotb, 7792), gIbtotb, 7793));
                (Igtoteq = replayContext.add(replayContext.add(Istoteq, Idtoteq, 7794), Ibtoteq, 7795));
              } else               (gIgtotg = (gIgtotd = (gIgtots = (gIgtotb = (Igtoteq = replayContext.literal(0x0.0p+0))))));
              if (((here)->BSIM4rgateMod == 2))               (T0 = replayContext.sub(vges, vgs, 7796)); else               if (((here)->BSIM4rgateMod == 3))               (T0 = replayContext.sub(vgms, vgs, 7797));
              if (((here)->BSIM4rgateMod > 1)) {
                (gcrgd = replayContext.mul((here)->BSIM4gcrgs, T0, 7798));
                (gcrgg = replayContext.mul((here)->BSIM4gcrgg, T0, 7799));
                (gcrgs = replayContext.mul((here)->BSIM4gcrgd, T0, 7800));
                (gcrgb = replayContext.mul((here)->BSIM4gcrgb, T0, 7801));
                (ceqgcrg = replayContext.sub(replayContext.literal(0), (replayContext.add(replayContext.sub(replayContext.mul(gcrgg, vgd, 7802), replayContext.mul(gcrgs, vds, 7803), 7804), replayContext.mul(gcrgb, vbd, 7805), 7806)), 7807));
                (gcrgg = replayContext.sub(gcrgg, (here)->BSIM4gcrg, 7808));
                (gcrg = (here)->BSIM4gcrg);
              } else               (ceqgcrg = (gcrg = (gcrgd = (gcrgg = (gcrgs = (gcrgb = replayContext.literal(0x0.0p+0)))))));
            }
          if (((model)->BSIM4rdsMod == 1)) {
            (ceqgstot = replayContext.mul(replayContext.scalar((model)->BSIM4type), (replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4gstotd, vds, 7809), replayContext.mul((here)->BSIM4gstotg, vgs, 7810), 7811), replayContext.mul((here)->BSIM4gstotb, vbs, 7812), 7813)), 7814));
            (gstot = (here)->BSIM4gstot);
            (gstotd = (here)->BSIM4gstotd);
            (gstotg = (here)->BSIM4gstotg);
            (gstots = replayContext.sub((here)->BSIM4gstots, gstot, 7815));
            (gstotb = (here)->BSIM4gstotb);
            (ceqgdtot = replayContext.mul(replayContext.scalar((-(model)->BSIM4type)), (replayContext.add(replayContext.add(replayContext.mul((here)->BSIM4gdtotd, vds, 7816), replayContext.mul((here)->BSIM4gdtotg, vgs, 7817), 7818), replayContext.mul((here)->BSIM4gdtotb, vbs, 7819), 7820)), 7821));
            (gdtot = (here)->BSIM4gdtot);
            (gdtotd = replayContext.sub((here)->BSIM4gdtotd, gdtot, 7822));
            (gdtotg = (here)->BSIM4gdtotg);
            (gdtots = (here)->BSIM4gdtots);
            (gdtotb = (here)->BSIM4gdtotb);
          } else {
            (gstot = (gstotd = (gstotg = (gstots = (gstotb = (ceqgstot = replayContext.literal(0x0.0p+0)))))));
            (gdtot = (gdtotd = (gdtotg = (gdtots = (gdtotb = (ceqgdtot = replayContext.literal(0x0.0p+0)))))));
          }
          if (((model)->BSIM4type > 0)) {
            (ceqjs = (replayContext.sub((here)->BSIM4cbs, replayContext.mul((here)->BSIM4gbs, vbs_jct, 7823), 7824)));
            (ceqjd = (replayContext.sub((here)->BSIM4cbd, replayContext.mul((here)->BSIM4gbd, vbd_jct, 7825), 7826)));
          } else {
            (ceqjs = replayContext.sub(replayContext.literal(0), (replayContext.sub((here)->BSIM4cbs, replayContext.mul((here)->BSIM4gbs, vbs_jct, 7827), 7828)), 7829));
            (ceqjd = replayContext.sub(replayContext.literal(0), (replayContext.sub((here)->BSIM4cbd, replayContext.mul((here)->BSIM4gbd, vbd_jct, 7830), 7831)), 7832));
            (ceqqg = replayContext.sub(replayContext.literal(0), ceqqg, 7833));
            (ceqqd = replayContext.sub(replayContext.literal(0), ceqqd, 7834));
            (ceqqb = replayContext.sub(replayContext.literal(0), ceqqb, 7835));
            (ceqgcrg = replayContext.sub(replayContext.literal(0), ceqgcrg, 7836));
            if ((here)->BSIM4trnqsMod) {
              (cqdef = replayContext.sub(replayContext.literal(0), cqdef, 7837));
              (cqcheq = replayContext.sub(replayContext.literal(0), cqcheq, 7838));
            }
            if ((here)->BSIM4rbodyMod) {
              (ceqqjs = replayContext.sub(replayContext.literal(0), ceqqjs, 7839));
              (ceqqjd = replayContext.sub(replayContext.literal(0), ceqqjd, 7840));
            }
            if (((here)->BSIM4rgateMod == 3))             (ceqqgmid = replayContext.sub(replayContext.literal(0), ceqqgmid, 7841));
          }
          (((*(((ckt)->CKTrhs + (here)->BSIM4dNodePrime))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4dNodePrime))), (replayContext.add(replayContext.sub(replayContext.sub(replayContext.add(replayContext.sub(ceqjd, ceqbd, 7842), ceqgdtot, 7843), ceqdrn, 7844), ceqqd, 7845), Idtoteq, 7846)), 7847)));
          (((*(((ckt)->CKTrhs + (here)->BSIM4gNodePrime))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4gNodePrime))), replayContext.add(replayContext.sub(ceqqg, ceqgcrg, 7848), Igtoteq, 7849), 7850)));
          if (((here)->BSIM4rgateMod == 2))           (((*(((ckt)->CKTrhs + (here)->BSIM4gNodeExt))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4gNodeExt))), ceqgcrg, 7851))); else           if (((here)->BSIM4rgateMod == 3))           (((*(((ckt)->CKTrhs + (here)->BSIM4gNodeMid))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4gNodeMid))), replayContext.add(ceqqgmid, ceqgcrg, 7852), 7853)));
          if ((!(here)->BSIM4rbodyMod)) {
            (((*(((ckt)->CKTrhs + (here)->BSIM4bNodePrime))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4bNodePrime))), (replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(ceqbd, ceqbs, 7854), ceqjd, 7855), ceqjs, 7856), ceqqb, 7857), Ibtoteq, 7858)), 7859)));
            (((*(((ckt)->CKTrhs + (here)->BSIM4sNodePrime))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4sNodePrime))), (replayContext.add(replayContext.sub(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.sub(ceqdrn, ceqbs, 7860), ceqjs, 7861), ceqqg, 7862), ceqqb, 7863), ceqqd, 7864), ceqqgmid, 7865), ceqgstot, 7866), Istoteq, 7867)), 7868)));
          } else {
            (((*(((ckt)->CKTrhs + (here)->BSIM4dbNode))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4dbNode))), (replayContext.add(ceqjd, ceqqjd, 7869)), 7870)));
            (((*(((ckt)->CKTrhs + (here)->BSIM4bNodePrime))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4bNodePrime))), (replayContext.add(replayContext.sub(replayContext.add(ceqbd, ceqbs, 7871), ceqqb, 7872), Ibtoteq, 7873)), 7874)));
            (((*(((ckt)->CKTrhs + (here)->BSIM4sbNode))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4sbNode))), (replayContext.add(ceqjs, ceqqjs, 7875)), 7876)));
            (((*(((ckt)->CKTrhs + (here)->BSIM4sNodePrime))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4sNodePrime))), (replayContext.add(replayContext.sub(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.sub(ceqdrn, ceqbs, 7877), ceqjs, 7878), ceqqd, 7879), ceqqg, 7880), ceqqb, 7881), ceqqjd, 7882), ceqqjs, 7883), ceqqgmid, 7884), ceqgstot, 7885), Istoteq, 7886)), 7887)));
          }
          if ((model)->BSIM4rdsMod) {
            (((*(((ckt)->CKTrhs + (here)->BSIM4dNode))) = replayContext.sub((*(((ckt)->CKTrhs + (here)->BSIM4dNode))), ceqgdtot, 7888)));
            (((*(((ckt)->CKTrhs + (here)->BSIM4sNode))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4sNode))), ceqgstot, 7889)));
          }
          if ((here)->BSIM4trnqsMod)           ((*(((ckt)->CKTrhs + (here)->BSIM4qNode))) = replayContext.add((*(((ckt)->CKTrhs + (here)->BSIM4qNode))), (replayContext.sub(cqcheq, cqdef, 7890)), 7891));
          if ((!(here)->BSIM4rbodyMod)) {
            (gjbd = (here)->BSIM4gbd);
            (gjbs = (here)->BSIM4gbs);
          } else           (gjbd = (gjbs = replayContext.literal(0x0.0p+0)));
          if ((!(model)->BSIM4rdsMod)) {
            (gdpr = (here)->BSIM4drainConductance);
            (gspr = (here)->BSIM4sourceConductance);
          } else           (gdpr = (gspr = replayContext.literal(0x0.0p+0)));
          (geltd = (here)->BSIM4grgeltd);
          (T1 = replayContext.mul(qdef, (here)->BSIM4gtau, 7892));
          if (((here)->BSIM4rgateMod == 1)) {
            (((*((here)->BSIM4GEgePtr)) = replayContext.add((*((here)->BSIM4GEgePtr)), geltd, 7893)));
            (((*((here)->BSIM4GPgePtr)) = replayContext.sub((*((here)->BSIM4GPgePtr)), geltd, 7894)));
            (((*((here)->BSIM4GEgpPtr)) = replayContext.sub((*((here)->BSIM4GEgpPtr)), geltd, 7895)));
            (((*((here)->BSIM4GPgpPtr)) = replayContext.add((*((here)->BSIM4GPgpPtr)), replayContext.add(replayContext.sub(replayContext.add(gcggb, geltd, 7896), ggtg, 7897), gIgtotg, 7898), 7899)));
            (((*((here)->BSIM4GPdpPtr)) = replayContext.add((*((here)->BSIM4GPdpPtr)), replayContext.add(replayContext.sub(gcgdb, ggtd, 7900), gIgtotd, 7901), 7902)));
            (((*((here)->BSIM4GPspPtr)) = replayContext.add((*((here)->BSIM4GPspPtr)), replayContext.add(replayContext.sub(gcgsb, ggts, 7903), gIgtots, 7904), 7905)));
            (((*((here)->BSIM4GPbpPtr)) = replayContext.add((*((here)->BSIM4GPbpPtr)), replayContext.add(replayContext.sub(gcgbb, ggtb, 7906), gIgtotb, 7907), 7908)));
          } else           if (((here)->BSIM4rgateMod == 2)) {
            (((*((here)->BSIM4GEgePtr)) = replayContext.add((*((here)->BSIM4GEgePtr)), gcrg, 7909)));
            (((*((here)->BSIM4GEgpPtr)) = replayContext.add((*((here)->BSIM4GEgpPtr)), gcrgg, 7910)));
            (((*((here)->BSIM4GEdpPtr)) = replayContext.add((*((here)->BSIM4GEdpPtr)), gcrgd, 7911)));
            (((*((here)->BSIM4GEspPtr)) = replayContext.add((*((here)->BSIM4GEspPtr)), gcrgs, 7912)));
            (((*((here)->BSIM4GEbpPtr)) = replayContext.add((*((here)->BSIM4GEbpPtr)), gcrgb, 7913)));
            (((*((here)->BSIM4GPgePtr)) = replayContext.sub((*((here)->BSIM4GPgePtr)), gcrg, 7914)));
            (((*((here)->BSIM4GPgpPtr)) = replayContext.add((*((here)->BSIM4GPgpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcggb, gcrgg, 7915), ggtg, 7916), gIgtotg, 7917), 7918)));
            (((*((here)->BSIM4GPdpPtr)) = replayContext.add((*((here)->BSIM4GPdpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgdb, gcrgd, 7919), ggtd, 7920), gIgtotd, 7921), 7922)));
            (((*((here)->BSIM4GPspPtr)) = replayContext.add((*((here)->BSIM4GPspPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgsb, gcrgs, 7923), ggts, 7924), gIgtots, 7925), 7926)));
            (((*((here)->BSIM4GPbpPtr)) = replayContext.add((*((here)->BSIM4GPbpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgbb, gcrgb, 7927), ggtb, 7928), gIgtotb, 7929), 7930)));
          } else           if (((here)->BSIM4rgateMod == 3)) {
            (((*((here)->BSIM4GEgePtr)) = replayContext.add((*((here)->BSIM4GEgePtr)), geltd, 7931)));
            (((*((here)->BSIM4GEgmPtr)) = replayContext.sub((*((here)->BSIM4GEgmPtr)), geltd, 7932)));
            (((*((here)->BSIM4GMgePtr)) = replayContext.sub((*((here)->BSIM4GMgePtr)), geltd, 7933)));
            (((*((here)->BSIM4GMgmPtr)) = replayContext.add((*((here)->BSIM4GMgmPtr)), replayContext.add(replayContext.add(geltd, gcrg, 7934), gcgmgmb, 7935), 7936)));
            (((*((here)->BSIM4GMdpPtr)) = replayContext.add((*((here)->BSIM4GMdpPtr)), replayContext.add(gcrgd, gcgmdb, 7937), 7938)));
            (((*((here)->BSIM4GMgpPtr)) = replayContext.add((*((here)->BSIM4GMgpPtr)), gcrgg, 7939)));
            (((*((here)->BSIM4GMspPtr)) = replayContext.add((*((here)->BSIM4GMspPtr)), replayContext.add(gcrgs, gcgmsb, 7940), 7941)));
            (((*((here)->BSIM4GMbpPtr)) = replayContext.add((*((here)->BSIM4GMbpPtr)), replayContext.add(gcrgb, gcgmbb, 7942), 7943)));
            (((*((here)->BSIM4DPgmPtr)) = replayContext.add((*((here)->BSIM4DPgmPtr)), gcdgmb, 7944)));
            (((*((here)->BSIM4GPgmPtr)) = replayContext.sub((*((here)->BSIM4GPgmPtr)), gcrg, 7945)));
            (((*((here)->BSIM4SPgmPtr)) = replayContext.add((*((here)->BSIM4SPgmPtr)), gcsgmb, 7946)));
            (((*((here)->BSIM4BPgmPtr)) = replayContext.add((*((here)->BSIM4BPgmPtr)), gcbgmb, 7947)));
            (((*((here)->BSIM4GPgpPtr)) = replayContext.add((*((here)->BSIM4GPgpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcggb, gcrgg, 7948), ggtg, 7949), gIgtotg, 7950), 7951)));
            (((*((here)->BSIM4GPdpPtr)) = replayContext.add((*((here)->BSIM4GPdpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgdb, gcrgd, 7952), ggtd, 7953), gIgtotd, 7954), 7955)));
            (((*((here)->BSIM4GPspPtr)) = replayContext.add((*((here)->BSIM4GPspPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgsb, gcrgs, 7956), ggts, 7957), gIgtots, 7958), 7959)));
            (((*((here)->BSIM4GPbpPtr)) = replayContext.add((*((here)->BSIM4GPbpPtr)), replayContext.add(replayContext.sub(replayContext.sub(gcgbb, gcrgb, 7960), ggtb, 7961), gIgtotb, 7962), 7963)));
          } else {
            (((*((here)->BSIM4GPgpPtr)) = replayContext.add((*((here)->BSIM4GPgpPtr)), replayContext.add(replayContext.sub(gcggb, ggtg, 7964), gIgtotg, 7965), 7966)));
            (((*((here)->BSIM4GPdpPtr)) = replayContext.add((*((here)->BSIM4GPdpPtr)), replayContext.add(replayContext.sub(gcgdb, ggtd, 7967), gIgtotd, 7968), 7969)));
            (((*((here)->BSIM4GPspPtr)) = replayContext.add((*((here)->BSIM4GPspPtr)), replayContext.add(replayContext.sub(gcgsb, ggts, 7970), gIgtots, 7971), 7972)));
            (((*((here)->BSIM4GPbpPtr)) = replayContext.add((*((here)->BSIM4GPbpPtr)), replayContext.add(replayContext.sub(gcgbb, ggtb, 7973), gIgtotb, 7974), 7975)));
          }
          if ((model)->BSIM4rdsMod) {
            (((*((here)->BSIM4DgpPtr)) = replayContext.add((*((here)->BSIM4DgpPtr)), gdtotg, 7976)));
            (((*((here)->BSIM4DspPtr)) = replayContext.add((*((here)->BSIM4DspPtr)), gdtots, 7977)));
            (((*((here)->BSIM4DbpPtr)) = replayContext.add((*((here)->BSIM4DbpPtr)), gdtotb, 7978)));
            (((*((here)->BSIM4SdpPtr)) = replayContext.add((*((here)->BSIM4SdpPtr)), gstotd, 7979)));
            (((*((here)->BSIM4SgpPtr)) = replayContext.add((*((here)->BSIM4SgpPtr)), gstotg, 7980)));
            (((*((here)->BSIM4SbpPtr)) = replayContext.add((*((here)->BSIM4SbpPtr)), gstotb, 7981)));
          }
          (((*((here)->BSIM4DPdpPtr)) = replayContext.add((*((here)->BSIM4DPdpPtr)), replayContext.sub(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.sub(replayContext.add(replayContext.add(replayContext.add(gdpr, (here)->BSIM4gds, 7982), (here)->BSIM4gbd, 7983), replayContext.mul(T1, ddxpart_dVd, 7984), 7985), gdtotd, 7986), RevSum, 7987), gcddb, 7988), gbdpdp, 7989), replayContext.mul(dxpart, ggtd, 7990), 7991), gIdtotd, 7992), 7993)));
          (((*((here)->BSIM4DPdPtr)) = replayContext.sub((*((here)->BSIM4DPdPtr)), replayContext.add(gdpr, gdtot, 7994), 7995)));
          (((*((here)->BSIM4DPgpPtr)) = replayContext.add((*((here)->BSIM4DPgpPtr)), replayContext.add(replayContext.add(replayContext.sub(replayContext.add(replayContext.sub(replayContext.add(Gm, gcdgb, 7996), gdtotg, 7997), gbdpg, 7998), gIdtotg, 7999), replayContext.mul(dxpart, ggtg, 8000), 8001), replayContext.mul(T1, ddxpart_dVg, 8002), 8003), 8004)));
          (((*((here)->BSIM4DPspPtr)) = replayContext.sub((*((here)->BSIM4DPspPtr)), replayContext.sub(replayContext.sub(replayContext.add(replayContext.sub(replayContext.add(replayContext.sub(replayContext.add((here)->BSIM4gds, gdtots, 8005), replayContext.mul(dxpart, ggts, 8006), 8007), gIdtots, 8008), replayContext.mul(T1, ddxpart_dVs, 8009), 8010), FwdSum, 8011), gcdsb, 8012), gbdpsp, 8013), 8014)));
          (((*((here)->BSIM4DPbpPtr)) = replayContext.sub((*((here)->BSIM4DPbpPtr)), replayContext.sub(replayContext.sub(replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(gjbd, gdtotb, 8015), Gmbs, 8016), gcdbb, 8017), gbdpb, 8018), gIdtotb, 8019), replayContext.mul(T1, ddxpart_dVb, 8020), 8021), replayContext.mul(dxpart, ggtb, 8022), 8023), 8024)));
          (((*((here)->BSIM4DdpPtr)) = replayContext.sub((*((here)->BSIM4DdpPtr)), replayContext.sub(gdpr, gdtotd, 8025), 8026)));
          (((*((here)->BSIM4DdPtr)) = replayContext.add((*((here)->BSIM4DdPtr)), replayContext.add(gdpr, gdtot, 8027), 8028)));
          (((*((here)->BSIM4SPdpPtr)) = replayContext.sub((*((here)->BSIM4SPdpPtr)), replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(replayContext.add((here)->BSIM4gds, gstotd, 8029), RevSum, 8030), gcsdb, 8031), gbspdp, 8032), replayContext.mul(T1, dsxpart_dVd, 8033), 8034), replayContext.mul(sxpart, ggtd, 8035), 8036), gIstotd, 8037), 8038)));
          (((*((here)->BSIM4SPgpPtr)) = replayContext.add((*((here)->BSIM4SPgpPtr)), replayContext.sub(replayContext.add(replayContext.add(replayContext.add(replayContext.sub(replayContext.sub(gcsgb, Gm, 8039), gstotg, 8040), gbspg, 8041), replayContext.mul(sxpart, ggtg, 8042), 8043), replayContext.mul(T1, dsxpart_dVg, 8044), 8045), gIstotg, 8046), 8047)));
          (((*((here)->BSIM4SPspPtr)) = replayContext.add((*((here)->BSIM4SPspPtr)), replayContext.sub(replayContext.add(replayContext.add(replayContext.add(replayContext.add(replayContext.sub(replayContext.add(replayContext.add(replayContext.add(gspr, (here)->BSIM4gds, 8048), (here)->BSIM4gbs, 8049), replayContext.mul(T1, dsxpart_dVs, 8050), 8051), gstots, 8052), FwdSum, 8053), gcssb, 8054), gbspsp, 8055), replayContext.mul(sxpart, ggts, 8056), 8057), gIstots, 8058), 8059)));
          (((*((here)->BSIM4SPsPtr)) = replayContext.sub((*((here)->BSIM4SPsPtr)), replayContext.add(gspr, gstot, 8060), 8061)));
          (((*((here)->BSIM4SPbpPtr)) = replayContext.sub((*((here)->BSIM4SPbpPtr)), replayContext.add(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(gjbs, gstotb, 8062), Gmbs, 8063), gcsbb, 8064), gbspb, 8065), replayContext.mul(sxpart, ggtb, 8066), 8067), replayContext.mul(T1, dsxpart_dVb, 8068), 8069), gIstotb, 8070), 8071)));
          (((*((here)->BSIM4SspPtr)) = replayContext.sub((*((here)->BSIM4SspPtr)), replayContext.sub(gspr, gstots, 8072), 8073)));
          (((*((here)->BSIM4SsPtr)) = replayContext.add((*((here)->BSIM4SsPtr)), replayContext.add(gspr, gstot, 8074), 8075)));
          (((*((here)->BSIM4BPdpPtr)) = replayContext.add((*((here)->BSIM4BPdpPtr)), replayContext.sub(replayContext.add(replayContext.sub(gcbdb, gjbd, 8076), gbbdp, 8077), gIbtotd, 8078), 8079)));
          (((*((here)->BSIM4BPgpPtr)) = replayContext.add((*((here)->BSIM4BPgpPtr)), replayContext.sub(replayContext.sub(gcbgb, (here)->BSIM4gbgs, 8080), gIbtotg, 8081), 8082)));
          (((*((here)->BSIM4BPspPtr)) = replayContext.add((*((here)->BSIM4BPspPtr)), replayContext.sub(replayContext.add(replayContext.sub(gcbsb, gjbs, 8083), gbbsp, 8084), gIbtots, 8085), 8086)));
          (((*((here)->BSIM4BPbpPtr)) = replayContext.add((*((here)->BSIM4BPbpPtr)), replayContext.sub(replayContext.sub(replayContext.add(replayContext.add(gjbd, gjbs, 8087), gcbbb, 8088), (here)->BSIM4gbbs, 8089), gIbtotb, 8090), 8091)));
          (ggidld = (here)->BSIM4ggidld);
          (ggidlg = (here)->BSIM4ggidlg);
          (ggidlb = (here)->BSIM4ggidlb);
          (ggislg = (here)->BSIM4ggislg);
          (ggisls = (here)->BSIM4ggisls);
          (ggislb = (here)->BSIM4ggislb);
          (((*((here)->BSIM4DPdpPtr)) = replayContext.add((*((here)->BSIM4DPdpPtr)), ggidld, 8092)));
          (((*((here)->BSIM4DPgpPtr)) = replayContext.add((*((here)->BSIM4DPgpPtr)), ggidlg, 8093)));
          (((*((here)->BSIM4DPspPtr)) = replayContext.sub((*((here)->BSIM4DPspPtr)), (replayContext.add(replayContext.add(ggidlg, ggidld, 8094), ggidlb, 8095)), 8096)));
          (((*((here)->BSIM4DPbpPtr)) = replayContext.add((*((here)->BSIM4DPbpPtr)), ggidlb, 8097)));
          (((*((here)->BSIM4BPdpPtr)) = replayContext.sub((*((here)->BSIM4BPdpPtr)), ggidld, 8098)));
          (((*((here)->BSIM4BPgpPtr)) = replayContext.sub((*((here)->BSIM4BPgpPtr)), ggidlg, 8099)));
          (((*((here)->BSIM4BPspPtr)) = replayContext.add((*((here)->BSIM4BPspPtr)), (replayContext.add(replayContext.add(ggidlg, ggidld, 8100), ggidlb, 8101)), 8102)));
          (((*((here)->BSIM4BPbpPtr)) = replayContext.sub((*((here)->BSIM4BPbpPtr)), ggidlb, 8103)));
          (((*((here)->BSIM4SPdpPtr)) = replayContext.sub((*((here)->BSIM4SPdpPtr)), (replayContext.add(replayContext.add(ggisls, ggislg, 8104), ggislb, 8105)), 8106)));
          (((*((here)->BSIM4SPgpPtr)) = replayContext.add((*((here)->BSIM4SPgpPtr)), ggislg, 8107)));
          (((*((here)->BSIM4SPspPtr)) = replayContext.add((*((here)->BSIM4SPspPtr)), ggisls, 8108)));
          (((*((here)->BSIM4SPbpPtr)) = replayContext.add((*((here)->BSIM4SPbpPtr)), ggislb, 8109)));
          (((*((here)->BSIM4BPdpPtr)) = replayContext.add((*((here)->BSIM4BPdpPtr)), (replayContext.add(replayContext.add(ggislg, ggisls, 8110), ggislb, 8111)), 8112)));
          (((*((here)->BSIM4BPgpPtr)) = replayContext.sub((*((here)->BSIM4BPgpPtr)), ggislg, 8113)));
          (((*((here)->BSIM4BPspPtr)) = replayContext.sub((*((here)->BSIM4BPspPtr)), ggisls, 8114)));
          (((*((here)->BSIM4BPbpPtr)) = replayContext.sub((*((here)->BSIM4BPbpPtr)), ggislb, 8115)));
          if ((here)->BSIM4rbodyMod) {
            (((*((here)->BSIM4DPdbPtr)) = replayContext.add((*((here)->BSIM4DPdbPtr)), replayContext.sub(gcdbdb, (here)->BSIM4gbd, 8116), 8117)));
            (((*((here)->BSIM4SPsbPtr)) = replayContext.sub((*((here)->BSIM4SPsbPtr)), replayContext.sub((here)->BSIM4gbs, gcsbsb, 8118), 8119)));
            (((*((here)->BSIM4DBdpPtr)) = replayContext.add((*((here)->BSIM4DBdpPtr)), replayContext.sub(gcdbdb, (here)->BSIM4gbd, 8120), 8121)));
            (((*((here)->BSIM4DBdbPtr)) = replayContext.add((*((here)->BSIM4DBdbPtr)), replayContext.add(replayContext.add(replayContext.sub((here)->BSIM4gbd, gcdbdb, 8122), (here)->BSIM4grbpd, 8123), (here)->BSIM4grbdb, 8124), 8125)));
            (((*((here)->BSIM4DBbpPtr)) = replayContext.sub((*((here)->BSIM4DBbpPtr)), (here)->BSIM4grbpd, 8126)));
            (((*((here)->BSIM4DBbPtr)) = replayContext.sub((*((here)->BSIM4DBbPtr)), (here)->BSIM4grbdb, 8127)));
            (((*((here)->BSIM4BPdbPtr)) = replayContext.sub((*((here)->BSIM4BPdbPtr)), (here)->BSIM4grbpd, 8128)));
            (((*((here)->BSIM4BPbPtr)) = replayContext.sub((*((here)->BSIM4BPbPtr)), (here)->BSIM4grbpb, 8129)));
            (((*((here)->BSIM4BPsbPtr)) = replayContext.sub((*((here)->BSIM4BPsbPtr)), (here)->BSIM4grbps, 8130)));
            (((*((here)->BSIM4BPbpPtr)) = replayContext.add((*((here)->BSIM4BPbpPtr)), replayContext.add(replayContext.add((here)->BSIM4grbpd, (here)->BSIM4grbps, 8131), (here)->BSIM4grbpb, 8132), 8133)));
            (((*((here)->BSIM4SBspPtr)) = replayContext.add((*((here)->BSIM4SBspPtr)), replayContext.sub(gcsbsb, (here)->BSIM4gbs, 8134), 8135)));
            (((*((here)->BSIM4SBbpPtr)) = replayContext.sub((*((here)->BSIM4SBbpPtr)), (here)->BSIM4grbps, 8136)));
            (((*((here)->BSIM4SBbPtr)) = replayContext.sub((*((here)->BSIM4SBbPtr)), (here)->BSIM4grbsb, 8137)));
            (((*((here)->BSIM4SBsbPtr)) = replayContext.add((*((here)->BSIM4SBsbPtr)), replayContext.add(replayContext.add(replayContext.sub((here)->BSIM4gbs, gcsbsb, 8138), (here)->BSIM4grbps, 8139), (here)->BSIM4grbsb, 8140), 8141)));
            (((*((here)->BSIM4BdbPtr)) = replayContext.sub((*((here)->BSIM4BdbPtr)), (here)->BSIM4grbdb, 8142)));
            (((*((here)->BSIM4BbpPtr)) = replayContext.sub((*((here)->BSIM4BbpPtr)), (here)->BSIM4grbpb, 8143)));
            (((*((here)->BSIM4BsbPtr)) = replayContext.sub((*((here)->BSIM4BsbPtr)), (here)->BSIM4grbsb, 8144)));
            (((*((here)->BSIM4BbPtr)) = replayContext.add((*((here)->BSIM4BbPtr)), replayContext.add(replayContext.add((here)->BSIM4grbsb, (here)->BSIM4grbdb, 8145), (here)->BSIM4grbpb, 8146), 8147)));
          }
          if ((here)->BSIM4trnqsMod) {
            (((*((here)->BSIM4QqPtr)) = replayContext.add((*((here)->BSIM4QqPtr)), replayContext.add(gqdef, (here)->BSIM4gtau, 8148), 8149)));
            (((*((here)->BSIM4QgpPtr)) = replayContext.add((*((here)->BSIM4QgpPtr)), replayContext.sub(ggtg, gcqgb, 8150), 8151)));
            (((*((here)->BSIM4QdpPtr)) = replayContext.add((*((here)->BSIM4QdpPtr)), replayContext.sub(ggtd, gcqdb, 8152), 8153)));
            (((*((here)->BSIM4QspPtr)) = replayContext.add((*((here)->BSIM4QspPtr)), replayContext.sub(ggts, gcqsb, 8154), 8155)));
            (((*((here)->BSIM4QbpPtr)) = replayContext.add((*((here)->BSIM4QbpPtr)), replayContext.sub(ggtb, gcqbb, 8156), 8157)));
            (((*((here)->BSIM4DPqPtr)) = replayContext.add((*((here)->BSIM4DPqPtr)), replayContext.mul(dxpart, (here)->BSIM4gtau, 8158), 8159)));
            (((*((here)->BSIM4SPqPtr)) = replayContext.add((*((here)->BSIM4SPqPtr)), replayContext.mul(sxpart, (here)->BSIM4gtau, 8160), 8161)));
            (((*((here)->BSIM4GPqPtr)) = replayContext.sub((*((here)->BSIM4GPqPtr)), (here)->BSIM4gtau, 8162)));
          }
          line1000:
            ;
        }
      }
    }
  }
  return (0);
}

int cs_bsim45_polyDepletion(Replay& replayContext, Scalar phi, Scalar ngate, Scalar coxe, Scalar Vgs, Scalar * Vgs_eff, Scalar * dVgs_eff_dVg) {
  Scalar T1;
  Scalar T2;
  Scalar T3;
  Scalar T4;
  Scalar T5;
  Scalar T6;
  Scalar T7;
  Scalar T8;
  if ((((replayContext.compare(Comparison::greater, ngate, replayContext.literal(0x1.bc16d674ec800p+59), 8163)) && (replayContext.compare(Comparison::less, ngate, replayContext.literal(0x1.08b2a2c280291p+83), 8164))) && (replayContext.compare(Comparison::greater, Vgs, phi, 8165)))) {
    (T1 = replayContext.div(replayContext.mul(replayContext.mul(replayContext.mul(replayContext.literal(0x1.e848000000000p+19), replayContext.literal(0x1.7a4e8d3f78991p-63), 8166), replayContext.literal(0x1.c79c799649979p-34), 8167), ngate, 8168), (replayContext.mul(coxe, coxe, 8169)), 8170));
    (T8 = replayContext.sub(Vgs, phi, 8171));
    (T4 = replayContext.sqrt(replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T8, 8172), T1, 8173), 8174), 8175));
    (T2 = replayContext.div(replayContext.mul(replayContext.literal(0x1.0000000000000p+1), T8, 8176), (replayContext.add(T4, replayContext.literal(0x1.0000000000000p+0), 8177)), 8178));
    (T3 = replayContext.div(replayContext.mul(replayContext.mul(replayContext.literal(0x1.0000000000000p-1), T2, 8179), T2, 8180), T1, 8181));
    (T7 = replayContext.sub(replayContext.sub(replayContext.literal(0x1.1eb851eb851ecp+0), T3, 8182), replayContext.literal(0x1.999999999999ap-5), 8183));
    (T6 = replayContext.sqrt(replayContext.add(replayContext.mul(T7, T7, 8184), replayContext.literal(0x1.cac083126e979p-3), 8185), 8186));
    (T5 = replayContext.sub(replayContext.literal(0x1.1eb851eb851ecp+0), replayContext.mul(replayContext.literal(0x1.0000000000000p-1), (replayContext.add(T7, T6, 8187)), 8188), 8189));
    ((*Vgs_eff) = replayContext.sub(Vgs, T5, 8190));
    ((*dVgs_eff_dVg) = replayContext.sub(replayContext.literal(0x1.0000000000000p+0), replayContext.mul((replayContext.sub(replayContext.literal(0x1.0000000000000p-1), replayContext.div(replayContext.literal(0x1.0000000000000p-1), T4, 8191), 8192)), (replayContext.add(replayContext.literal(0x1.0000000000000p+0), replayContext.div(T7, T6, 8193), 8194)), 8195), 8196));
  } else {
    ((*Vgs_eff) = Vgs);
    ((*dVgs_eff_dVg) = replayContext.literal(0x1.0000000000000p+0));
  }
  return (0);
}

int selector_valid(Replay& replayContext, int role, int id, Scalar v) {
  if ((role == CS_BSIM45_MODEL)) {
    switch (id) {
      case (103):
        case (101):
          case (96):
            case (100):
              case (90):
                case (89):
                  return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8197) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(2), 8198));
      case (99):
        return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8199) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(3), 8200));
      case (98):
        return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8201) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(10), 8202));
      case (124):
        return (replayContext.compare(Comparison::equal, v, replayContext.scalar(1), 8203) || replayContext.compare(Comparison::equal, v, replayContext.scalar(2), 8204));
      case (192):
        case (94):
          case (97):
            case (93):
              case (104):
                case (102):
                  case (92):
                    case (91):
                      case (822):
                        return (replayContext.compare(Comparison::equal, v, replayContext.scalar(0), 8205) || replayContext.compare(Comparison::equal, v, replayContext.scalar(1), 8206));
      default:
        return 1;
    }
  }
  switch (id) {
    case (15):
      return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8207) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(2), 8208));
    case (16):
      return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8209) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(3), 8210));
    case (17):
      return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8211) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(10), 8212));
    case (18):
      return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8213) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(8), 8214));
    case (20):
      case (14):
        case (22):
          case (9):
            return (replayContext.compare(Comparison::equal, v, replayContext.scalar(0), 8215) || replayContext.compare(Comparison::equal, v, replayContext.scalar(1), 8216));
    case (19):
      return (replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(1), 8217) && replayContext.compare(Comparison::lessEqual, v, replayContext.scalar(2147483647), 8218));
    case (2):
      case (1):
        return replayContext.compare(Comparison::greater, v, replayContext.scalar(0), 8219);
    case (4):
      case (3):
        case (6):
          case (5):
            case (8):
              case (7):
                case (28):
                  case (29):
                    case (30):
                      case (37):
                        return replayContext.compare(Comparison::greaterEqual, v, replayContext.scalar(0), 8220);
    default:
      return 1;
  }
}

void seed_exact_bias(Replay& replayContext, SourceOwner * h) {
  BSIM4instance * i = (&(h)->instance);
  const Scalar * bias = (h)->bias;
  int positive[11] = {(i)->BSIM4bNodePrime, (i)->BSIM4bNodePrime, (i)->BSIM4gNodePrime, (i)->BSIM4dNodePrime, (i)->BSIM4dbNode, (i)->BSIM4dbNode, (i)->BSIM4sbNode, (i)->BSIM4gNodeExt, (i)->BSIM4gNodeMid, (i)->BSIM4sNode, (i)->BSIM4dNode};
  for (int n = 0; (n < 11); (n++)) {
    replayContext.iteration();
    ((((h)->states)[0])[n] = replayContext.mul(replayContext.scalar(((h)->model).BSIM4type), (replayContext.sub((bias)[(positive)[n]], (bias)[((((n == 0) || (n == 5))) ? (i)->BSIM4dNodePrime : (i)->BSIM4sNodePrime)], 8221)), 8222));
  }
  ((((h)->states)[0])[27] = ((i)->BSIM4qNode ? replayContext.mul(replayContext.scalar(((h)->model).BSIM4type), (bias)[(i)->BSIM4qNode], 8223) : replayContext.scalar(0)));
}

void static_pair(Replay& replayContext, StaticResult * out, int positive, int negative, Scalar q, Scalar capacitance) {
  (((out)->charge)[positive] = replayContext.add(((out)->charge)[positive], q, 8224));
  (((out)->charge)[negative] = replayContext.sub(((out)->charge)[negative], q, 8225));
  (((out)->capacitance)[((positive * 13) + positive)] = replayContext.add(((out)->capacitance)[((positive * 13) + positive)], capacitance, 8226));
  (((out)->capacitance)[((positive * 13) + negative)] = replayContext.sub(((out)->capacitance)[((positive * 13) + negative)], capacitance, 8227));
  (((out)->capacitance)[((negative * 13) + positive)] = replayContext.sub(((out)->capacitance)[((negative * 13) + positive)], capacitance, 8228));
  (((out)->capacitance)[((negative * 13) + negative)] = replayContext.add(((out)->capacitance)[((negative * 13) + negative)], capacitance, 8229));
}

void static_charge(Replay& replayContext, SourceOwner * h) {
  BSIM4instance * i = (&(h)->instance);
  StaticResult * out = (&(h)->result);
  int nodes[4] = {(i)->BSIM4gNodePrime, (i)->BSIM4dNodePrime, (i)->BSIM4sNodePrime, (i)->BSIM4bNodePrime};
  if (((i)->BSIM4mode < 0)) {
    int node = (nodes)[1];
    ((nodes)[1] = (nodes)[2]);
    ((nodes)[2] = node);
  }
  Scalar sign = replayContext.scalar(((h)->model).BSIM4type);
  Scalar charges[4] = {(i)->BSIM4qgate, (i)->BSIM4qdrn, (i)->BSIM4qsrc, (i)->BSIM4qbulk};
  Scalar derivatives[4][4] = {{(i)->BSIM4cggb, (i)->BSIM4cgdb, (i)->BSIM4cgsb, (i)->BSIM4cgbb}, {(i)->BSIM4cdgb, (i)->BSIM4cddb, (i)->BSIM4cdsb, (i)->BSIM4cdbb}, {(i)->BSIM4csgb, (i)->BSIM4csdb, (i)->BSIM4cssb, (i)->BSIM4csbb}, {(i)->BSIM4cbgb, (i)->BSIM4cbdb, (i)->BSIM4cbsb, (i)->BSIM4cbbb}};
  for (int r = 0; (r < 4); (r++)) {
    replayContext.iteration();
{
      (((out)->charge)[(nodes)[r]] = replayContext.add(((out)->charge)[(nodes)[r]], replayContext.mul(sign, (charges)[r], 8230), 8231));
      for (int col = 0; (col < 4); (col++)) {
        replayContext.iteration();
        (((out)->capacitance)[(((nodes)[r] * 13) + (nodes)[col])] = replayContext.add(((out)->capacitance)[(((nodes)[r] * 13) + (nodes)[col])], ((derivatives)[r])[col], 8232));
      }
    }
  }
  int gate = (((i)->BSIM4rgateMod == 3) ? (i)->BSIM4gNodeMid : (i)->BSIM4gNodePrime);
  static_pair(replayContext, out, gate, (i)->BSIM4dNodePrime, replayContext.mul(sign, (i)->BSIM4qgdo, 8233), (i)->BSIM4cgdo);
  static_pair(replayContext, out, gate, (i)->BSIM4sNodePrime, replayContext.mul(sign, (i)->BSIM4qgso, 8234), (i)->BSIM4cgso);
  Scalar cgbo = ((i)->pParam)->BSIM4cgbo;
  static_pair(replayContext, out, gate, (i)->BSIM4bNodePrime, replayContext.mul(cgbo, (replayContext.sub(((h)->bias)[gate], ((h)->bias)[(i)->BSIM4bNodePrime], 8235)), 8236), cgbo);
  static_pair(replayContext, out, ((i)->BSIM4rbodyMod ? (i)->BSIM4dbNode : (i)->BSIM4bNodePrime), (i)->BSIM4dNodePrime, replayContext.mul(sign, (((h)->states)[0])[((i)->BSIM4states + 21)], 8237), (i)->BSIM4capbd);
  static_pair(replayContext, out, ((i)->BSIM4rbodyMod ? (i)->BSIM4sbNode : (i)->BSIM4bNodePrime), (i)->BSIM4sNodePrime, replayContext.mul(sign, (((h)->states)[0])[((i)->BSIM4states + 19)], 8238), (i)->BSIM4capbs);
}
