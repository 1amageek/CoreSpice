#ifndef CORE_SPICE_BSIM45_REPLAY_HOST_HPP
#define CORE_SPICE_BSIM45_REPLAY_HOST_HPP
#include "Replay.hpp"
#include "../../CoreSpiceBSIM45/include/CoreSpiceBSIM45.h"
#include <cstring>

namespace core_spice::bsim45::replay {
using IFuid = const char*;
using GENmodel = void;
using GENinstance = void;
struct CKTnode { int number{0}; };
struct SMPmatrix { Scalar values[13][13][2]; };
struct IFvalue {
    Scalar rValue;
    int iValue{0};
    const char* sValue{nullptr};
    struct Vector { int numValue{0}; struct { Scalar* rVec{nullptr}; } vec; } v;
};
struct CKTcircuit {
    Scalar CKTtemp, CKTnomTemp, CKTomega;
    Scalar CKTabstol, CKTreltol, CKTvoltTol, CKTgmin, CKTdelta, CKTag[7], CKTdeltaOld[7];
    int CKTmode{0}, CKTbypass{0}, CKTnoncon{0}, integrationMethod{0};
    Scalar* CKTrhs{nullptr};
    Scalar* CKTrhsOld{nullptr};
    Scalar* CKTstate0{nullptr};
    Scalar* CKTstate1{nullptr};
    Scalar* CKTstate2{nullptr};
    Scalar* CKTstates[3]{};
    int nodeCount{4}, noiseRequested{0};
    CKTnode nodes[13]{};
    std::uint32_t diagnosticCount{0}, diagnosticLimit{0};
    int diagnosticOverflow{0}, fatalSeen{0};
    std::array<CausalEnclosure::Output::Diagnostic, 128> diagnostics{};
};

#include "Generated/GeneratedRecords.inc"

inline void clearScalarArray(Replay& r, Scalar& value) { value = r.literal(0); }
template<class T, std::size_t N> void clearScalarArray(Replay& r, T (&values)[N]) {
    for (auto& value : values) clearScalarArray(r, value);
}
#include "Generated/GeneratedClear.inc"

struct StaticResult { Scalar current[13], charge[13], conductance[169], capacitance[169]; };

/// All generated pointers borrow this invocation-local owner; none escape publication.
struct SourceOwner {
    BSIM4model model;
    BSIM4instance instance;
    bsim4SizeDependParam geometry;
    CKTcircuit circuit;
    SMPmatrix matrix;
    Scalar states[3][29], bias[13], rhs[13];
    StaticResult result;
    char version[6]{'4', '.', '5', '.', '0', '\0'};
    int state{0};
};

inline Scalar* SMPmakeElt(Replay& r, SMPmatrix* matrix, int row, int column) {
    r.charge();
    if (!matrix || row < 0 || row >= 13 || column < 0 || column >= 13) r.fail(CausalEnclosure::Status::notCertified);
    return matrix->values[row][column];
}
inline int CKTmkVolt(Replay& r, CKTcircuit* c, CKTnode** node, IFuid, const char*) {
    r.charge();
    if (!c || !node || c->nodeCount >= 12) r.fail(CausalEnclosure::Status::capacity);
    const int index = ++c->nodeCount;
    c->nodes[index].number = index; *node = &c->nodes[index];
    return 0;
}
template<class... Args> void cs_bsim45_record_diagnostic(Replay& r, CKTcircuit* c,
    std::uint32_t site, CSBSIM45DiagnosticCode code, int role, int selector, Scalar value, const char*, Args...) {
    r.charge(); (void)r.get(value);
    if (code == CS_BSIM45_DIAG_FATAL) c->fatalSeen = 1;
    if (c->diagnosticCount >= c->diagnosticLimit) {
        c->diagnosticOverflow = 1; r.fail(CausalEnclosure::Status::capacity);
    }
    c->diagnostics[c->diagnosticCount++] = {site, static_cast<std::uint32_t>(code), role, selector, r.get(value)};
}
inline void cs_bsim45_record_fatal(Replay& r, CKTcircuit* c, std::uint32_t site,
                                  const char*, IFuid*) {
    r.charge(); c->fatalSeen = 1;
    if (c->diagnosticCount >= c->diagnosticLimit) r.fail(CausalEnclosure::Status::capacity);
    c->diagnostics[c->diagnosticCount++] = {site, CS_BSIM45_DIAG_FATAL, CS_BSIM45_KERNEL_ROLE, 0, {0, 0}};
}
inline void* cs_bsim45_allocate_geometry(Replay& r, CKTcircuit*, std::size_t bytes) {
    r.charge();
    if (r.geometryAllocated || bytes != r.geometryBytes || !r.geometryStorage)
        r.fail(CausalEnclosure::Status::preparationFailure);
    r.geometryAllocated = true;
    return r.geometryStorage;
}
inline int strcmp(Replay& r, const char* a, const char* b) {
    r.charge();
    if (!a || !b) r.fail(CausalEnclosure::Status::invalidInput);
    return std::strcmp(a, b);
}
inline Scalar cs_exact_fet_bias(Replay& r, Scalar value, Scalar, Scalar) { r.charge(); return value; }
inline Scalar cs_exact_drain_bias(Replay& r, Scalar value, Scalar) { r.charge(); return value; }
inline Scalar cs_exact_junction_bias(Replay& r, Scalar value, Scalar, Scalar, Scalar, int* check) {
    r.charge(); *check = 0; return value;
}
inline int cs_bsim45_integrate(Replay& r, CKTcircuit* c, Scalar* conductance, Scalar* equivalent,
                             Scalar capacitance, int charge) {
    r.charge();
    switch (charge) { case 11: case 13: case 15: case 17: case 19: case 21: case 23: case 25: break;
        default: r.fail(CausalEnclosure::Status::notCertified); }
    const auto coefficient = r.get(c->CKTag[0]);
    if ((c->CKTmode != 1 && c->CKTmode != 8) || coefficient.lower != 0 || coefficient.upper != 0)
        r.fail(CausalEnclosure::Status::unsupportedProfile);
    (void)r.get(capacitance);
    *conductance = r.literal(0); *equivalent = r.literal(0); c->CKTstate0[charge + 1] = r.literal(0);
    return 0;
}
}
#endif
