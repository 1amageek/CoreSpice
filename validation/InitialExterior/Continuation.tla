--------------------- MODULE Continuation -----------------------
EXTENDS Naturals
VARIABLES pc, leases, cancel, checked, faults
vars == <<pc, leases, cancel, checked, faults>>
Init == /\ pc = "reserve" /\ leases = 0 /\ cancel = FALSE /\ checked = 0
        /\ faults \in SUBSET {1,2}
Cancel == /\ pc \in {"reserve","check","commit"} /\ ~cancel
          /\ cancel' = TRUE /\ UNCHANGED <<pc, leases, checked, faults>>
Step == /\ pc \in {"reserve","check","commit"}
        /\ UNCHANGED <<cancel, faults>>
        /\ CASE cancel \/ (pc = "check" /\ checked+1 \in faults) ->
                /\ pc' = "rejected" /\ leases' = 0 /\ UNCHANGED checked
             [] pc = "reserve" /\ ~cancel ->
                /\ pc' = "check" /\ leases' = 1 /\ UNCHANGED checked
             [] pc = "check" /\ ~cancel /\ checked+1 \notin faults ->
                /\ checked' = checked+1
                /\ pc' = IF checked = 1 THEN "commit" ELSE "check"
                /\ leases' = IF checked = 1 THEN 0 ELSE 1
             [] pc = "commit" /\ ~cancel ->
                /\ pc' = "published" /\ leases' = 1 /\ UNCHANGED checked
Finish == /\ pc \in {"rejected","published"} /\ UNCHANGED vars
Next == Step \/ Cancel \/ Finish
Safe == /\ (pc = "published" => ~cancel /\ faults = {} /\ checked = 2 /\ leases = 1)
        /\ (pc = "rejected" => leases = 0)
===================================================================
