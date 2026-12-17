---- MODULE Layout ----
EXTENDS Naturals, FiniteSets
CONSTANT T
VARIABLES h,w
vars == <<h,w>>
Init == /\ h \in 1..T /\ w \in 1..(3*T+1)
Slot(i,j) == LET s == (j \div T) * T
                 k == IF w-s<T THEN w-s ELSE T
             IN h*s + i*k + (j-s)
Safe == {Slot(i,j) : i \in 0..(h-1), j \in 0..(w-1)} = 0..(h*w-1)
Next == UNCHANGED vars
====
