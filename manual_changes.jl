# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# manual_changes.jl - applies our MANUAL changes to the initial line plan, one at a
# time (no heuristics or metaheuristics), evaluates all KPIs after each step and
# saves solution k as Lineplan_manualk.txt:
#   solutions 1-14  = A, A+B, ..., A+...+N: changes aimed at the weak points of the plan
#   solutions 15-21 = 14 + O, P, Q, R, S, T, U: changes aimed at KPI 1 (lowest TTT)
#   solutions 22-27 = 21 + V, W, X, Y, Z, AA: changes aimed at KPI 3 (fairness, θ = 1.5)
# Solution 27 is our best plan and is also saved as Lineplanbest.txt.
# KPI 3 uses θ = 1.5 (THETA in myfunctions.jl): a passenger is underserved when the
# travel time is more than 1.5 times the shortest ride time that is possible.
# Every change targets a visible weakness of the current plan (a detour stop, a stop
# served by too few lines, or a badly served OD pair) and is motivated below.
# screen_changes.jl only evaluates candidate changes to help us compare them;
# the choice and the motivation of every change are ours.

cd(@__DIR__)
include("myfunctions.jl")

max_lines = 6
max_stops = 20
tp        = 5

network  = readdlm("Network.txt")
OD       = readdlm("Demand.txt")
lineplan = Int.(readdlm("Lineplan.txt"))
best_network = floyd_warshall(Float64.(network))[1]

lines = to_lines(lineplan)            # one vector of stops per line

# --- The three changes ------------------------------------------------------

# A: line 2 - reverse the section from stop 29 to stop 12.
#    Puts 29 next to 18 (5 min road), so the worst-served pair 18<->29 becomes
#    a direct ride, and 26 -> 12 is a direct 5 min road.
function change_A!(lines)
    s = lines[2]
    i, j = findfirst(==(29), s), findfirst(==(12), s)
    s[i:j] = reverse(s[i:j])
    return lines
end

# B: line 6 - remove stop 22.
#    7 -> 22 -> 16 takes 10 min, the direct road 7 -> 16 takes 5 min;
#    stop 22 is still served by lines 1, 3 and 4.
change_B!(lines) = (deleteat!(lines[6], findfirst(==(22), lines[6])); lines)

# C: line 5 - remove stop 5.
#    25 -> 5 -> 21 takes 6 min, the direct road 25 -> 21 takes 3 min;
#    stop 5 is still served by lines 1, 2 and 3.
change_C!(lines) = (deleteat!(lines[5], findfirst(==(5), lines[5])); lines)

# D: line 4 - remove stop 23.
#    26 -> 23 -> 1 takes 7 min, the direct road 26 -> 1 takes 5 min;
#    stop 23 is still served by lines 1, 2, 3 and 5.
change_D!(lines) = (deleteat!(lines[4], findfirst(==(23), lines[4])); lines)

# E: line 2 - insert stop 10 between stops 2 and 15.
#    Stop 10 was served by only ONE line (line 5), so most trips to/from 10 needed a
#    transfer. Roads 2 -> 10 (2 min) and 10 -> 15 (5 min) exist; line 2 had room (18 stops).
function change_E!(lines)
    s = lines[2]; i = findfirst(==(2), s)
    @assert s[i+1] == 15
    insert!(s, i + 1, 10)
    return lines
end

# F: line 5 - insert stop 19 between stops 23 and 1.
#    Stops 19 and 1 are at the same location (1 min apart); 23 -> 19 -> 1 takes 3 min
#    instead of 2 min, so for 1 extra minute line 5 also serves stop 19 directly.
function change_F!(lines)
    s = lines[5]; i = findfirst(==(23), s)
    @assert s[i+1] == 1
    insert!(s, i + 1, 19)
    return lines
end

# G: line 6 - insert stop 24 between stops 2 and 5.
#    Stop 24 was served by only two lines (3 and 5). Roads 2 -> 24 (3 min) and
#    24 -> 5 (6 min) exist and line 6 had room (19 stops after change B).
function change_G!(lines)
    s = lines[6]; i = findfirst(==(2), s)
    @assert s[i+1] == 5
    insert!(s, i + 1, 24)
    return lines
end

