#define main causal_value_reference_main
#include "causal_values.cpp"
#undef main
#include "../CausalEnclosure/Replay.hpp"

static void emit_matrix(const char* kind, const std::string& label, const std::array<I,169>& matrix) {
    std::cout << kind << ' ' << label;
    for (const auto& v : matrix) {
        require(std::isfinite(v.lower) && std::isfinite(v.upper) && v.lower <= v.upper, "finite derivative");
        std::cout << ' ' << std::hex << std::bit_cast<std::uint64_t>(v.lower)
                  << ' ' << std::bit_cast<std::uint64_t>(v.upper) << std::dec;
    }
    std::cout << '\n';
}

static bool same_matrix(const std::array<I,169>& a, const std::array<I,169>& b) {
    for (std::size_t n=0;n<a.size();++n)
        if (std::bit_cast<std::uint64_t>(a[n].lower)!=std::bit_cast<std::uint64_t>(b[n].lower)
            ||std::bit_cast<std::uint64_t>(a[n].upper)!=std::bit_cast<std::uint64_t>(b[n].upper)) return false;
    return true;
}

static C::DerivativeOutput derivatives(const C::Input& in, const std::string& label, C::Budget& budget,
                                        C::DerivativeOutput* reused=nullptr) {
    C::DerivativeOutput fresh{};auto& out=reused?*reused:fresh;
    const auto status=C::encloseDerivatives(in,limits(),budget,out);
    std::cout<<"DERIVATIVE "<<label<<" status="<<static_cast<int>(status)<<" work="<<budget.workUnits
        <<" replays="<<budget.branchReplays<<" boxes="<<budget.inputBoxes<<" peak="<<budget.peakStorageBytes
        <<" arithmetic="<<static_cast<int>(budget.lastFailure.arithmeticStatus)
        <<" sourceOrdinal="<<budget.lastFailure.sourceOrdinal<<'\n'<<std::flush;
    require(status==C::Status::ok,"smooth derivative success "+label);
    require(budget.lastFailure.status==C::Status::ok
        &&budget.lastFailure.arithmeticStatus==core_spice::bsim45::enclosure::Status::ok
        &&budget.lastFailure.sourceOrdinal==UINT32_MAX,"successful derivative clears stale failure context");
    emit(in,out.values,"derivative-"+label);
    emit_matrix("DI",label,out.dCurrent_dBias);emit_matrix("DQ",label,out.dCharge_dBias);
    return out;
}

static void derivative_refusal(const C::Input& in, C::Limits bounds, C::Budget& budget,
                               C::Status expected, const std::string& label,
                               core_spice::bsim45::enclosure::Status arithmetic=core_spice::bsim45::enclosure::Status::ok) {
    static_assert(std::is_trivially_copyable_v<C::DerivativeOutput>);
    C::DerivativeOutput out;std::memset(&out,0xa5,sizeof(out));
    std::array<unsigned char,sizeof(out)> previous{};std::memcpy(previous.data(),&out,sizeof(out));
    const auto status=C::encloseDerivatives(in,bounds,budget,out);
    std::cout<<"DREFUSAL "<<label<<" status="<<static_cast<int>(status)<<'\n'<<std::flush;
    require(status==expected,"typed derivative refusal "+label+" actual="+std::to_string(static_cast<int>(status)));
    require(budget.lastFailure.status==status&&budget.lastFailure.arithmeticStatus==arithmetic,"original failure cause retained "+label);
    require((budget.lastFailure.sourceOrdinal!=UINT32_MAX)==(expected==C::Status::seamNotCertified),"source ordinal retained or explicitly unknown "+label);
    std::cout<<"FAILURE_CONTEXT "<<label<<" status="<<static_cast<int>(budget.lastFailure.status)
        <<" arithmetic="<<static_cast<int>(budget.lastFailure.arithmeticStatus)<<" ordinal="<<budget.lastFailure.sourceOrdinal<<'\n';
    require(std::memcmp(previous.data(),&out,sizeof(out))==0,"atomic derivative refusal "+label);
}

