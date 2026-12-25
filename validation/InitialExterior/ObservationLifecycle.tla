---------------------- MODULE ObservationLifecycle ----------------------
EXTENDS Naturals, FiniteSets, Sequences

CONSTANT Limit
VARIABLES pc, cancellations, observed, outcome, callbackFailed,
          work, pending, additional, externalHeld, temporary, retained,
          references, peak, reservationCalls, releases, reused

vars == <<pc, cancellations, observed, outcome, callbackFailed,
          work, pending, additional, externalHeld, temporary, retained,
          references, peak, reservationCalls, releases, reused>>

Init == /\ pc = "before1" /\ cancellations = {} /\ observed = FALSE
        /\ outcome = "none" /\ callbackFailed = FALSE /\ work = 0
        /\ pending = 0 /\ additional = 0 /\ externalHeld = FALSE
        /\ temporary = 0 /\ retained = 0 /\ references = 0
        /\ peak = 0 /\ reservationCalls = 0 /\ releases = 0 /\ reused = FALSE

Cancel == /\ pc \notin {"done", "released", "reused"}
          /\ \E s \in {"preparation", "invocation", "task"} \ cancellations:
                cancellations' = cancellations \cup {s}
          /\ UNCHANGED <<pc, observed, outcome, callbackFailed, work,
                pending, additional, externalHeld, temporary, retained,
                references, peak, reservationCalls, releases, reused>>

ToString(i) == CASE i = 1 -> "1" [] i = 2 -> "2" [] i = 3 -> "3"
                   [] i = 4 -> "4" [] i = 5 -> "5"

Before(i) == /\ pc = "before" \o ToString(i)
             /\ IF cancellations # {} THEN
                   /\ observed' = TRUE /\ outcome' = "cancelled" /\ pc' = "cleanup"
                ELSE /\ observed' = observed /\ outcome' = outcome
                     /\ pc' = "call" \o ToString(i)
             /\ UNCHANGED <<cancellations, callbackFailed, work, pending,
                  additional, externalHeld, temporary, retained, references,
                  peak, reservationCalls, releases, reused>>

\* Each callback either returns, throws, or also cancels any one cancellation source.
\* Callback failure is captured before the post-callback cancellation observation.
Callback(i) ==
  /\ pc = "call" \o ToString(i) /\ ~observed
  /\ \E fail \in BOOLEAN, signal \in {"none", "preparation", "invocation", "task"}:
       /\ cancellations' = IF signal = "none" THEN cancellations ELSE cancellations \cup {signal}
       /\ callbackFailed' = fail
       /\ outcome' = IF fail THEN "callbackFailure" ELSE outcome
       /\ pc' = IF fail THEN "cleanup" ELSE "after" \o ToString(i)
       /\ work' = IF i = 2 THEN work + 1 ELSE work
       /\ externalHeld' = IF i = 4 /\ ~fail THEN TRUE ELSE externalHeld
       /\ reservationCalls' = IF i = 4 THEN reservationCalls + 1 ELSE reservationCalls
  /\ UNCHANGED <<observed, pending, additional, temporary, retained,
                  references, peak, releases, reused>>

After(i) ==
  /\ pc = "after" \o ToString(i)
  /\ IF cancellations # {} THEN
        /\ observed' = TRUE /\ outcome' = "cancelled" /\ pc' = "cleanup"
        /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
     ELSE
        /\ observed' = observed /\ outcome' = outcome
        /\ CASE i = 1 -> /\ pc' = "before2" /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
             [] i = 2 -> /\ pc' = "before3" /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
             [] i = 3 -> /\ pc' = "admit" /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
             [] i = 4 -> /\ pc' = "before5" /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
             [] i = 5 -> /\ pc' = "commit" /\ UNCHANGED <<pending, additional, temporary, retained, references, peak>>
  /\ UNCHANGED <<cancellations, callbackFailed, work, externalHeld,
                 reservationCalls, releases, reused>>

Admit == /\ pc = "admit" /\ ~observed
         /\ IF cancellations # {} THEN
               /\ observed' = TRUE /\ outcome' = "cancelled" /\ pc' = "cleanup"
               /\ UNCHANGED <<pending, additional, peak>>
            ELSE IF 2 > Limit THEN
                 /\ outcome' = "capacity" /\ pc' = "cleanup"
                 /\ UNCHANGED <<observed, pending, additional, peak>>
            ELSE /\ pending' = 1 /\ additional' = 2
                 /\ peak' = 2 /\ pc' = "before4"
                 /\ UNCHANGED <<observed, outcome>>
         /\ UNCHANGED <<cancellations, callbackFailed, work, externalHeld,
              temporary, retained, references, reservationCalls, releases, reused>>

