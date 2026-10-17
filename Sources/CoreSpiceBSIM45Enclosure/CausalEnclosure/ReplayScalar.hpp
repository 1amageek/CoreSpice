#ifndef CORE_SPICE_BSIM45_REPLAY_SCALAR_HPP
#define CORE_SPICE_BSIM45_REPLAY_SCALAR_HPP
#include "CausalEnclosure.hpp"

namespace core_spice::bsim45::replay {
class Replay;
/// Numeric state stays small; gradient indices belong only to their creating replay.
struct ReplayScalar {
    enclosure::Interval value{};
    bool initialized{false};
    ReplayScalar() = default;
    ReplayScalar(enclosure::Interval v, bool i) : value(v), initialized(i) {}
private:
    friend class Replay;
    std::uint32_t gradientIndex{UINT32_MAX};
};
static_assert(sizeof(ReplayScalar) == 24, "Indexed jets must preserve value scalar storage");
}
#endif