static CSBSIM45StaticResult point_result(PointOwner& owner,const std::array<double,13>& v) {
    CSBSIM45StaticResult out{};
    require(cs_bsim45_evaluate_static(owner.owner,v.data(),13,1e-12,&out)==CS_BSIM45_OK,"independent point evaluation");
    return out;
}

static void differential(PointOwner& point,const RawFixture& fixture,const std::array<double,13>& center,
                         const C::DerivativeOutput& out,const std::string& label) {
    const auto direct=point_result(point,center);
    // Finite differences and original hand-coded G/C challenge the jet; neither is interval authority.
    for(int column=1;column<=point.info.nodeCount;++column) if(column!=point.info.chargeNode) {
        std::array<CSBSIM45StaticResult,4> samples{};
        constexpr std::array<double,4> offsets{-2e-5,2e-5,-1e-5,1e-5};
        for(std::size_t k=0;k<4;++k) {auto v=center;v[column]+=offsets[k];samples[k]=point_result(point,v);}
        for(int row=0;row<13;++row) for(int kind=0;kind<2;++kind) {
            std::array<double,4> y{};
            for(int k=0;k<4;++k)y[k]=fixture.multiplier*(kind?samples[k].charge[row]:samples[k].current[row]);
            const double coarse=(y[1]-y[0])/4e-5,fine=(y[3]-y[2])/2e-5;
            const double analytic=fixture.multiplier*(kind?direct.capacitance[row*13+column]:direct.conductance[row*13+column]);
            const auto& interval=(kind?out.dCharge_dBias:out.dCurrent_dBias)[row*13+column];
            const double rounding=64*std::numeric_limits<double>::epsilon()*(std::abs(y[2])+std::abs(y[3]))/2e-5;
            const double tolerance=2*std::abs(fine-coarse)+rounding;
            require(std::isfinite(fine)&&std::isfinite(coarse)&&std::isfinite(analytic)&&std::isfinite(tolerance),"finite differential");
            std::cout<<"FD "<<label<<' '<<kind<<' '<<row<<' '<<column<<' '<<std::hexfloat
                <<coarse<<' '<<fine<<' '<<analytic<<' '<<tolerance<<std::defaultfloat<<'\n';
            require(fine+tolerance>=interval.lower&&fine-tolerance<=interval.upper,"finite-difference challenge "+label
                +" row="+std::to_string(row)+" column="+std::to_string(column)+" kind="+std::to_string(kind));
        }
    }
}

struct GrowthCheckpoint {
    C::Budget* budget;
    std::size_t targetPeak;
    std::uint64_t cancelWork=UINT64_MAX;
    std::vector<std::uint64_t> workAtPeak;
    static C::Status visit(void* context) noexcept {
        auto& state=*static_cast<GrowthCheckpoint*>(context);
        if(state.budget->peakStorageBytes==state.targetPeak) {
            if(state.workAtPeak.empty()||state.workAtPeak.back()!=state.budget->workUnits)
                state.workAtPeak.push_back(state.budget->workUnits);
            if(state.budget->workUnits==state.cancelWork)return C::Status::cancelled;
        }
        return C::Status::ok;
    }
};

