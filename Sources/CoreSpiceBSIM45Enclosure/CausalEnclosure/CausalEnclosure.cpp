#include "ReplayHost.hpp"
#include <algorithm>
#include <new>
#include <numeric>
#include <stdexcept>
#include <type_traits>

namespace core_spice::bsim45::replay {
#include "../../CoreSpiceBSIM45/Kernel/admission.inc"
#include "Generated/GeneratedReplay.inc"

using E = CausalEnclosure;

static void initialize(Replay& r, SourceOwner& h, const E::Input& input,
                       const std::vector<enclosure::Interval>& box) {
    clearRecord(r, h.model); clearRecord(r, h.instance); clearRecord(r, h.geometry);
    clearScalarArray(r, h.states); clearScalarArray(r, h.bias); clearScalarArray(r, h.rhs);
    clearScalarArray(r, h.matrix.values); clearScalarArray(r, h.result.current);
    clearScalarArray(r, h.result.charge); clearScalarArray(r, h.result.conductance);
    clearScalarArray(r, h.result.capacitance);
    auto& c = h.circuit;
    clearScalarArray(r, c.CKTag); clearScalarArray(r, c.CKTdeltaOld);
    c.CKTomega = c.CKTdelta = r.literal(0);
    c.CKTabstol = r.literal(1e-12); c.CKTreltol = r.literal(1e-3); c.CKTvoltTol = r.literal(1e-6);
    const auto offset = input.assignments.size();
    c.CKTtemp = r.input(box[offset]); c.CKTnomTemp = r.input(box[offset + 1]); c.CKTgmin = r.input(box[offset + 3]);
    c.CKTrhs = h.rhs; c.CKTrhsOld = h.bias;
    c.CKTstate0 = h.states[0]; c.CKTstate1 = h.states[1]; c.CKTstate2 = h.states[2];
    for (int n = 0; n < 3; ++n) c.CKTstates[n] = h.states[n];
    c.diagnosticLimit = r.limits.maximumDiagnostics;
    h.model.BSIM4instances = &h.instance; h.model.BSIM4modName = "CoreSpiceBSIM45Enclosure";
    h.model.BSIM4type = input.polarity; h.model.BSIM4typeGiven = 1;
    h.model.BSIM4version = h.version; h.model.BSIM4versionGiven = 1;
    h.instance.BSIM4modPtr = &h.model; h.instance.BSIM4name = "M1";
    h.instance.BSIM4dNode = 1; h.instance.BSIM4gNodeExt = 2; h.instance.BSIM4sNode = 3; h.instance.BSIM4bNode = 4;
    r.geometryStorage = &h.geometry; r.geometryBytes = sizeof(h.geometry);
}

static void rawPrepare(Replay& r, SourceOwner& h, const E::Input& input,
                       const std::vector<enclosure::Interval>& box) {
    for (std::size_t n = 0; n < input.assignments.size(); ++n) {
        r.charge();
        const auto& assignment = input.assignments[n];
        const int role = static_cast<int>(assignment.role), kind = static_cast<int>(assignment.kind);
        if ((role != 0 && role != 1) || kind < 1 || kind > 3 || parameter_kind(role, assignment.selector) != kind)
            r.fail(E::Status::invalidInput);
        if (role == 1 && (assignment.selector == 193 || assignment.selector == 844 || assignment.selector == 845))
            r.fail(E::Status::invalidInput);
        const auto value = r.input(box[n]);
        if (!selector_valid(r, role, assignment.selector, value)) r.fail(E::Status::invalidInput);
        IFvalue native;
        if (kind == 1) native.rValue = value;
        else {
            native.iValue = r.integer(value, UINT32_MAX);
            const auto v = r.get(value);
            if (v.lower != native.iValue || v.upper != native.iValue ||
                (kind == 3 && native.iValue != 0 && native.iValue != 1)) r.fail(E::Status::invalidInput);
        }
        const int status = role == 1 ? cs_bsim45_mParam(r, assignment.selector, &native, &h.model)
                                    : cs_bsim45_param(r, assignment.selector, &native, &h.instance, nullptr);
        if (status) r.fail(E::Status::invalidInput);
    }
    int states = 0;
    if (cs_bsim45_setup(r, &h.matrix, &h.model, &h.circuit, &states) || states != 29)
        r.fail(E::Status::preparationFailure);
    const auto& m = h.model; const auto& i = h.instance;
    if (m.BSIM4mobMod != 0 || m.BSIM4capMod != 2 || m.BSIM4dioMod != 1 || i.BSIM4rbodyMod != 1 ||
        m.BSIM4rdsMod != 0 || i.BSIM4rgateMod != 0 || m.BSIM4igcMod != 0 || m.BSIM4igbMod != 0 ||
        i.BSIM4trnqsMod != 0 || i.BSIM4acnqsMod != 0 || m.BSIM4tempMod != 0 || i.BSIM4geoMod != 0 || m.BSIM4perMod != 1)
        r.fail(E::Status::unsupportedProfile);
    const auto xpart = r.get(m.BSIM4xpart);
    if (xpart.lower != 0 || xpart.upper != 0) r.fail(E::Status::unsupportedProfile);
    const auto nf = r.get(i.BSIM4nf), sa = r.get(i.BSIM4sa), sb = r.get(i.BSIM4sb), sd = r.get(i.BSIM4sd);
    if (nf.lower < 1 || nf.upper > std::numeric_limits<int>::max()) r.fail(E::Status::invalidInput);
    if (sa.upper > 0 && sb.upper > 0 && (nf.lower <= 1 || sd.upper > 0) &&
        std::ceil(nf.upper) > r.limits.maximumStressIterations) r.fail(E::Status::capacity);
    if (cs_bsim45_temp(r, &h.model, &h.circuit) || h.circuit.fatalSeen || h.circuit.diagnosticOverflow)
        r.fail(E::Status::preparationFailure);
    if (i.pParam != &h.geometry || h.circuit.nodeCount > 12) r.fail(E::Status::notCertified);
}

template<class Result> static E::Output& valueOutput(Result& output) {
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) return output.values;
    else return output;
}