# H: line 2 - extend the line at its start with stop 14 (road 14 -> 1, 6 min).
#    Line 2 still had room for one stop (19 stops). Passengers at stop 14 can then
#    ride line 2's corridor (19, 23, 26, 12, 4, 2, 10, 15, ...) without a transfer.
function change_H!(lines)
    @assert lines[2][1] == 1
    pushfirst!(lines[2], 14)
    return lines
end

# I: line 4 - insert stop 17 between stops 11 and 3.
#    Targets the badly served OD pair 1 <-> 17 (700 passengers, travel time 1.9x the
#    shortest possible). Line 4 already serves 1, 26 and 29, so these stops get a direct
#    ride to 17. Roads 11 -> 17 (6 min) and 17 -> 3 (7 min) exist; line 4 had room.
function change_I!(lines)
    s = lines[4]; i = findfirst(==(11), s)
    @assert s[i+1] == 3
    insert!(s, i + 1, 17)
    return lines
end


# --- Changes J-N: all lines are full (20 stops), so a stop can only be added
#     after another one is removed ---

# J: line 1 - replace its last stop 5 by stop 26.
#    Worst-served pair 21 <-> 26 (795 passengers, 19 min vs 8 min possible, 2.38x).
#    Its shortest road path is 21 -> 8 -> 26; line 1 ended "... 17 8 5", so ending it
#    at 26 instead adds the missing 8 -> 26 link (5 min). Stop 5 stays on lines 2, 3, 6.
function change_J!(lines)
    s = lines[1]
    @assert s[end] == 5 && s[end-1] == 8
    s[end] = 26
    return lines
end

# K: line 1 - reverse the section 11 ... 17.
#    "16 11 3 30 28 17 8" becomes "16 17 28 30 3 11 8": stop 11 now lies next to 8,
#    the first road on the shortest path of the badly served pair 11 <-> 15
#    (685 passengers, 23 min vs 13 min possible). Roads 16 -> 17 and 11 -> 8 exist.
change_K!(lines) = (s = lines[1]; i = findfirst(==(11), s); j = findfirst(==(17), s);
                    s[i:j] = reverse(s[i:j]); lines)

# L: line 3 - reverse the section 21 ... 24.
#    "25 21 24 15" becomes "25 24 21 15": the line went 21 -> 24 -> 15 (8 min) while the
#    road 21 -> 15 takes 3 min. Now 21 -> 15 is direct and 24 stays on the line.
change_L!(lines) = (s = lines[3]; i = findfirst(==(21), s); j = findfirst(==(24), s);
                    s[i:j] = reverse(s[i:j]); lines)

# M: line 5 - remove stop 25.
#    15 -> 25 -> 21 takes 6 min, the road 15 -> 21 takes 3 min;
#    stop 25 is still served by lines 2, 3, 4 and 6.
change_M!(lines) = (deleteat!(lines[5], findfirst(==(25), lines[5])); lines)

# N: line 1 - remove stop 18.
#    The last underserved pair 20 <-> 26 (755 passengers, 15 min vs 8 min, 1.88x)
#    has the shortest path 20 -> 23 -> 26. Line 2 already links 23 -> 26, but line 1
#    went 20 -> 18 -> 23 (5 min) instead of the road 20 -> 23 (3 min).
#    Stop 18 is still served by lines 2, 3 and 5.
change_N!(lines) = (deleteat!(lines[1], findfirst(==(18), lines[1])); lines)

# --- Changes O-U: aimed at KPI 1 (total travel time). Each step takes the change
#     with the largest TTT gain that also has a clear reason. ---

# O: line 1 - remove stop 11 and start the line at stop 29.
#    Stop 11 is a detour on line 1: 3 -> 11 -> 8 takes 12 min, the road 3 -> 8 takes 8 min;
#    11 stays on lines 3, 4, 6. Stop 29 in front of stop 1 targets the largest remaining
#    loss 27 <-> 28 (590 passengers, 30 vs 18 min; shortest path 27 -> 1 -> 29 -> 17 -> 28).
change_O!(lines) = (deleteat!(lines[1], findfirst(==(11), lines[1])); pushfirst!(lines[1], 29); lines)