static void arena_boundaries() {
    namespace R=core_spice::bsim45::replay;
    constexpr auto gradientBytes=sizeof(std::array<I,13>);
    static_assert(gradientBytes==208);
    auto bounds=limits();bounds.maximumStorageBytes=2*gradientBytes;
    C::Budget budget{};std::vector<R::Replay::Decision> choices;
    R::Replay replay(bounds,budget,choices,true);
    const auto retained=replay.biasInput({1,1},1,true);
    bool capacity=false;
    try{(void)replay.biasInput({2,2},2,true);}
    catch(const R::Replay::Failure& failure){capacity=failure.status==C::Status::capacity;}
    require(capacity,"growth admits retained plus replacement, not replacement alone");
    require(replay.partial(retained,1).lower==1&&replay.partial(retained,1).upper==1,"retained seed after capacity");
    bounds.maximumStorageBytes=3*gradientBytes;
    C::Budget traced{};GrowthCheckpoint trace{&traced,3*gradientBytes};trace.workAtPeak.reserve(8);
    traced.checkpoint=GrowthCheckpoint::visit;traced.context=&trace;
    std::vector<R::Replay::Decision> tracedChoices;R::Replay successful(bounds,traced,tracedChoices,true);
    (void)successful.biasInput({1,1},1,true);(void)successful.biasInput({2,2},2,true);
    require(traced.peakStorageBytes==3*gradientBytes&&trace.workAtPeak.size()==4,"exact old-plus-new peak and growth checkpoints");
    // The successful trace identifies post-allocation and post-copy checkpoints without guessed work counters.
    for(std::size_t stage:{std::size_t{1},std::size_t{2}}) {
        C::Budget interrupted{};GrowthCheckpoint stop{&interrupted,3*gradientBytes,trace.workAtPeak[stage]};
        stop.workAtPeak.reserve(8);interrupted.checkpoint=GrowthCheckpoint::visit;interrupted.context=&stop;
        std::vector<R::Replay::Decision> localChoices;R::Replay local(bounds,interrupted,localChoices,true);
        const auto old=local.biasInput({1,1},1,true);bool cancelled=false;
        try{(void)local.biasInput({2,2},2,true);}
        catch(const R::Replay::Failure& failure){cancelled=failure.status==C::Status::cancelled;}
        require(cancelled,"cancel within arena allocation/copy");
        const auto d=local.partial(old,1);require(d.lower==1&&d.upper==1,"retained seed after interrupted growth");
        interrupted.checkpoint=nullptr;interrupted.context=nullptr;
        const auto resumed=local.biasInput({2,2},2,true);
        require(local.partial(resumed,2).lower==1&&local.partial(resumed,2).upper==1,"arena remains usable after interrupted growth");
    }
    std::cout<<"ARENA oldBytes="<<gradientBytes<<" newBytes="<<2*gradientBytes<<" simultaneousPeak="<<traced.peakStorageBytes<<" cancelStages=2\n";
}

