import CoreSpiceDevices
import CoreSpiceEvent

internal enum NativePrescribedVoltageContinuationAssembly {
    typealias A = NativePrescribedVoltageArithmetic
    typealias E = CompensatedEnclosure
    typealias Failure = NativePrescribedVoltageContinuationFailure

    static func certify(
        record: NativeCircuitPreparationRecord,
        slabs: [NativePrescribedVoltageFlow],
        requireAdmittedSourceFamilies: Bool,
        limits: NativePrescribedVoltageContinuationLimits,
        cancellation: CancellationToken
    ) throws(Failure) -> NativePrescribedVoltageContinuation.Payload {
        do {
            guard let control = record.constitutiveBacking?.control else {
                throw Failure.missingControlledPreparation
            }
            func tick(_ units: Int = 1) throws {
                guard !cancellation.isCancelled, !Task.isCancelled else { throw Failure.cancelled }
                try control.checkpoint(workUnits: units, cancellation: cancellation)
                guard !cancellation.isCancelled, !Task.isCancelled else { throw Failure.cancelled }
            }
            try tick(0)
            guard !slabs.isEmpty,
                  limits.maximumSlabs > 0,
                  slabs.count <= limits.maximumSlabs,
                  limits.maximumRetainedBytes > 0,
                  limits.maximumWorkspaceBytes > 0 else {
                throw Failure.invalidInput
            }

            let retainedBytes = try A.add(
                MemoryLayout<NativePrescribedVoltageContinuation.Payload>.stride,
                A.multiply(slabs.count, MemoryLayout<NativePrescribedVoltageFlow>.stride)
            )
            let workspaceBytes = MemoryLayout<E>.stride * 4 + NativePrescribedVoltageTime.workspaceBytes
            guard retainedBytes <= limits.maximumRetainedBytes,
                  workspaceBytes <= limits.maximumWorkspaceBytes else {
                throw Failure.capacityExceeded
            }

            var totalDuration = try E(center: .zero)
            do {
                let scratch = try control.reserveStorage(byteCount: workspaceBytes, cancellation: cancellation)
                defer { withExtendedLifetime(scratch) {} }
                try tick(0)

                for index in slabs.indices {
                    try tick()
                    let slab = slabs[index]
                    guard let slabControl = slab.payload.preparation.constitutiveBacking?.control,
                          slabControl === control else {
                        throw Failure.wrongOwner
                    }
                    if requireAdmittedSourceFamilies && !slab.hasAdmittedSourceFamilies {
                        throw Failure.uncertified(.missingAdmittedSourceFamilies(slabIndex: index))
                    }
                    totalDuration = try totalDuration.adding(E(center: slab.payload.request.duration))
                }

                for index in 0..<(slabs.count - 1) {
                    try tick()
                    let prev = slabs[index].payload
                    let next = slabs[index + 1].payload

                    // 1. Structural & branch partition match
                    guard prev.window.dynamic == next.initial.dynamic,
                          prev.window.algebraic == next.initial.algebraic,
                          prev.window.checkedLower.count == next.initial.checkedLower.count,
                          prev.window.checkedUpper.count == next.initial.checkedUpper.count,
                          prev.sources.count == next.sources.count,
                          prev.chargeLower.count == next.chargeLower.count else {
                        throw Failure.uncertified(.branchMismatch(slabIndex: index))
                    }

                    // Membership in a rounded sum interval permits both gaps and overlaps.
                    try tick(39)
                    guard NativePrescribedVoltageTime.compare(prev.request.startTime, prev.request.duration,
                        next.request.startTime) == 0 else {
                        throw Failure.uncertified(.timeGapOrMismatch(slabIndex: index))
                    }

                    // 3. Whole-coordinate inclusion: prev window checked Z contained in next initial checked Z
                    let k = prev.window.checkedLower.count
                    for row in 0..<k {
                        try tick(2)
                        guard A.ordered(next.initial.checkedLower[row], prev.window.checkedLower[row]),
                              A.ordered(prev.window.checkedUpper[row], next.initial.checkedUpper[row]) else {
                            throw Failure.uncertified(.coordinateOutsideNextInitial(slabIndex: index, coordinate: row))
                        }
                    }

                    // 4. Endpoint charge inclusion: prev Picard endpoint charge contained in next charge box
                    let l = prev.chargeLower.count
                    for chargeIndex in 0..<l {
                        try tick(4)
                        let endpoint = try prev.picard.endpoint(at: chargeIndex)
                        let bounds = try A.bounds(endpoint)
                        guard A.ordered(next.chargeLower[chargeIndex], bounds.0),
                              A.ordered(bounds.1, next.chargeUpper[chargeIndex]) else {
                            throw Failure.uncertified(.chargeOutsideNextInitial(slabIndex: index, chargeIndex: chargeIndex))
                        }
                    }

                    // 5. Source identity & normalized continuity
                    let m = prev.sources.count
                    for sourceIndex in 0..<m {
                        try tick(2)
                        let a = prev.request.sources[sourceIndex]
                        let b = next.request.sources[sourceIndex]
                        guard a.deviceIndex == b.deviceIndex,
                              a.zeroVoltage.bitPattern == b.zeroVoltage.bitPattern,
                              a.oneVoltage.bitPattern == b.oneVoltage.bitPattern,
                              a.timeOrigin.bitPattern == b.timeOrigin.bitPattern,
                              a.timeScale.bitPattern == b.timeScale.bitPattern else {
                            throw Failure.invalidBinding
                        }
                        guard prev.sources[sourceIndex].familyAdmission?.family == next.sources[sourceIndex].familyAdmission?.family else {
                            throw Failure.uncertified(.sourceHistoryMismatch(slabIndex: index, sourceIndex: sourceIndex))
                        }
                        guard b.initialNormalized.lowerBound <= a.normalized.lowerBound,
                              a.normalized.upperBound <= b.initialNormalized.upperBound else {
                            throw Failure.uncertified(.sourceOutsideNextInitial(slabIndex: index, sourceIndex: sourceIndex))
                        }
                    }
                }
            }
            try tick(0)
            let lease = try control.reserveNativeStorage(kind: .liveOwnedBytes, byteCount: UInt64(retainedBytes), cancellation: cancellation)
            try tick(0)
            return .init(slabs: slabs, totalDuration: totalDuration, lease: lease)
        } catch let failure as Failure {
            throw failure
        } catch NativeConstitutivePreparationControl.Failure.cancelled {
            throw .cancelled
        } catch NativeConstitutivePreparationControl.Failure.capacityExceeded {
            throw .capacityExceeded
        } catch is CancellationError {
            throw .cancelled
        } catch {
            throw .resourceFailure(error)
        }
    }
}