# P: line 5 - remove stop 21 and insert stop 6 between 7 and 16.
#    Stop 21 is a detour on line 5: 15 -> 21 -> 8 takes 6 min, the road 15 -> 8 takes 5 min;
#    21 stays on lines 2, 3, 4. Line 5 already serves 4 and 2, so with stop 6 the busy
#    pairs 4 <-> 6 (705 passengers, 34 vs 25 min) and 2 <-> 6 (760) get a direct ride.
function change_P!(lines)
    s = lines[5]; deleteat!(s, findfirst(==(21), s))
    i = findfirst(==(7), s); @assert s[i+1] == 16
    insert!(s, i + 1, 6)
    return lines
end

# Q: line 1 - reverse the section 19 ... 26.
#    Line 1 serves 23 and 26 but went the long way round between them (via 19, 14, 7, 3);
#    the road 23 -> 26 takes 5 min. After the reversal 23 and 26 are neighbours.
change_Q!(lines) = (s = lines[1]; i = findfirst(==(19), s); j = findfirst(==(26), s);
                    s[i:j] = reverse(s[i:j]); lines)

# R: line 1 - remove stop 6 and end the line at stop 18.
#    Stop 6 is a detour on line 1: 22 -> 6 -> 7 takes 8 min, the road 22 -> 7 takes 5 min;
#    6 stays on lines 3, 4, 5 (since P). Stop 18 lost line 1 in change N; it comes back
#    at the end of the line (road 19 -> 18, 4 min) without the old detour.
change_R!(lines) = (deleteat!(lines[1], findfirst(==(6), lines[1])); push!(lines[1], 18); lines)

# S: line 1 - extend the line at its end with stop 12 (road 18 -> 12, 5 min).
#    Line 1 had room again; stop 12 links line 1 to the 12-4-2 corridor.
change_S!(lines) = (@assert lines[1][end] == 18; push!(lines[1], 12); lines)

# T: line 5 - extend the line at its end with stop 28 (road 16 -> 28, 6 min).
#    Line 5 had room; stop 28 is on the shortest path of the badly served pair 14 <-> 28.
change_T!(lines) = (@assert lines[5][end] == 16; push!(lines[5], 28); lines)

# U: line 1 - reverse the section 29 ... 28.
#    Puts stop 29 next to stop 17 (road 5 min): line 1 now runs 27 -> 1 -> 29 -> 17,
#    the shortest road path between these stops (used by e.g. 1 <-> 17 and 27 <-> 17).
change_U!(lines) = (s = lines[1]; i = findfirst(==(29), s); j = findfirst(==(28), s);
                    s[i:j] = reverse(s[i:j]); lines)

# --- Changes V-AA: aimed at KPI 3 (fairness, θ = 1.5). Solution 21 still has
#     4.14% of the passengers above ratio 1.5. Each change gives the largest such
#     OD pairs a better path; a few other pairs may cross 1.5, but fewer passengers. ---

# V: line 4 - reverse the section 16 ... 3.
#    "22 16 11 17 3 30" becomes "22 3 17 11 16 30". Pairs 22 <-> 30 (1560 passengers,
#    ratio 1.60) and 3 <-> 22 (820, ratio 1.75) drop to 1.50 and 1.00: 3 and 22 become
#    neighbours (road 8 min). Roads 22 -> 3 and 16 -> 30 exist.
change_V!(lines) = (s = lines[4]; i = findfirst(==(16), s); j = findfirst(==(3), s);
                    s[i:j] = reverse(s[i:j]); lines)

# W: line 4 - reverse the section 29 ... 28.
#    Line 4 now runs "... 26 29 8 21 25 ...": the road 29 -> 8 (5 min) links stop 29 and
#    the 1-19-14 side directly to 8, 21 and 25. Fixes 21 <-> 26 (1590 passengers, 1.62),
#    14 <-> 25 (830, 1.55) and 14 <-> 21 (710, 1.56); 16 <-> 21 (1240) crosses 1.5 and is
#    fixed in change Z.
change_W!(lines) = (s = lines[4]; i = findfirst(==(29), s); j = findfirst(==(28), s);
                    s[i:j] = reverse(s[i:j]); lines)

# X: line 4 - remove its last stop 12 and end the line at stop 5.
#    Pair 4 <-> 5 (1510 passengers, ratio 1.67) has a 6 min road but no line used it.
#    Ending line 4 "... 2 4 5" makes it a direct 6 min ride. Stop 12 stays on lines
#    1, 2, 3, 5 and 6.
change_X!(lines) = (s = lines[4]; @assert s[end] == 12; s[end] = 5; lines)