Commit == /\ pc = "commit"
          /\ IF cancellations # {} THEN
                /\ observed' = TRUE /\ outcome' = "cancelled" /\ pc' = "cleanup"
                /\ UNCHANGED <<pending, additional, temporary, retained>>
             ELSE /\ pending' = 0 /\ additional' = 0 /\ temporary' = 1
                  /\ retained' = 1 /\ pc' = "publish"
                  /\ UNCHANGED <<observed, outcome>>
          /\ UNCHANGED <<cancellations, callbackFailed, work, externalHeld,
                references, peak, reservationCalls, releases, reused>>

Publish == /\ pc = "publish"
           /\ IF cancellations # {} THEN
                /\ observed' = TRUE /\ outcome' = "cancelled" /\ pc' = "cleanup"
                /\ references' = 0 /\ temporary' = temporary
              ELSE /\ observed' = observed /\ outcome' = "success" /\ pc' = "done"
                   /\ references' = 2 /\ temporary' = 0
           /\ UNCHANGED <<cancellations, callbackFailed, work, pending,
                additional, externalHeld, retained, peak, reservationCalls, releases, reused>>

Cleanup == /\ pc = "cleanup" /\ pc' = "released"
           /\ pending' = 0 /\ additional' = 0 /\ temporary' = 0 /\ retained' = 0
           /\ references' = 0 /\ externalHeld' = FALSE
           /\ releases' = IF externalHeld THEN releases + 1 ELSE releases
           /\ UNCHANGED <<cancellations, observed, outcome, callbackFailed,
                work, peak, reservationCalls, reused>>

ReleaseCopy == /\ pc = "done" /\ references > 0
               /\ references' = references - 1
               /\ IF references = 1 THEN
                    /\ pc' = "released" /\ retained' = 0 /\ externalHeld' = FALSE
                    /\ releases' = releases + 1
                  ELSE /\ UNCHANGED <<pc, retained, externalHeld, releases>>
               /\ UNCHANGED <<cancellations, observed, outcome, callbackFailed,
                    work, pending, additional, temporary, peak, reservationCalls, reused>>

\* A new call can have a fresh task and invocation token, never a fresh preparation.
Reuse == /\ "preparation" \notin cancellations
         /\ pc = "released" /\ retained = 0 /\ temporary = 0 /\ pending = 0
         /\ pc' = "reused" /\ reused' = TRUE
         /\ UNCHANGED <<cancellations, observed, outcome, callbackFailed,
               work, pending, additional, externalHeld, temporary, retained,
               references, peak, reservationCalls, releases>>

Next == Cancel \/ (\E i \in 1..5: Before(i) \/ Callback(i) \/ After(i))
        \/ Admit \/ Commit \/ Publish \/ Cleanup \/ ReleaseCopy \/ Reuse
Spec == Init /\ [][Next]_vars

TypeOK == /\ cancellations \subseteq {"preparation", "invocation", "task"}
          /\ pending \in 0..1 /\ additional \in 0..2 /\ temporary \in 0..1
          /\ retained \in 0..1 /\ references \in 0..2 /\ peak \in 0..Limit
Capacity == additional + temporary + retained <= Limit
FailurePrecedence == callbackFailed => outcome = "callbackFailure"
NoWorkAfterObservedStop == observed => pc \in {"cleanup", "released", "reused"}
NoCancelledPublication == outcome = "success" => ~observed /\ cancellations = {}
Rollback == pc \in {"released", "reused"} => pending = 0 /\ additional = 0 /\ temporary = 0 /\ retained = 0 /\ ~externalHeld
RetainedUntilFinalReference == references > 0 => retained = 1 /\ externalHeld
TemporaryNotPublished == pc = "done" => temporary = 0 /\ pending = 0 /\ additional = 0
ExactlyOnceRelease == releases <= reservationCalls /\ releases <= 1
FailedAdmissionNoReserve == outcome = "capacity" => reservationCalls = 0 /\ pending = 0 /\ additional = 0
PreparationStopIsFinal == reused => "preparation" \notin cancellations
CompletedRelease == pc \in {"released", "reused"} => (externalHeld = FALSE /\ (peak = 2 /\ outcome = "success" => releases = 1))
WitnessSuccess == ~(pc = "done" /\ outcome = "success")
WitnessRollback == ~(pc = "released" /\ outcome = "cancelled" /\ reservationCalls = 1)
WitnessCallbackFailure == ~(pc = "released" /\ callbackFailed /\ cancellations # {})
WitnessReuse == ~reused
WitnessCapacityRefusal == ~(pc = "released" /\ outcome = "capacity")
=============================================================================