static void primitive_jets() {
    namespace R=core_spice::bsim45::replay;
    C::Budget budget{};const auto bounds=limits();std::vector<R::Replay::Decision> choices;
    R::Replay replay(bounds,budget,choices,true);
    const auto x=replay.biasInput({4,4},1,true),y=replay.biasInput({2,2},2,true);
    auto check=[&](R::Scalar value,std::size_t coordinate,double expected,const char* label) {
        const auto d=replay.partial(value,coordinate);
        require(d.lower<=expected&&expected<=d.upper,std::string("analytic primitive ")+label);
        for(std::size_t n=0;n<13;++n)if(n!=1&&n!=2) {
            const auto z=replay.partial(value,n);require(z.lower==0&&z.upper==0,"unused primitive seed");
        }
    };
    check(replay.add(x,y,1),1,1,"add");check(replay.sub(x,y,2),2,-1,"sub");
    check(replay.mul(x,y,3),1,2,"mul-x");check(replay.mul(x,y,4),2,4,"mul-y");
    check(replay.div(x,y,5),1,.5,"quotient-x");check(replay.div(x,y,6),2,-1,"quotient-y");
    check(replay.sqrt(x,7),1,.25,"sqrt");check(replay.log(x,8),1,.25,"log");
    const auto zero=replay.biasInput({0,0},1,true);
    check(replay.exp(zero,9),1,1,"exp-zero");
    check(replay.power(x,replay.literal(2),10),1,8,"power");
    const auto negative=replay.sub(replay.literal(0),x,11);
    check(replay.abs(negative,12),1,1,"abs-negative");
    const auto inactive=replay.biasInput({0,0},0,false);
    for(std::size_t n=0;n<13;++n) {
        const auto d=replay.partial(inactive,n);require(d.lower==0&&d.upper==0,"inactive bias constant");
    }
    for(std::size_t coordinate=1;coordinate<13;++coordinate) {
        const auto seeded=replay.biasInput({4,4},coordinate,true);
        for(std::size_t n=0;n<13;++n) {
            const auto d=replay.partial(seeded,n);const double expected=n==coordinate?1:0;
            require(d.lower==expected&&d.upper==expected,"all indexed unit seeds");
        }
    }
    const auto interval=replay.biasInput({1,2},1,true);
    check(replay.mul(interval,interval,15),1,2,"interval-square-lower");
    check(replay.mul(interval,interval,16),1,4,"interval-square-upper");
    // Retained indices must survive arena growth without retaining a borrowed entry pointer.
    const auto copied=x;
    for(int k=0;k<96;++k)(void)replay.mul(x,y,13);
    check(copied,1,1,"copy-after-growth");
    bool seam=false;
    try{(void)replay.compare(R::Comparison::lessEqual,x,x,14);}
    catch(const R::Replay::Failure& failure){seam=failure.status==C::Status::seamNotCertified;}
    require(seam,"non-strict equality-touching comparison refuses");
    require(replay.compare(R::Comparison::lessEqual,replay.literal(0),replay.literal(0),17),"coefficient-only equality admitted");
    seam=false;
    try{(void)replay.sqrt(zero,18);}
    catch(const R::Replay::Failure& failure){seam=failure.status==C::Status::seamNotCertified;}
    require(seam,"dependent zero sqrt refuses derivative");
    {
        auto scope=replay.convergenceValues();
        require(replay.get(replay.abs(zero,19)).lower==0,"convergence abs-zero value");
        require(replay.compare(R::Comparison::lessEqual,x,x,20),"convergence equality value");
        const auto ambiguous=replay.biasInput({-1,1},1,true);
        (void)replay.compare(R::Comparison::less,ambiguous,replay.literal(0),21);
        require(replay.get(copied).lower==4,"existing index valid while masked");
    }
    seam=false;
    try{(void)replay.abs(zero,22);}
    catch(const R::Replay::Failure& failure){seam=failure.status==C::Status::seamNotCertified;}
    require(seam,"normal scope exit restores physical seam");
    try{auto scope=replay.convergenceValues();throw 1;}catch(int){}
    seam=false;
    try{(void)replay.compare(R::Comparison::lessEqual,x,x,23);}
    catch(const R::Replay::Failure& failure){seam=failure.status==C::Status::seamNotCertified;}
    require(seam,"exception scope exit restores physical seam");
    C::Budget emptyBudget{};std::vector<R::Replay::Decision> emptyChoices;
    R::Replay empty(bounds,emptyBudget,emptyChoices,true);bool invalidIndex=false;
    try{auto scope=empty.convergenceValues();(void)empty.get(copied);}
    catch(const R::Replay::Failure& failure){invalidIndex=failure.status==C::Status::internalFailure;}
    require(invalidIndex,"masked value evaluation still validates arena index");
    std::cout<<"PRIMITIVES passed=1 work="<<budget.workUnits<<" peak="<<budget.peakStorageBytes<<'\n';
}