# Y: line 2 - remove stop 13 and insert stop 17 between 8 and 29.
#    Line 2 is full (20 stops), so a stop has to go first: 20 -> 13 -> 9 takes 6 min and
#    13 stays on lines 1, 3, 5, 6. Stop 17 between 8 and 29 (roads 4 and 5 min) gives
#    5 <-> 17 (1290 passengers, 1.56) and 17 <-> 25 (310, 1.67) a direct ride.
function change_Y!(lines)
    s = lines[2]; deleteat!(s, findfirst(==(13), s))
    i = findfirst(==(8), s); @assert s[i+1] == 29
    insert!(s, i + 1, 17)
    return lines
end

# Z: line 2 - reverse the section 21 ... 5.
#    "15 21 25 5 8" becomes "15 5 25 21 8": stop 21 becomes a neighbour of 8 (road 3 min),
#    so 16 <-> 21 (1240 passengers, 1.77 after W) and 17 <-> 21 (390, 1.71) get a shorter
#    path; 15 -> 21 stays served by lines 3 and 4.
change_Z!(lines) = (s = lines[2]; i = findfirst(==(21), s); j = findfirst(==(5), s);
                    s[i:j] = reverse(s[i:j]); lines)

# AA: line 6 - reverse the section 4 ... 15.
#    "12 4 2 24 5 25 15" becomes "12 15 25 5 24 2 4": the road 12 -> 15 (5 min) is used,
#    so 12 <-> 25 (510 passengers, 1.62) and 13 <-> 25 (1150, 1.53 after Y) drop below 1.5;
#    12 <-> 24 (690 passengers) crosses 1.5 (1.62), fewer passengers than are fixed.
change_AA!(lines) = (s = lines[6]; i = findfirst(==(4), s); j = findfirst(==(15), s);
                     s[i:j] = reverse(s[i:j]); lines)

# --- Apply step by step and evaluate ---------------------------------------

steps = [("initial",   identity,  nothing),
         ("1: A",      change_A!, 1),
         ("2: +B",     change_B!, 2),
         ("3: +C",     change_C!, 3),
         ("4: +D",     change_D!, 4),
         ("5: +E",     change_E!, 5),
         ("6: +F",     change_F!, 6),
         ("7: +G",     change_G!, 7),
         ("8: +H",     change_H!, 8),
         ("9: +I",     change_I!, 9),
         ("10: +J",    change_J!, 10),
         ("11: +K",    change_K!, 11),
         ("12: +L",    change_L!, 12),
         ("13: +M",    change_M!, 13),
         ("14: +N",    change_N!, 14),
         ("15: +O",    change_O!, 15),
         ("16: +P",    change_P!, 16),
         ("17: +Q",    change_Q!, 17),
         ("18: +R",    change_R!, 18),
         ("19: +S",    change_S!, 19),
         ("20: +T",    change_T!, 20),
         ("21: +U",    change_U!, 21),
         ("22: +V",    change_V!, 22),
         ("23: +W",    change_W!, 23),
         ("24: +X",    change_X!, 24),
         ("25: +Y",    change_Y!, 25),
         ("26: +Z",    change_Z!, 26),
         ("27: +AA",   change_AA!, 27)]

println("\n================ MANUAL CHANGES ================")
k0 = nothing
for (name, change!, plan_no) in steps
    global k0
    change!(lines)
    M = to_matrix(lines, max_stops)
    k = evaluate_plan(M, network, OD, tp, max_lines, max_stops, best_network; verbose = true)
    k === nothing && error("Plan '$name' is infeasible or does not serve all OD pairs")
    k0 === nothing && (k0 = k)
    print_kpis(name, k)
    @printf("               TTT change vs initial: %+.2f%%\n", 100 * (k.TTT / k0.TTT - 1))
    if plan_no !== nothing
        writedlm("Lineplan_manual$(plan_no).txt", M, ' ')
        println("               saved as Lineplan_manual$(plan_no).txt")
    end
end

writedlm("Lineplanbest.txt", to_matrix(lines, max_stops), ' ')
println("\nBest line plan (solution 27), saved as Lineplanbest.txt:")
for (l, s) in enumerate(lines)
    println("  line $l: ", join(s, " "), "  ($(length(s)) stops)")
end
