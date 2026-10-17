#ifndef CORE_SPICE_BSIM45_REPLAY_SCALAR_HPP
#define CORE_SPICE_BSIM45_REPLAY_SCALAR_HPP
#include "CausalEnclosure.hpp"

namespace core_spice::bsim45::replay {
/// An uninitialized C temporary cannot silently become a zero-valued enclosure.
struct ReplayScalar {
    enclosure::Interval value{};
    bool initialized{false};
};
}
#endif