static void vdseff_formulas() {
    namespace R=core_spice::bsim45::replay;
    const std::array<I,4> cases{{{0,0},{-.75,-.75},{.75,.75},{-.25,.25}}};
    for(std::size_t k=0;k<cases.size();++k) {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto t=r.biasInput(cases[k],1,true),a=r.biasInput({1,1},2,true),delta=r.literal(.25);
        const auto zero=r.literal(0),one=r.literal(1),half=r.literal(.5),two=r.literal(2);
        const auto s=r.sqrt(r.add(r.mul(t,t,30),r.mul(r.mul(r.literal(4),delta,31),a,32),33),34);
        const auto t0=r.div(t,s,35),t9=r.mul(two,delta,36),t3=r.div(t9,s,37);
        const auto denominator=r.sub(s,t,38),t4=r.div(t9,denominator,39),t5=r.sub(one,t4,40);
        const auto t6=r.div(r.mul(a,t4,41),denominator,42);
        std::array<R::Scalar,4> positive{},negative{};
        positive[0]=r.sub(a,r.mul(half,r.add(t,s,43),44),45);
        negative[0]=r.mul(a,t5,46);
        constexpr std::array<double,3> da{2,.25,-.5};
        for(std::size_t j=0;j<3;++j) {
            const auto va=r.literal(da[j]),dt=r.literal(da[j]-(j==1?1:0));
            const auto ds=r.add(r.mul(t0,dt,47),r.mul(t3,va,48),49);
            positive[j+1]=r.sub(va,r.mul(half,r.add(dt,ds,50),51),52);
            negative[j+1]=r.add(r.mul(va,t5,53),r.mul(t6,r.sub(ds,dt,54),55),56);
        }
        for(int form=0;form<2;++form)for(std::size_t observable=0;observable<4;++observable) {
            const auto scalar=(form?negative:positive)[observable];
            std::cout<<"VD "<<k<<' '<<form<<' '<<observable;
            for(auto value:{r.get(scalar),r.partial(scalar,1),r.partial(scalar,2)})
                std::cout<<' '<<std::hex<<std::bit_cast<std::uint64_t>(value.lower)<<' '
                    <<std::bit_cast<std::uint64_t>(value.upper)<<std::dec;
            std::cout<<'\n';
            for(std::size_t n=0;n<13;++n)if(n!=1&&n!=2) {
                const auto d=r.partial(scalar,n);require(d.lower==0&&d.upper==0,"Vdseff unused coordinate");
            }
        }
        if(k==3) {
            const auto drain=r.sub(r.sub(a,delta,63),t,64);
            const auto f=r.get(positive[0]),d=r.get(drain);
            require(!(f.upper<d.lower||f.lower>d.upper),"source-derived upper-bound fixture really overlaps");
            require(!r.vdseffUpperBound(positive[0],drain,a,delta,65),"proved source upper clamp stays false on overlap");
            bool strict=false;
            try{(void)r.compare(R::Comparison::greater,positive[0],drain,66);}
            catch(const R::Replay::Failure& failure){strict=failure.status==C::Status::seamNotCertified&&failure.site==66;}
            require(strict,"unrelated upper clamp remains strict with original site");
        }
        (void)zero;
    }
    for(std::uint8_t alternative:{std::uint8_t{0},std::uint8_t{1}}) {
        for(I support:std::array<I,2>{{{0,0},{-.25,.25}}}) {
            const auto bounds=limits();C::Budget budget{};
            std::vector<R::Replay::Decision> choices{{60,alternative}};R::Replay r(bounds,budget,choices,true);
            const auto t=r.biasInput(support,1,true),a=r.biasInput({1,1},2,true);
            const bool expected=support.lower==support.upper?true:alternative!=0;
            require(r.vdseffStability(t,r.literal(0),a,r.literal(.25),60)==expected,"exact zero comparison and both overlap prefixes retained");
            bool strict=false;
            try{(void)r.compare(R::Comparison::greaterEqual,t,r.literal(0),61);}
            catch(const R::Replay::Failure& failure){strict=failure.status==C::Status::seamNotCertified;}
            require(strict,"unrelated physical comparison stays strict");
        }
    }
    for(int invalid=0;invalid<5;++invalid) {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto t=r.biasInput({0,0},1,true);
        const auto a=r.biasInput(invalid==2?I{0,0}:invalid==3?I{-1,-1}:I{1,1},2,true);
        const auto delta=invalid==4?r.biasInput({.25,.25},3,true):r.literal(invalid==0?0:invalid==1?-.25:.25);
        bool refused=false;
        try{(void)r.vdseffStability(t,r.literal(0),a,delta,62);}
        catch(const R::Replay::Failure& failure){refused=failure.status==C::Status::seamNotCertified;}
        require(refused,"Vdseff lemma premises must hold");
    }
    std::cout<<"VDGUARDS alternatives=4 premiseRefusals=5 strictPhysical=4\n";
    for(int invalid=0;invalid<7;++invalid) {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto value=r.biasInput({0,2},1,true);
        const auto drain=r.biasInput(invalid==0?I{0,1}:invalid==1?I{-1,1}:I{1,1},2,true);
        const auto a=r.biasInput(invalid==2?I{0,0}:invalid==3?I{-1,-1}:I{1,1},3,true);
        const auto delta=invalid==6?r.biasInput({.25,.25},4,true):r.literal(invalid==4?0:invalid==5?-.25:.25);
        bool refused=false;
        try{(void)r.vdseffUpperBound(value,drain,a,delta,67);}
        catch(const R::Replay::Failure& failure){refused=failure.status==C::Status::seamNotCertified
            &&failure.site==67&&failure.arithmetic==core_spice::bsim45::enclosure::Status::ok;}
        require(refused,"upper-bound premises refuse with original cause/site");
    }
    std::cout<<"VDUPPER overlapFalse=1 premiseRefusals=7 unrelatedStrict=1\n";
}

