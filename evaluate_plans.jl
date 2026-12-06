# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# evaluate_plans.jl - evaluates ALL line plans automatically, no editing needed.
# It finds Lineplan.txt (initial plan), every Lineplan_manual*.txt file (our manual
# solutions, written by manual_changes.jl) and Lineplanbest.txt in this folder,
# computes all KPIs for each (tp = 5, KPI 3 with θ = 1.5), prints the results table
# and saves it to results_table.csv.
#
# To add a new plan: save it as Lineplan_manual28.txt (same format as Lineplan.txt)
# and run this script again.

cd(@__DIR__)
include("myfunctions.jl")

max_lines = 6
max_stops = 20
tp        = 5

network = readdlm("Network.txt")
OD      = readdlm("Demand.txt")
best_network = floyd_warshall(Float64.(network))[1]

# --- Collect plan files: initial first, then manual1, manual2, ... in numeric order ---
plan_files = filter(f -> occursin(r"^Lineplan_manual\d+\.txt$", f), readdir())
sort!(plan_files, by = f -> parse(Int, match(r"\d+", f).match))
files = vcat(["Lineplan.txt"], plan_files)
names = vcat(["initial"], [match(r"\d+", f).match for f in plan_files])
if isfile("Lineplanbest.txt")
    push!(files, "Lineplanbest.txt"); push!(names, "best")
end

println("\n", "="^80)
@printf("%-8s | %10s %6s | %12s | %12s | %5s %8s\n",
        "network", "TTT", "AVT", "direct",
        "under θ=$(THETA)", "MDR", "worst OD")
println("-"^80)

rows = String[]
for (name, file) in zip(names, files)
    lineplan = Int.(readdlm(file))
    k = evaluate_plan(lineplan, network, OD, tp, max_lines, max_stops, best_network; verbose = true)
    if k === nothing
        @printf("%-8s | NOT FEASIBLE or not all OD pairs served (%s)\n", name, file)
        push!(rows, "$name,$file,infeasible,,,,,")
        continue
    end
    @printf("%-8s | %10.0f %6.2f | %11.2f%% | %11.2f%% | %5.2f %8s\n",
            name, k.TTT, k.AVT, k.KPI2, k.SHARE[1], k.MDR, "$(k.worst[1])-$(k.worst[2])")
    push!(rows, @sprintf("%s,%s,%.0f,%.4f,%.4f,%.4f,%.4f,%s",
                         name, file, k.TTT, k.AVT, k.KPI2, k.SHARE[1], k.MDR,
                         "$(k.worst[1])-$(k.worst[2])"))
end
println("="^80)

open("results_table.csv", "w") do io
    println(io, "network,file,TTT,AVT,direct_pct,underserved_theta1.5_pct,MDR,worst_OD")
    foreach(r -> println(io, r), rows)
end
println("Saved results_table.csv  ($(length(files)) line plans evaluated)")