template<class Result> static const E::Output& valueOutput(const Result& output) {
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) return output.values;
    else return output;
}

template<class Result>
static Result onePath(Replay& r, const E::Input& input,
                         const std::vector<enclosure::Interval>& box) {
    SourceOwner h;
    initialize(r, h, input, box); rawPrepare(r, h, input, box);
    const auto offset = input.assignments.size();
    for (int n = 0; n < 13; ++n) {
        const auto value = box[offset + 4 + n];
        if ((n == 0 || n > h.circuit.nodeCount || n == h.instance.BSIM4qNode) &&
            (value.lower != 0 || value.upper != 0)) r.fail(E::Status::invalidInput);
        const bool active = n != 0 && n <= h.circuit.nodeCount && n != h.instance.BSIM4qNode;
        h.bias[n] = r.biasInput(value, static_cast<std::size_t>(n), active);
    }
    h.circuit.CKTmode = 8;
    seed_exact_bias(r, &h);
    if (cs_bsim45_load(r, &h.model, &h.circuit)) r.fail(E::Status::notCertified);
    h.circuit.CKTmode = 1;
    clearScalarArray(r, h.matrix.values); clearScalarArray(r, h.rhs);
    if (cs_bsim45_load(r, &h.model, &h.circuit)) r.fail(E::Status::notCertified);
    for (int row = 0; row < 13; ++row) {
        if (h.instance.BSIM4qNode && row == h.instance.BSIM4qNode) continue;
        h.result.current[row] = r.sub(r.literal(0), h.rhs[row], UINT32_MAX);
        for (int column = 0; column < 13; ++column) {
            if (h.instance.BSIM4qNode && column == h.instance.BSIM4qNode) continue;
            const auto value = h.matrix.values[row][column][0];
            h.result.conductance[row * 13 + column] = value;
            h.result.current[row] = r.add(h.result.current[row], r.mul(value, h.bias[column], UINT32_MAX), UINT32_MAX);
        }
    }
    static_charge(r, &h);
    if (h.circuit.fatalSeen || h.circuit.diagnosticOverflow) r.fail(E::Status::notCertified);
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) r.charge(676);
    Result result;
    auto& values = valueOutput(result);
    const auto multiplier = r.input(box[offset + 2]);
    for (int n = 0; n < 13; ++n) {
        const auto current = r.mul(multiplier, h.result.current[n], UINT32_MAX);
        const auto charge = r.mul(multiplier, h.result.charge[n], UINT32_MAX);
        values.current[n] = r.get(current);
        values.charge[n] = r.get(charge);
        if constexpr (std::is_same_v<Result, E::DerivativeOutput>) {
            for (std::size_t column = 0; column < 13; ++column) {
                r.charge(4);
                result.dCurrent_dBias[n * 13 + column] = r.partial(current, column);
                result.dCharge_dBias[n * 13 + column] = r.partial(charge, column);
            }
        }
    }
    const auto& i = h.instance;
    values.topology = {h.circuit.nodeCount, i.BSIM4dNodePrime, i.BSIM4sNodePrime, i.BSIM4gNodePrime,
        i.BSIM4gNodeMid, i.BSIM4bNodePrime, i.BSIM4dbNode, i.BSIM4sbNode, i.BSIM4qNode};
    values.maximumPathDiagnostics = values.diagnosticCount = h.circuit.diagnosticCount;
    values.diagnostics = h.circuit.diagnostics;
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) r.charge(676);
    r.checkpoint();
    return result;
}

