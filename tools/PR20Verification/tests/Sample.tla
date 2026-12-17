---- MODULE Sample ----
EXTENDS Naturals, FiniteSets
VARIABLES members, exited, seen, result
vars == <<members, exited, seen, result>>
Init == /\ members \in SUBSET {1,2,3}
        /\ exited = {} /\ seen = {} /\ result = "reading"
Read == /\ result = "reading"
        /\ \E m \in members \ (seen \cup exited):
              \/ /\ seen' = seen \cup {m} /\ UNCHANGED exited
              \/ /\ exited' = exited \cup {m} /\ UNCHANGED seen
        /\ UNCHANGED <<members, result>>
End == /\ result = "reading"
       /\ \/ result' = "failed"
          \/ /\ members = seen \cup exited
             /\ result' = IF seen = {} THEN "empty" ELSE "live"
       /\ UNCHANGED <<seen, exited, members>>
Next == Read \/ End \/ (result # "reading" /\ UNCHANGED vars)
Safe == /\ seen \cap exited = {}
        /\ (result = "empty" => members = exited)
        /\ (result = "live" => seen # {} /\ seen = members \ exited)
====
