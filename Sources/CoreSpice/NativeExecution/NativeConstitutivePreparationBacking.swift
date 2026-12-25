import CoreSpiceParsedIR
import OSDIRuntime

/// Immutable programs share their original leases without retaining closed model owners.
internal struct NativeConstitutivePreparationBacking: Sendable {
    let programs: [OSDIPrecisionProgram]
    /// Compiled position of a native factory without original-equation provenance.
    let unverifiedProducer: Int?
    let control: NativeConstitutivePreparationControl
    let storage: SPICESourceStorageReservation
}