template<class Result>
static void merge(Replay& r, Result& target, const Result& source) {
    auto& a = valueOutput(target);
    const auto& b = valueOutput(source);
    if (a.topology != b.topology) r.fail(E::Status::topologyMismatch);
    for (std::size_t n = 0; n < 13; ++n) {
        r.charge();
        enclosure::Interval out;
        const auto currentStatus = enclosure::hull(a.current[n], b.current[n], out);
        a.current[n] = r.get(r.checked(currentStatus, out));
        const auto chargeStatus = enclosure::hull(a.charge[n], b.charge[n], out);
        a.charge[n] = r.get(r.checked(chargeStatus, out));
    }
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) {
        for (std::size_t n = 0; n < 169; ++n) {
            r.charge(2);
            enclosure::Interval out;
            auto status = enclosure::hull(target.dCurrent_dBias[n], source.dCurrent_dBias[n], out);
            target.dCurrent_dBias[n] = r.get(r.checked(status, out));
            status = enclosure::hull(target.dCharge_dBias[n], source.dCharge_dBias[n], out);
            target.dCharge_dBias[n] = r.get(r.checked(status, out));
        }
    }
    a.maximumPathDiagnostics = std::max(a.maximumPathDiagnostics, b.maximumPathDiagnostics);
    for (std::size_t n = 0; n < b.diagnosticCount; ++n) {
        const auto& item = b.diagnostics[n];
        std::size_t index = 0;
        for (; index < a.diagnosticCount; ++index) {
            r.charge();
            const auto& prior = a.diagnostics[index];
            if (prior.site == item.site && prior.code == item.code && prior.role == item.role && prior.selector == item.selector) break;
        }
        if (index == a.diagnosticCount) {
            if (a.diagnosticCount >= r.limits.maximumDiagnostics || a.diagnosticCount >= a.diagnostics.size())
                r.fail(E::Status::capacity);
            a.diagnostics[a.diagnosticCount++] = item;
        } else {
            enclosure::Interval out;
            const auto status = enclosure::hull(a.diagnostics[index].value, item.value, out);
            a.diagnostics[index].value = r.get(r.checked(status, out));
        }
    }
}

static bool nextPrefix(std::vector<Replay::Decision>& choices) {
    while (!choices.empty() && choices.back().value != 0) choices.pop_back();
    if (choices.empty()) return false;
    choices.back().value = 1;
    return true;
}

struct SplitFrame { std::size_t index; enclosure::Interval parent; double midpoint; bool second; };

