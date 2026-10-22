import CircuiteFoundation
import CoreSpiceDevices
import CoreSpiceIR
import CoreSpiceParsedIR

/// A source law over the complete executed time domain, separate from solved voltages.
public struct SPICEPrescribedSupplyCoverage: Sendable {
    public let binding: SPICESupplyBinding
    public let timeDomain: ClosedRange<Double>
    public let sourceInputIdentity: ContentDigest
    public let conditionIdentity: ContentDigest
    package let waveform: Waveform
    private let reservation: SPICESourceStorageReservation

    package init(binding: SPICESupplyBinding, timeDomain: ClosedRange<Double>, sourceInputIdentity: ContentDigest,
        conditionIdentity: ContentDigest, waveform: Waveform, reservation: SPICESourceStorageReservation) {
        self.binding = binding; self.timeDomain = timeDomain; self.sourceInputIdentity = sourceInputIdentity
        self.conditionIdentity = conditionIdentity; self.waveform = waveform; self.reservation = reservation
    }

    /// Checks exact provenance and complete containment before consuming the law.
    public func validate(binding: SPICESupplyBinding, sourceInputIdentity: ContentDigest,
        conditionIdentity: ContentDigest, covering required: ClosedRange<Double>) throws(Failure) {
        guard self.binding.sourceName.lowercased() == binding.sourceName.lowercased(),
              self.binding.positiveNode == binding.positiveNode, self.binding.negativeNode == binding.negativeNode,
              self.sourceInputIdentity == sourceInputIdentity else { throw .sourceMismatch }
        guard self.conditionIdentity == conditionIdentity else { throw .conditionMismatch }
        guard required.lowerBound.isFinite, required.upperBound.isFinite,
              required.lowerBound >= timeDomain.lowerBound, required.upperBound <= timeDomain.upperBound else {
            throw .missingTimeCoverage
        }
    }

    public func value(at time: Double) throws(Failure) -> Double {
        guard time.isFinite, timeDomain.contains(time) else { throw .missingTimeCoverage }
        let value = waveform.value(at: time)
        guard value.isFinite else { throw .nonfiniteValue }
        return value
    }

    public enum Failure: Error, Sendable, Equatable {
        case sourceMismatch, conditionMismatch, missingTimeCoverage, nonfiniteValue
    }
}