static void vdseff_difference() {
    namespace R=core_spice::bsim45::replay;
    constexpr std::array<std::array<I,3>,4> cases{{
        {{{1,1.125},{.25,.375},{.125,.25}}},
        {{{.25,.375},{1,1.125},{.125,.25}}},
        {{{.75,1.25},{.75,1.25},{.125,.25}}},
        {{{.5,.5},{.75,.75},{.25,.25}}}
    }};
    for(std::size_t k=0;k<cases.size();++k) {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto a=r.biasInput(cases[k][0],1,true),d=r.biasInput(cases[k][1],2,true),delta=r.input(cases[k][2]);
        const auto t=r.sub(r.sub(a,d,70),delta,71);
        const auto root=r.sqrt(r.add(r.mul(t,t,72),r.mul(r.mul(r.literal(4),delta,73),a,74),75),76);
        const auto effective=r.sub(a,r.mul(r.literal(.5),r.add(t,root,77),78),79);
        const auto original=r.sub(d,effective,80),refined=r.vdseffDifference(d,effective,a,delta,81);
        const auto old=r.get(original),now=r.get(refined);
        require(now.lower>=old.lower&&now.upper<=old.upper,"difference refinement is an intersection");
        if(k<3)require(now.lower>old.lower||now.upper<old.upper,"corner refinement meaningfully narrows dependency loss");
        for(std::size_t n=0;n<13;++n) {
            const auto before=r.partial(original,n),after=r.partial(refined,n);
            require(std::bit_cast<std::uint64_t>(before.lower)==std::bit_cast<std::uint64_t>(after.lower)
                &&std::bit_cast<std::uint64_t>(before.upper)==std::bit_cast<std::uint64_t>(after.upper),"all original difference partials retained bitwise");
        }
        std::cout<<"VDDIFF "<<k;
        for(auto value:{cases[k][0],cases[k][1],cases[k][2],old,now})
            std::cout<<' '<<std::hex<<std::bit_cast<std::uint64_t>(value.lower)<<' '
                <<std::bit_cast<std::uint64_t>(value.upper)<<std::dec;
        std::cout<<'\n';
    }
    std::array<I,2> valueResults{};std::array<C::Budget,2> budgets{};
    for(int refined=0;refined<2;++refined) {
        const auto bounds=limits();std::vector<R::Replay::Decision> choices;R::Replay r(bounds,budgets[refined],choices);
        const auto d=r.literal(1),f=r.literal(.25),a=r.literal(1),delta=r.literal(.25);
        valueResults[refined]=r.get(refined?r.vdseffDifference(d,f,a,delta,82):r.sub(d,f,82));
    }
    require(std::bit_cast<std::uint64_t>(valueResults[0].lower)==std::bit_cast<std::uint64_t>(valueResults[1].lower)
        &&std::bit_cast<std::uint64_t>(valueResults[0].upper)==std::bit_cast<std::uint64_t>(valueResults[1].upper)
        &&budgets[0].workUnits==budgets[1].workUnits&&budgets[0].peakStorageBytes==budgets[1].peakStorageBytes,
        "difference value mode preserves original bits and operation accounting");
    for(int invalid=0;invalid<7;++invalid) {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto d=r.biasInput(invalid==0?I{0,1}:invalid==1?I{-1,1}:I{1,1},1,true);
        const auto a=r.biasInput(invalid==2?I{0,1}:invalid==3?I{-1,1}:I{1,1},2,true);
        const auto parameter=invalid==6?r.biasInput({.25,.25},3,true):r.literal(invalid==4?0:invalid==5?-.25:.25);
        bool refused=false;
        try{(void)r.vdseffDifference(d,r.literal(.25),a,parameter,83);}
        catch(const R::Replay::Failure& failure){refused=failure.status==C::Status::seamNotCertified
            &&failure.arithmetic==core_spice::bsim45::enclosure::Status::ok&&failure.site==83;}
        require(refused,"difference strict-positive premises and source site enforced");
    }
    {
        const auto bounds=limits();C::Budget budget{};std::vector<R::Replay::Decision> choices;
        R::Replay r(bounds,budget,choices,true);
        const auto d=r.biasInput({1,1},1,true),effective=r.biasInput({100,100},2,true);
        bool refused=false;
        try{(void)r.vdseffDifference(d,effective,r.literal(1),r.literal(.25),84);}
        catch(const R::Replay::Failure& failure){refused=failure.status==C::Status::notCertified
            &&failure.arithmetic==core_spice::bsim45::enclosure::Status::domain&&failure.site==84;}
        require(refused,"inconsistent source difference empty intersection is explicit refusal");
        require(r.get(effective).lower==100&&r.partial(effective,2).lower==1,"failed intersection leaves original operand intact");
    }
    std::cout<<"VDDIFF_GUARDS premiseRefusals=7 emptyIntersection=1 valueModeIdentity=1\n";
}