template<class Result>
static std::size_t storage(const E::Input& input, const E::Limits& limits) {
    auto add = [](std::size_t a, std::size_t b) {
        if (b > std::numeric_limits<std::size_t>::max() - a) throw Replay::Failure{E::Status::capacity, enclosure::Status::ok, UINT32_MAX};
        return a + b;
    };
    auto multiply = [](std::size_t a, std::size_t b) {
        if (a != 0 && b > std::numeric_limits<std::size_t>::max() / a) throw Replay::Failure{E::Status::capacity, enclosure::Status::ok, UINT32_MAX};
        return a * b;
    };
    auto value = add(sizeof(SourceOwner), 4 * sizeof(Result));
    if constexpr (std::is_same_v<Result, E::DerivativeOutput>) {
        // Bound replay metadata and fixed operand/result jet scratch separately
        // from the arena's checked simultaneous old/new backing buffers.
        value = add(value, add(sizeof(Replay), 3 * 13 * sizeof(enclosure::Interval)));
    }
    value = add(value, multiply(add(input.assignments.size(), 17), sizeof(enclosure::Interval)));
    value = add(value, multiply(limits.maximumBranchDecisions, sizeof(Replay::Decision)));
    return add(value, multiply(limits.maximumInputBoxes, sizeof(SplitFrame)));
}

template<class Result>
static Result run(const E::Input& input, const E::Limits& limits, E::Budget& budget) {
    std::vector<Replay::Decision> choices;
    Replay control(limits, budget, choices);
    control.checkpoint();
    const auto environment = enclosure::validate_environment();
    if (environment != enclosure::Status::ok) control.fail(E::Status::unsupportedEnvironment, UINT32_MAX, environment);
    if (input.numericProfile != E::numericProfileIdentity || (input.polarity != 1 && input.polarity != -1) ||
        limits.maximumDiagnostics > 128 || limits.maximumStressIterations == 0) control.fail(E::Status::invalidInput);
    constexpr bool derivatives = std::is_same_v<Result, E::DerivativeOutput>;
    const auto requiredCapability = derivatives ? E::Capability::constitutiveDerivatives : E::Capability::values;
    if (input.capability != requiredCapability) control.fail(E::Status::invalidInput);
    const auto bytes = storage<Result>(input, limits);
    if (bytes > limits.maximumStorageBytes) control.fail(E::Status::capacity);
    budget.peakStorageBytes = std::max(budget.peakStorageBytes, bytes);
    choices.reserve(limits.maximumBranchDecisions);
    std::vector<enclosure::Interval> box;
    box.reserve(input.assignments.size() + 17);
    for (const auto& assignment : input.assignments) {
        const auto value = control.get(control.input(assignment.value));
        if (value.lower != value.upper) control.fail(E::Status::unsupportedProfile);
        box.push_back(value);
    }
    box.push_back(control.get(control.input(input.ambientKelvin)));
    box.push_back(control.get(control.input(input.nominalKelvin)));
    box.push_back(control.get(control.input(input.multiplier)));
    box.push_back(control.get(control.input(input.gmin)));
    const auto offset = input.assignments.size();
    if (box[offset].lower <= 0 || box[offset + 1].lower <= 0 || box[offset + 2].lower <= 0 || box[offset + 3].lower < 0)
        control.fail(E::Status::invalidInput);
    for (auto bias : input.bias) box.push_back(control.get(control.input(bias)));
    std::vector<SplitFrame> splits; splits.reserve(limits.maximumInputBoxes);
    if constexpr (derivatives) control.charge(676);
    Result aggregate;
    bool hasAggregate = false;
    for (;;) {
        if (budget.inputBoxes >= limits.maximumInputBoxes) control.fail(E::Status::capacity);
        ++budget.inputBoxes; choices.clear();
        if constexpr (derivatives) control.charge(676);
        Result local;
        bool hasLocal = false, requiresSplit = false;
        do {
            control.checkpoint();
            if (budget.branchReplays >= limits.maximumBranchReplays) control.fail(E::Status::capacity);
            ++budget.branchReplays;
            Replay replay(limits, budget, choices, derivatives, bytes);
            try {
                const auto result = onePath<Result>(replay, input, box);
                choices.resize(replay.decision);
                if (hasLocal) merge(control, local, result);
                else {
                    if constexpr (derivatives) control.charge(676);
                    local = result; hasLocal = true;
                }
            } catch (const Replay::Failure& error) {
                if (error.status != E::Status::arithmeticFailure || error.arithmetic != enclosure::Status::domain) throw;
                requiresSplit = true; break;
            }
        } while (nextPrefix(choices));
        if (requiresSplit) {
            control.charge();
            std::size_t index = box.size(); double best = 0, midpoint = 0;
            for (std::size_t n = 0; n < box.size(); ++n) {
                control.charge();
                const auto value = box[n];
                const double middle = std::midpoint(value.lower, value.upper);
                if (!(middle > value.lower && middle < value.upper)) continue;
                const double scale = std::max({std::abs(value.lower), std::abs(value.upper), std::numeric_limits<double>::min()});
                const double score = value.upper / scale - value.lower / scale;
                if (score > best) { best = score; index = n; midpoint = middle; }
            }
            if (index == box.size()) control.fail(E::Status::notCertified);
            if (splits.size() >= limits.maximumInputBoxes) control.fail(E::Status::capacity);
            splits.push_back({index, box[index], midpoint, false});
            box[index].upper = midpoint;
            continue;
        }
        if (!hasLocal) control.fail(E::Status::notCertified);
        if (hasAggregate) merge(control, aggregate, local);
        else {
            if constexpr (derivatives) control.charge(676);
            aggregate = local; hasAggregate = true;
        }
        bool more = false;
        while (!splits.empty()) {
            auto& frame = splits.back();
            box[frame.index] = frame.parent;
            if (!frame.second) {
                frame.second = true; box[frame.index].lower = frame.midpoint; more = true; break;
            }
            splits.pop_back();
        }
        if (!more) {
            // Cover the return and final atomic public-output copy before either occurs.
            if constexpr (derivatives) control.charge(1352);
            control.checkpoint(); return aggregate;
        }
    }
}
}

