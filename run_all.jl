# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# run_all.jl - reproduces the whole study with one command:
#     julia run_all.jl
# Every script runs in its own Julia process, in this order:
#   1. manual_changes.jl  -> solutions 1-27 (Lineplan_manual*.txt) and Lineplanbest.txt
#   2. best_per_kpi.jl    -> best plan per KPI (Lineplan_bestKPI1/2/3.txt, best_per_kpi_steps.csv)
#   3. evaluate_plans.jl  -> KPI table of all plans (results_table.csv)
#   4. main.jl            -> course template: KPIs of the initial plan and of Lineplanbest.txt

cd(@__DIR__)
for script in ("manual_changes.jl", "best_per_kpi.jl", "evaluate_plans.jl", "main.jl")
    println("\n", "#"^70, "\n# running ", script, "\n", "#"^70)
    run(`$(Base.julia_cmd()) --startup-file=no $script`)
end
println("\nDone. All output files are in ", pwd())
