# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# best_per_kpi.jl - builds our best line plan for EACH KPI (tp = 5, KPI 3 with θ = 1.5)
# with MANUAL changes only (no heuristics or metaheuristics). Every change targets a
# visible weakness and its motivation is written next to it.
#   KPI 1 (total travel time)  : 8 changes, starting from solution 27  -> Lineplan_bestKPI1.txt
#   KPI 2 (direct travellers)  : 13 changes, starting from solution 27 -> Lineplan_bestKPI2.txt
#   KPI 3 (fairness, θ = 1.5)  : 12 changes, starting from solution 21 -> Lineplan_bestKPI3.txt
# Rule for every branch: a change must improve the branch's KPI, and the other two
# KPIs must stay better than in the initial plan. For KPI 3 the worst-served pair (MDR)
# may not get worse. We stopped when the next change gained less than 0.1% TTT (KPI 1),
# 0.5 pp direct travellers (KPI 2) or 0.05 pp underserved passengers (KPI 3).
#
# Run manual_changes.jl first: it writes Lineplan_manual21.txt and Lineplan_manual27.txt.
# Results of every step are also saved in best_per_kpi_steps.csv.
#
# A change is written as a list of operations on one line:
#   (:remove,  line, x)          remove stop x
#   (:between, line, a, b, y)    insert stop y between the neighbouring stops a and b
#   (:start,   line, y)          add stop y at the start of the line
#   (:end,     line, y)          add stop y at the end of the line
#   (:reverse, line, a, b)       reverse the section from stop a to stop b

cd(@__DIR__)
include("myfunctions.jl")

max_lines = 6
max_stops = 20
tp        = 5

network      = readdlm("Network.txt")
OD           = readdlm("Demand.txt")
best_network = floyd_warshall(Float64.(network))[1]

# --- KPI 1: lowest total travel time (from solution 27) ------------------------
kpi1_changes = [
  ("1: L4 remove 26",
   "detour 1->26->29 = 7 min vs road 1->29 = 5 min; 26 stays on lines 1, 2, 6",
   [(:remove, 4, 26)]),
  ("2: L2 remove 2, add 11 between 8 and 17",
   "2 stays on lines 4, 5, 6; 11 gets a direct ride to 9 (850 pass.) and 20 (780)",
   [(:remove, 2, 2), (:between, 2, 8, 17, 11)]),
  ("3: L2 remove 5, add 16 between 11 and 17",
   "detour 15->5->25 = 7 vs 3 min; 16 next to 11: 16-21 (1240) 18->13 min, 8-16 (1060) 15->10",
   [(:remove, 2, 5), (:between, 2, 11, 17, 16)]),
  ("4: L3 reverse 24...21",
   "24 next to 15 (3 min): 18-24 (1520) 18->13 min, 24-27 (1080) 32->27 min",
   [(:reverse, 3, 24, 21)]),
  ("5: L2 remove 25, add 24 between 10 and 15",
   "25 stays on lines 3, 4, 6; 11-15 (1370) 17->14 min, 16-24 (760) 23->19 min",
   [(:remove, 2, 25), (:between, 2, 10, 15, 24)]),
  ("6: L6 remove 16, add 9 between 20 and 13",
   "detour 7->16->11 = 7 vs 5 min; 7-9 (1200) 24->19 min, 9-14 (1010) 19->14 min",
   [(:remove, 6, 16), (:between, 6, 20, 13, 9)]),
  ("7: L3 remove 13, add 14 between 1 and 19",
   "13 stays on lines 1, 5, 6; 14-24 (1410) 28->23 min, 14-15 (1250) 25->20 min",
   [(:remove, 3, 13), (:between, 3, 1, 19, 14)]),
  ("8: L1 remove 28, add 4 at the end",
   "28 stays on 4 lines; 4-14 (1360) 26->22 min, 4-19 (700) 19->16 min; no KPI worse",
   [(:remove, 1, 28), (:end, 1, 4)]),
]