namespace core_spice::bsim45 {
CausalEnclosure::Status CausalEnclosure::enclose(const Input& input, const Limits& limits,
                                               Budget& budget, Output& output) noexcept {
    budget.lastFailure = {};
    try {
        const auto candidate = replay::run<Output>(input, limits, budget);
        output = candidate;
        return Status::ok;
    } catch (const replay::Replay::Failure& error) {
        budget.lastFailure = {error.status, error.arithmetic, error.site};
        return error.status;
    } catch (const std::bad_alloc&) {
        budget.lastFailure = {Status::allocationFailure, enclosure::Status::ok, UINT32_MAX};
        return Status::allocationFailure;
    } catch (const std::length_error&) {
        budget.lastFailure = {Status::capacity, enclosure::Status::ok, UINT32_MAX};
        return Status::capacity;
    } catch (...) {
        budget.lastFailure = {Status::internalFailure, enclosure::Status::ok, UINT32_MAX};
        return Status::internalFailure;
    }
}
CausalEnclosure::Status CausalEnclosure::encloseDerivatives(const Input& input, const Limits& limits,
                                                          Budget& budget, DerivativeOutput& output) noexcept {
    budget.lastFailure = {};
    try {
        const auto candidate = replay::run<DerivativeOutput>(input, limits, budget);
        output = candidate;
        return Status::ok;
    } catch (const replay::Replay::Failure& error) {
        budget.lastFailure = {error.status, error.arithmetic, error.site};
        return error.status;
    } catch (const std::bad_alloc&) {
        budget.lastFailure = {Status::allocationFailure, enclosure::Status::ok, UINT32_MAX};
        return Status::allocationFailure;
    } catch (const std::length_error&) {
        budget.lastFailure = {Status::capacity, enclosure::Status::ok, UINT32_MAX};
        return Status::capacity;
    } catch (...) {
        budget.lastFailure = {Status::internalFailure, enclosure::Status::ok, UINT32_MAX};
        return Status::internalFailure;
    }
}
}
