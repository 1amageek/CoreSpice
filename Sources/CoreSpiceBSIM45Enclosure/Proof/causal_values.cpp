#include "../CausalEnclosure/CausalEnclosure.hpp"
#include "../../CoreSpiceBSIM45/include/CoreSpiceBSIM45.h"
#include <algorithm>
#include <array>
#include <bit>
#include <cmath>
#include <cstring>
#include <iostream>
#include <iomanip>
#include <limits>
#include <span>
#include <stdexcept>
#include <string>
#include <type_traits>
#include <vector>

using C = core_spice::bsim45::CausalEnclosure;
using I = C::Interval;
struct RawFixture {
    const char* name;
    int polarity;
    std::span<const C::Assignment> assignments;
    double ambient, nominal, multiplier;
};
static constexpr double binary(std::uint64_t bits) { return std::bit_cast<double>(bits); }
#include "actual_inputs.inc"

static void require(bool value, const std::string& message) {
    if (!value) throw std::runtime_error(message);
}
static C::Limits limits() { return {100000000, 4096, 1024, 4096, 64 * 1024 * 1024, 128, 1024}; }
static C::Input input(const RawFixture& f) {
    C::Input value{};
    value.numericProfile = C::numericProfileIdentity;
    value.polarity = f.polarity; value.assignments = f.assignments;
    value.ambientKelvin = {f.ambient, f.ambient}; value.nominalKelvin = {f.nominal, f.nominal};
    value.multiplier = {f.multiplier, f.multiplier}; value.gmin = {1e-12, 1e-12};
    return value;
}
struct PointOwner {
    CSBSIM45Owner* owner = nullptr;
    CSBSIM45PreparedInfo info{};
    explicit PointOwner(const RawFixture& fixture) {
        CSBSIM45Conditions conditions{cs_bsim45_owner_size(), 1024, 128, fixture.ambient, fixture.nominal, 0};
        require(cs_bsim45_create("4.5.0", 2, fixture.polarity, &conditions, &owner) == CS_BSIM45_OK, "point create");
        try {
            for (const auto& a : fixture.assignments) {
                const auto kind = static_cast<CSBSIM45Kind>(a.kind);
                const auto status = a.role == C::Role::model ? cs_bsim45_set_model(owner, a.selector, kind, a.value.lower)
                    : cs_bsim45_set_instance(owner, a.selector, kind, a.value.lower);
                require(status == CS_BSIM45_OK, "point setter " + std::to_string(a.selector));
            }
            require(cs_bsim45_prepare(owner) == CS_BSIM45_OK, "point raw prepare");
            require(cs_bsim45_prepared_info(owner, &info) == CS_BSIM45_OK, "point topology");
        } catch (...) { cs_bsim45_destroy(owner); owner = nullptr; throw; }
    }
    ~PointOwner() { cs_bsim45_destroy(owner); }
    PointOwner(const PointOwner&) = delete;
    PointOwner& operator=(const PointOwner&) = delete;
};
static C::Topology topology(const CSBSIM45PreparedInfo& p) {
    return {p.nodeCount, p.drainPrime, p.sourcePrime, p.gatePrime, p.gateMid,
        p.bodyPrime, p.drainBody, p.sourceBody, p.chargeNode};
}
static std::array<double, 13> bias(const CSBSIM45PreparedInfo& p, int polarity, int point) {
    // The seven existing point-reference bias conventions include reverse, body-forward and exact VDS=0.
    constexpr double v[7][4] = {{1,1.2,0,-.3},{-.6,1,0,-.8},{.1,-.6,0,-.2},
        {.05,.5,0,.1},{1.5,-.2,0,-.4},{.4,1.5,.2,-.4},{0,.45,0,-.2}};
    std::array<double,13> out{};
    for (int n=1;n<=p.nodeCount;++n) out[n] = polarity*v[point][3];
    out[1]=polarity*v[point][0];out[2]=polarity*v[point][1];
    out[3]=polarity*v[point][2];out[4]=polarity*v[point][3];
    out[p.drainPrime]=polarity*(v[point][0]-.007);out[p.sourcePrime]=polarity*(v[point][2]+.003);
    out[p.gatePrime]=polarity*(v[point][1]-.011);out[p.bodyPrime]=polarity*(v[point][3]+.006);
    if(p.gateMid)out[p.gateMid]=polarity*(v[point][1]-.005);
    if(p.drainBody)out[p.drainBody]=polarity*(v[point][3]+.012);
    if(p.sourceBody)out[p.sourceBody]=polarity*(v[point][3]+.009);
    if(point==6) {
        out[1]=out[3]=out[p.drainPrime]=out[p.sourcePrime]=0;
        out[2]=out[p.gatePrime]=polarity*.45;if(p.gateMid)out[p.gateMid]=polarity*.45;
    }
    out[0]=0;if(p.chargeNode)out[p.chargeNode]=0;
    return out;
}
static void set_bias(C::Input& in, const std::array<double,13>& values) {
    for(std::size_t n=0;n<13;++n) in.bias[n]={values[n],values[n]};
}
static void emit(const C::Input& in, const C::Output& out, const std::string& label) {
    std::cout<<"RESULT "<<label<<" topology "<<out.topology.nodeCount<<' '<<out.topology.drainPrime<<' '
        <<out.topology.sourcePrime<<' '<<out.topology.gatePrime<<' '<<out.topology.gateMid<<' '
        <<out.topology.bodyPrime<<' '<<out.topology.drainBody<<' '<<out.topology.sourceBody<<' '<<out.topology.chargeNode;
    for(const auto& array:{in.bias,out.current,out.charge}) {
        std::cout<<" |";
        for(const auto& value:array)std::cout<<' '<<std::hex<<std::bit_cast<std::uint64_t>(value.lower)
            <<' '<<std::bit_cast<std::uint64_t>(value.upper)<<std::dec;
    }
    std::cout<<'\n';
}
static C::Output enclose(const C::Input& in, const std::string& label, C::Budget* retained=nullptr) {
    C::Budget budget{}; C::Output out{};
    const auto status=C::enclose(in,limits(),budget,out);
    std::cout<<"ENCLOSURE "<<label<<" status="<<static_cast<int>(status)<<" work="<<budget.workUnits
        <<" replays="<<budget.branchReplays<<" boxes="<<budget.inputBoxes<<" peak="<<budget.peakStorageBytes<<'\n'<<std::flush;
    require(status==C::Status::ok,"enclosure success required: "+label);
    if(retained)*retained=budget;
    for(const auto& array:{out.current,out.charge})for(auto value:array)
        require(std::isfinite(value.lower)&&std::isfinite(value.upper)&&value.lower<=value.upper,"finite I/Q interval");
    emit(in,out,label);
    return out;
}
static void compare(PointOwner& point, const RawFixture& f, const std::array<double,13>& values,
                    const C::Output& out, const std::string& label) {
    CSBSIM45StaticResult result{};
    require(cs_bsim45_evaluate_static(point.owner,values.data(),13,1e-12,&result)==CS_BSIM45_OK,"point evaluate "+label);
    require(out.topology==topology(point.info),"exact topology "+label);
    for(std::size_t n=0;n<13;++n) {
        const double current=f.multiplier*result.current[n],charge=f.multiplier*result.charge[n];
        require(out.current[n].lower<=current&&current<=out.current[n].upper,"current differential node "+std::to_string(n)+" "+label);
        require(out.charge[n].lower<=charge&&charge<=out.charge[n].upper,"charge differential node "+std::to_string(n)+" "+label);
    }
}
static void refusal(const C::Input& in, C::Limits bounds, C::Budget budget, C::Status expected, const char* label) {
    static_assert(std::is_trivially_copyable_v<C::Output>);
    C::Output out;std::memset(&out,0xa5,sizeof(out));
    std::array<unsigned char,sizeof(C::Output)> before{};std::memcpy(before.data(),&out,sizeof(out));
    const auto status=C::enclose(in,bounds,budget,out);
    require(status==expected,std::string("typed refusal ")+label+" actual="+std::to_string(static_cast<int>(status)));
    require(std::memcmp(before.data(),&out,sizeof(out))==0,std::string("atomic failure ")+label);
    std::cout<<"REFUSAL "<<label<<" status="<<static_cast<int>(status)<<'\n';
}
static C::Status checkpoint(void* context) noexcept { return *static_cast<C::Status*>(context); }