# --- KPI 2: most direct travellers (from solution 27) ----------------------------
kpi2_changes = [
  ("1: L6 remove 25, add 9 at the start",
   "25 stays on lines 2, 3, 4; direct 9-25 (1530), 7-9 (1200), 9-14 (1010), 9-11 (850)",
   [(:remove, 6, 25), (:start, 6, 9)]),
  ("2: L4 reverse 2...5",
   "5 next to 25 (2 min): direct 5-19 (1490), 1-5 (1310), 5-14 (820), 5-29 (790)",
   [(:reverse, 4, 2, 5)]),
  ("3: L1 reverse 28...3",
   "28 next to 8 (4 min): direct 9-28 (1190), 23-28 (850), 20-28 (770), 3-19 (700)",
   [(:reverse, 1, 28, 3)]),
  ("4: L2 remove 27, add 13 between 20 and 9",
   "27 stays on lines 1, 5; direct 13-25 (1150), 13-17 (1030), 13-21 (850); no KPI worse",
   [(:remove, 2, 27), (:between, 2, 20, 9, 13)]),
  ("5: L5 remove 28, add 11 between 17 and 7",
   "28 stays on 4 lines; direct 11-15 (1370), 7-29 (1100), 10-11 (880)",
   [(:remove, 5, 28), (:between, 5, 17, 7, 11)]),
  ("6: L3 move 3 between 11 and 28",
   "direct 22-30 (1560), 14-28 (1540), 4-6 (1410), 3-24 (1310), 3-25 (1280)",
   [(:remove, 3, 3), (:between, 3, 11, 28, 3)]),
  ("7: L5 move 16 between 11 and 7",
   "direct 10-16 (1130), 8-16 (1060), 16-24 (760), 2-16 (650)",
   [(:remove, 5, 16), (:between, 5, 11, 7, 16)]),
  ("8: L4 remove 11, add 23 between 1 and 26",
   "11 stays on lines 3, 5, 6; direct 23-29 (850), 6-23 (800), 22-23 (650)",
   [(:remove, 4, 11), (:between, 4, 1, 26, 23)]),
  ("9: L5 remove 23, add 21 between 15 and 8",
   "23 stays on 4 lines; direct 16-21 (1240), 10-21 (290), 11-21 (200)",
   [(:remove, 5, 23), (:between, 5, 15, 8, 21)]),
  ("10: L3 remove 21, add 10 between 24 and 15",
   "21 stays on lines 2, 4, 5; direct 3-10 (1100), 10-28 (1080)",
   [(:remove, 3, 21), (:between, 3, 24, 15, 10)]),
  ("11: L3 move 30 between 3 and 28",
   "direct 25-30 (1210), 5-30 (1000), 10-30 (600), 24-30 (560)",
   [(:remove, 3, 30), (:between, 3, 3, 28, 30)]),
  ("12: L3 remove 16, add 21 between 8 and 5",
   "16 stays on 4 lines; direct 21-22 (1040), 6-17 (540), 3-21 (500)",
   [(:remove, 3, 16), (:between, 3, 8, 5, 21)]),
  ("13: L6 reverse 15...4",
   "undoes change AA: direct 2-30 (1180), 5-20 (1170), 3-4 (1040), 4-30 (960)",
   [(:reverse, 6, 15, 4)]),
]

# --- KPI 3: fewest underserved passengers, θ = 1.5 (from solution 21) -----------
kpi3_changes = [
  ("1: L3 remove 6, add 4 between 25 and 24",
   "detour 16->6->22 = 9 vs 5 min; 22-30 (1560) 1.60->1.20, 4-5 (1510) 1.67->1.17, 3-22 (820) 1.75->1.25",
   [(:remove, 3, 6), (:between, 3, 25, 24, 4)]),
  ("2: L4 remove 16, add 18 at the start",
   "detour 22->16->11 = 7 vs 5 min; 18-26 (1140) 1.71->1.00",
   [(:remove, 4, 16), (:start, 4, 18)]),
  ("3: L3 reverse 5...25",
   "14-25 (830) and 25-26 (240) drop to 1.50; no KPI worse",
   [(:reverse, 3, 5, 25)]),
  ("4: L4 remove 12, add 15 between 21 and 25",
   "12 stays on 5 lines; 15-28 (970) 1.56->1.11",
   [(:remove, 4, 12), (:between, 4, 21, 25, 15)]),
  ("5: L4 remove 30, add 23 at the start",
   "30 stays on lines 1, 3, 6; 23-29 (850) 1.71->1.00",
   [(:remove, 4, 30), (:start, 4, 23)]),
  ("6: L4 remove 3, add 24 between 15 and 25",
   "detour 17->3->28 = 12 vs 3 min; fixes 24-25 (780), 17-21 (390), 11-21 (200); MDR 1.71->1.63",
   [(:remove, 4, 3), (:between, 4, 15, 25, 24)]),
  ("7: L3 remove 16, add 17 between 28 and 8",
   "16 stays on lines 1, 5, 6; 5-17 (1290) 1.56->1.22, 17-25 (310) 1.56->1.00",
   [(:remove, 3, 16), (:between, 3, 28, 8, 17)]),
  ("8: L4 reverse 24...4",
   "4-15 (320) 1.60->1.00 (road 15->4, 5 min)",
   [(:reverse, 4, 24, 4)]),
  ("9: L1 remove 28, add 11 between 16 and 22",
   "28 stays on 4 lines; 11-18 (310) 1.62->1.44",
   [(:remove, 1, 28), (:between, 1, 16, 22, 11)]),
  ("10: L6 remove 20, add 10 at the end",
   "20 stays on 4 lines; 5-10 (190) and 10-25 (60) drop below 1.5",
   [(:remove, 6, 20), (:end, 6, 10)]),
  ("11: L2 remove 13, add 7 at the start",
   "detour 20->13->9 = 6 vs 5 min; 18-27 (380) 1.56->1.44",
   [(:remove, 2, 13), (:start, 2, 7)]),
  ("12: L2 remove 2, add 17 at the start",
   "4->2->10 = 3 vs road 4->10 = 2 min; 14-21 (710) 1.56->1.44",
   [(:remove, 2, 2), (:start, 2, 17)]),
]

