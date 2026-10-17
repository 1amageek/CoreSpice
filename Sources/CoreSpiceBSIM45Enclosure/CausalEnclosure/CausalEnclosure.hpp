#ifndef CORE_SPICE_BSIM45_CAUSAL_ENCLOSURE_HPP
#define CORE_SPICE_BSIM45_CAUSAL_ENCLOSURE_HPP

#include "../../CoreSpiceBSIM45/EnclosureArithmetic/Interval.hpp"
#include <array>
#include <cstddef>
#include <cstdint>
#include <span>
#include <string_view>

namespace core_spice::bsim45 {

/// Optional Native raw-preparation and constitutive value enclosure.
class CausalEnclosure {
public:
    using Interval = enclosure::Interval;
    static constexpr std::string_view numericProfileIdentity = "resolved-binary64-parameters-v1";
    enum class Role : std::uint8_t { instance, model };
    enum class Kind : std::uint8_t { real = 1, integer = 2, flag = 3 };
    enum class Capability : std::uint8_t { values, constitutiveDerivatives };
    enum class Status : std::uint8_t {
        ok, invalidInput, unsupportedProfile, unsupportedEnvironment, arithmeticFailure,
        preparationFailure, topologyMismatch, notCertified, capacity, cancelled, ownerRefused,
        allocationFailure = 12, internalFailure = 13, seamNotCertified = 14
    };
    struct Assignment {
        Role role;
        std::int32_t selector;
        Kind kind;
        Interval value;
    };
    struct Input {
        std::string_view numericProfile;
        int polarity;
        std::span<const Assignment> assignments;
        Interval ambientKelvin, nominalKelvin;
        Interval multiplier{1, 1};
        Interval gmin{0, 0};
        std::array<Interval, 13> bias{};
        Capability capability{Capability::values};
    };
    struct Limits {
        std::uint64_t maximumWorkUnits;
        std::uint64_t maximumBranchReplays;
        std::size_t maximumBranchDecisions;
        std::size_t maximumInputBoxes;
        std::size_t maximumStorageBytes;
        std::uint32_t maximumDiagnostics;
        std::uint32_t maximumStressIterations;
    };
    struct Budget {
        struct FailureContext {
            Status status{Status::ok};
            enclosure::Status arithmeticStatus{enclosure::Status::ok};
            std::uint32_t sourceOrdinal{UINT32_MAX};
        };
        FailureContext lastFailure{};
        std::uint64_t workUnits{0}, branchReplays{0};
        std::size_t inputBoxes{0}, peakStorageBytes{0};
        Status (*checkpoint)(void*) noexcept{nullptr};
        void* context{nullptr};
    };
    struct Topology {
        int nodeCount{0}, drainPrime{0}, sourcePrime{0}, gatePrime{0}, gateMid{0};
        int bodyPrime{0}, drainBody{0}, sourceBody{0}, chargeNode{0};
        bool operator==(const Topology&) const = default;
    };
    struct Output {
        struct Diagnostic {
            std::uint32_t site{0}, code{0};
            int role{0}, selector{0};
            Interval value{};
        };
        std::array<Interval, 13> current{}, charge{};
        Topology topology{};
        std::uint32_t maximumPathDiagnostics{0};
        std::uint32_t diagnosticCount{0};
        std::array<Diagnostic, 128> diagnostics{};
    };

    struct DerivativeOutput {
        Output values;
        std::array<Interval, 169> dCurrent_dBias{}, dCharge_dBias{};
    };

    /// All possible branches must succeed; failure leaves output unchanged.
    static Status enclose(const Input&, const Limits&, Budget&, Output&) noexcept;

    /// Same-source partials on strictly smooth bias boxes; no equality-face authority.
    static Status encloseDerivatives(const Input&, const Limits&, Budget&, DerivativeOutput&) noexcept;
};

}
#endif
