-------------------------- MODULE Boundaries --------------------------
EXTENDS Naturals
VARIABLES stage, evidence, outcome, scratch, missing
vars == <<stage, evidence, outcome, scratch, missing>>
Init == /\ stage = 1 /\ evidence = {} /\ outcome = "pending" /\ scratch = FALSE
        /\ missing \in SUBSET (1..5)
Acquire == /\ outcome = "pending" /\ ~scratch /\ stage <= 5
           /\ scratch' = TRUE /\ UNCHANGED <<stage, evidence, outcome, missing>>
Check == /\ outcome = "pending" /\ scratch /\ stage \notin missing
         /\ stage' = stage+1 /\ evidence' = evidence \cup {stage}
         /\ scratch' = FALSE /\ UNCHANGED <<outcome, missing>>
Refuse == /\ outcome = "pending" /\ outcome' = "rejected" /\ scratch' = FALSE
          /\ UNCHANGED <<stage, evidence, missing>>
Publish == /\ outcome = "pending" /\ stage = 6 /\ ~scratch
           /\ outcome' = "published" /\ UNCHANGED <<stage,evidence,scratch,missing>>
Next == Acquire \/ Check \/ Refuse \/ Publish \/ (outcome # "pending" /\ UNCHANGED vars)
Safe == /\ (outcome # "pending" => ~scratch)
        /\ (outcome = "published" => missing = {} /\ evidence = 1..5)
=======================================================================