static void value_regression(PointOwner& point,const RawFixture& f) {
    auto in=input(f);
    for(int k=0;k<7;++k) {set_bias(in,bias(point.info,f.polarity,k));
        (void)enclose(in,std::string(f.name)+"-point-"+std::to_string(k));}
    const auto center=bias(point.info,f.polarity,0);set_bias(in,center);
    for(int n=1;n<=point.info.nodeCount;++n)if(n!=point.info.chargeNode)in.bias[n]={center[n]-1e-4,center[n]+1e-4};
    (void)enclose(in,std::string(f.name)+"-smooth-100uV");
}

static void value_failure_context(PointOwner& point,const RawFixture& f) {
    auto valid=input(f);const auto center=bias(point.info,f.polarity,0);set_bias(valid,center);
    auto invalid=valid;invalid.bias[1]={2,1};C::Budget budget{};
    C::Output out;std::memset(&out,0xa5,sizeof(out));
    std::array<unsigned char,sizeof(out)> previous{};std::memcpy(previous.data(),&out,sizeof(out));
    const auto failure=C::enclose(invalid,limits(),budget,out);
    require(failure==C::Status::arithmeticFailure&&budget.lastFailure.status==failure
        &&budget.lastFailure.arithmeticStatus==core_spice::bsim45::enclosure::Status::invalid_interval
        &&budget.lastFailure.sourceOrdinal==UINT32_MAX,"value entry retains invalid-interval cause");
    require(std::memcmp(previous.data(),&out,sizeof(out))==0,"value cause failure remains atomic");
    const auto work=budget.workUnits;const auto replays=budget.branchReplays;const auto boxes=budget.inputBoxes;
    require(C::enclose(valid,limits(),budget,out)==C::Status::ok,"value success after reused failure budget");
    require(budget.lastFailure.status==C::Status::ok
        &&budget.lastFailure.arithmeticStatus==core_spice::bsim45::enclosure::Status::ok
        &&budget.lastFailure.sourceOrdinal==UINT32_MAX,"value success clears stale context");
    require(budget.workUnits>work&&budget.branchReplays>replays&&budget.inputBoxes>boxes,"value entry preserves cumulative counters");
    compare(point,f,center,out,"value-failure-context-reuse");
    std::cout<<"VALUE_CONTEXT passed=1\n";
}