branches = [("KPI 1 - total travel time",  "Lineplan_manual27.txt", "Lineplan_bestKPI1.txt", kpi1_changes),
            ("KPI 2 - direct travellers",  "Lineplan_manual27.txt", "Lineplan_bestKPI2.txt", kpi2_changes),
            ("KPI 3 - fairness (θ = 1.5)", "Lineplan_manual21.txt", "Lineplan_bestKPI3.txt", kpi3_changes)]

k_init = evaluate_plan(Int.(readdlm("Lineplan.txt")), network, OD, tp, max_lines, max_stops, best_network)
rows = String[]
for (title, startfile, outfile, changes) in branches
    isfile(startfile) || error("$startfile not found - run manual_changes.jl first")
    lines = to_lines(Int.(readdlm(startfile)))
    println("\n================ BEST FOR $title (start: $startfile) ================")
    print_kpis("start", evaluate_plan(to_matrix(lines, max_stops), network, OD, tp, max_lines, max_stops, best_network))
    for (name, motivation, ops) in changes
        for op in ops                                   # apply the change
            s = lines[op[2]]
            if op[1] == :remove
                deleteat!(s, findfirst(==(op[3]), s))
            elseif op[1] == :between
                a, b, y = op[3], op[4], op[5]
                i = findfirst(==(a), s)
                if i < length(s) && s[i+1] == b
                    insert!(s, i + 1, y)
                elseif i > 1 && s[i-1] == b
                    insert!(s, i, y)
                else
                    error("change $name: stops $a and $b are not neighbours on line $(op[2])")
                end
            elseif op[1] == :start
                pushfirst!(s, op[3])
            elseif op[1] == :end
                push!(s, op[3])
            elseif op[1] == :reverse
                i, j = minmax(findfirst(==(op[3]), s), findfirst(==(op[4]), s))
                s[i:j] = reverse(s[i:j])
            end
        end
        k = evaluate_plan(to_matrix(lines, max_stops), network, OD, tp, max_lines, max_stops, best_network; verbose = true)
        k === nothing && error("change $name gives an infeasible plan or unserved OD pairs")
        # rule: the other KPIs must stay better than in the initial plan
        (k.TTT < k_init.TTT && k.KPI2 > k_init.KPI2 && k.SHARE[1] < k_init.SHARE[1] && k.MDR < k_init.MDR) ||
            @warn "change $name: a KPI is not better than in the initial plan"
        print_kpis(first(split(name, ":")), k)
        println("               ", name, "  -  ", motivation)
        push!(rows, @sprintf("%s,%s,%.0f,%.2f,%.2f,%.2f,%.3f", split(title, " - ")[1], first(split(name, ":")),
                             k.TTT, k.AVT, k.KPI2, k.SHARE[1], k.MDR))
    end
    writedlm(outfile, to_matrix(lines, max_stops), ' ')
    println("saved as $outfile")
end

open("best_per_kpi_steps.csv", "w") do io
    println(io, "branch,step,TTT,AVT,direct_pct,underserved_theta1.5_pct,MDR")
    foreach(r -> println(io, r), rows)
end

println("\n================ SUMMARY (tp = $tp, θ = $THETA) ================")
print_kpis("Initial plan", k_init)
for f in ["Lineplan_manual27.txt", "Lineplan_bestKPI1.txt", "Lineplan_bestKPI2.txt", "Lineplan_bestKPI3.txt"]
    print_kpis(replace(f, "Lineplan_" => "", ".txt" => ""),
               evaluate_plan(Int.(readdlm(f)), network, OD, tp, max_lines, max_stops, best_network))
end
