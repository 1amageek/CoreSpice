---- MODULE Sections ----
EXTENDS Naturals, FiniteSets
CONSTANT N
VARIABLES phase, copied, live
vars == <<phase, copied, live>>
Init == /\ phase = "packing" /\ copied = 0 /\ live = 1..N
Copy == /\ phase = "packing" /\ copied < N /\ live = (copied+1)..N
        /\ copied' = copied+1 /\ UNCHANGED <<phase,live>>
Retire == /\ phase = "packing" /\ copied \in live
          /\ live' = live \ {copied} /\ UNCHANGED <<phase,copied>>
Check == /\ phase = "packing" /\ copied = N /\ live = {}
         /\ phase' = "checking" /\ UNCHANGED <<copied,live>>
Publish == /\ phase = "checking" /\ phase' = "published"
           /\ UNCHANGED <<copied,live>>
Fail == /\ phase \in {"packing","checking"} /\ phase' = "failed"
        /\ UNCHANGED <<copied,live>>
Cleanup == /\ phase = "failed" /\ live # {}
           /\ \E i \in live: live' = live \ {i}
           /\ UNCHANGED <<phase,copied>>
Next == Copy \/ Retire \/ Check \/ Publish \/ Fail \/ Cleanup \/ UNCHANGED vars
Safe == /\ phase = "packing" => live \in {(copied+1)..N, copied..N} /\ live \subseteq 1..N
        /\ phase \in {"checking","published"} => copied = N /\ live = {}
        /\ phase = "failed" => live \subseteq 1..N
====
