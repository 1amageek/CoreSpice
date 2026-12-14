import CoreSpiceMOSContracts

/// Accepts the complete step and byte cost or declines without consuming work.
package protocol NetlistTextCharging: MOSResolutionControlling {
    func chargeTextIfAvailable(units: UInt64) throws(MOSResolutionFailure) -> Bool
}