int main() {
    try {
        require(actual_fixtures.size()==2,"exact original n/p pair");
        std::size_t point_cases=0,box_corners=0,box_cases=0;
        for(const auto& f:actual_fixtures) {
            PointOwner point(f); auto in=input(f);
            for(int k=0;k<7;++k) {
                const auto values=bias(point.info,f.polarity,k);set_bias(in,values);
                const auto label=std::string(f.name)+"-point-"+std::to_string(k);
                const auto out=enclose(in,label);compare(point,f,values,out,label);++point_cases;
            }
            const auto center=bias(point.info,f.polarity,0);set_bias(in,center);
            constexpr double radius=1e-4;
            std::vector<int> axes;
            for(int n=1;n<=point.info.nodeCount;++n)if(n!=point.info.chargeNode) {
                in.bias[n]={center[n]-radius,center[n]+radius};axes.push_back(n);
                require(in.bias[n].upper>in.bias[n].lower,"nondegenerate smooth box");
            }
            const auto box=enclose(in,std::string(f.name)+"-smooth-100uV");++box_cases;
            compare(point,f,center,box,"box-center");
            // A fixed eight-corner challenge is differential evidence, not an all-box proof.
            for(unsigned k=0;k<8;++k) {
                auto corner=center;std::uint64_t state=0xb451a7eULL+k*0x9e3779b97f4a7c15ULL;
                for(int n:axes) {state^=state<<13;state^=state>>7;state^=state<<17;corner[n]=(state&1)?in.bias[n].lower:in.bias[n].upper;}
                compare(point,f,corner,box,"box-corner");++box_corners;
            }
            set_bias(in,center);
            // This closed box crosses the exact forward/reverse orientation face. Refusal is admissible,
            // but a reported success must enclose all sampled branches and the shared zero face.
            auto seam=in;seam.bias[point.info.drainPrime]={-radius,radius};seam.bias[point.info.sourcePrime]={0,0};
            C::Budget seam_budget{};C::Output seam_out;std::memset(&seam_out,0xa5,sizeof(seam_out));
            std::array<unsigned char,sizeof(C::Output)> seam_before{};std::memcpy(seam_before.data(),&seam_out,sizeof(seam_out));
            const auto seam_status=C::enclose(seam,limits(),seam_budget,seam_out);
            if(seam_status==C::Status::ok) {
                emit(seam,seam_out,std::string(f.name)+"-orientation-seam");
                for(double drain:{-radius,0.,radius}) {auto v=center;v[point.info.drainPrime]=drain;v[point.info.sourcePrime]=0;compare(point,f,v,seam_out,"orientation-seam");}
            } else {
                require(seam_status==C::Status::notCertified||seam_status==C::Status::capacity||seam_status==C::Status::arithmeticFailure,"explicit seam refusal");
                require(std::memcmp(seam_before.data(),&seam_out,sizeof(seam_out))==0,"atomic seam refusal");
            }
            std::cout<<"SEAM "<<f.name<<" status="<<static_cast<int>(seam_status)<<" replays="<<seam_budget.branchReplays<<" boxes="<<seam_budget.inputBoxes<<'\n';
            auto invalid=in;invalid.numericProfile="unrounded-expression-enclosure";
            refusal(invalid,limits(),{},C::Status::invalidInput,"numeric-profile");
            invalid=in;invalid.polarity=0;refusal(invalid,limits(),{},C::Status::invalidInput,"polarity");
            invalid=in;invalid.ambientKelvin={0,0};refusal(invalid,limits(),{},C::Status::invalidInput,"temperature-domain");
            invalid=in;invalid.bias[0]={1,1};refusal(invalid,limits(),{},C::Status::invalidInput,"ground-slot");
            invalid=in;invalid.bias[1]={2,1};refusal(invalid,limits(),{},C::Status::arithmeticFailure,"reversed-bias");
            invalid=in;invalid.capability=C::Capability::constitutiveDerivatives;
            refusal(invalid,limits(),{},C::Status::derivativesNotImplemented,"derivative-capability");
            auto bounded=limits();bounded.maximumWorkUnits=1;refusal(in,bounded,{},C::Status::capacity,"work");
            bounded=limits();bounded.maximumStorageBytes=1;refusal(in,bounded,{},C::Status::capacity,"storage");
            bounded=limits();bounded.maximumBranchReplays=1;C::Budget used{};used.branchReplays=1;
            refusal(in,bounded,used,C::Status::capacity,"cumulative-replays");
            C::Status callback_status=C::Status::cancelled;C::Budget budget{};budget.checkpoint=checkpoint;budget.context=&callback_status;
            refusal(in,limits(),budget,C::Status::cancelled,"cancelled");
            callback_status=C::Status::ownerRefused;refusal(in,limits(),budget,C::Status::ownerRefused,"source-owner");
        }
        require(point_cases==14&&box_cases==2&&box_corners==16,"required successful point and nonpoint coverage");
        std::cout<<"PASSED pointCases="<<point_cases<<" nonzeroSmoothBoxes="<<box_cases<<" sampledCorners="<<box_corners<<'\n';
        return 0;
    } catch(const std::exception& error) {std::cerr<<"FAILED "<<error.what()<<'\n';return 1;}
}