int main() {
    try {
        primitive_jets();
        arena_boundaries();
        vdseff_formulas();
        vdseff_difference();
        std::size_t cases=0;
        for(const auto& f:actual_fixtures) {
            PointOwner point(f);value_regression(point,f);
            if(f.polarity==1)value_failure_context(point,f);
            for(int direction=0;direction<2;++direction) {
                auto in=input(f);in.capability=C::Capability::constitutiveDerivatives;
                const auto center=bias(point.info,f.polarity,direction);set_bias(in,center);
                for(int n=1;n<=point.info.nodeCount;++n)if(n!=point.info.chargeNode)
                    in.bias[n]={center[n]-1e-4,center[n]+1e-4};
                const auto label=std::string(f.name)+(direction?"-reverse":"-forward");
                C::Budget budget{};const auto out=derivatives(in,label,budget);
                require(out.values.topology==topology(point.info),"derivative original topology");
                compare(point,f,center,out.values,label);differential(point,f,center,out,label);++cases;
                if(direction)continue;
                auto invalid=in;invalid.capability=C::Capability::values;C::Budget refused{};
                derivative_refusal(invalid,limits(),refused,C::Status::invalidInput,label+"-capability");
                invalid=in;invalid.bias[1]={2,1};refused={};
                derivative_refusal(invalid,limits(),refused,C::Status::arithmeticFailure,label+"-invalid-interval",
                    core_spice::bsim45::enclosure::Status::invalid_interval);
                invalid=in;set_bias(invalid,center);invalid.bias[point.info.drainPrime]=invalid.bias[point.info.sourcePrime];refused={};
                derivative_refusal(invalid,limits(),refused,C::Status::seamNotCertified,label+"-orientation-zero");
                invalid=in;set_bias(invalid,center);
                invalid.bias[point.info.drainBody]=invalid.bias[point.info.drainPrime];refused={};
                derivative_refusal(invalid,limits(),refused,C::Status::seamNotCertified,label+"-drain-junction-zero");
                invalid=in;set_bias(invalid,center);
                invalid.bias[point.info.sourceBody]=invalid.bias[point.info.sourcePrime];refused={};
                derivative_refusal(invalid,limits(),refused,C::Status::seamNotCertified,label+"-source-junction-zero");
                auto bounded=limits();bounded.maximumWorkUnits=1;refused={};
                derivative_refusal(in,bounded,refused,C::Status::capacity,label+"-work");
                bounded=limits();bounded.maximumStorageBytes=1;refused={};
                derivative_refusal(in,bounded,refused,C::Status::capacity,label+"-storage");
                bounded=limits();refused={};refused.workUnits=bounded.maximumWorkUnits;
                derivative_refusal(in,bounded,refused,C::Status::capacity,label+"-cumulative-work");
                require(refused.workUnits==bounded.maximumWorkUnits,"cumulative budget preserved");
                C::Status callback_status=C::Status::cancelled;refused={};refused.checkpoint=checkpoint;refused.context=&callback_status;
                derivative_refusal(in,limits(),refused,C::Status::cancelled,label+"-cancel");
                callback_status=C::Status::ownerRefused;
                derivative_refusal(in,limits(),refused,C::Status::ownerRefused,label+"-owner");
                C::Budget repeated=refused;repeated.checkpoint=nullptr;repeated.context=nullptr;auto again=out;
                (void)derivatives(in,label+"-reused-after-refusal",repeated,&again);
                require(same_matrix(out.dCurrent_dBias,again.dCurrent_dBias)&&same_matrix(out.dCharge_dBias,again.dCharge_dBias),"fresh arena deterministic repeat");
                require(budget.workUnits==repeated.workUnits&&budget.branchReplays==repeated.branchReplays
                    &&budget.inputBoxes==repeated.inputBoxes&&budget.peakStorageBytes==repeated.peakStorageBytes,"deterministic resource counters");
            }
        }
        require(cases==4,"actual n/p forward/reverse derivative boxes");
        std::cout<<"PASSED derivativeBoxes="<<cases<<" valueRegressionCases=16\n";return 0;
    }catch(const std::exception& error){std::cerr<<"FAILED "<<error.what()<<'\n';return 1;}
}
