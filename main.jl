# IMPORTANT! Your names, surnames, student IDs
# Group 2:
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771

# Include here packages
using DelimitedFiles, Printf
# Include here other scripts if needed, e.g., include("myfunctions.jl")
include("evaluator.jl")
include("myfunctions.jl")    # our KPI functions (direct_travellers, fairness, evaluate_plan)

#### Assignment 1a
# Initialize parameters
max_lines = 6
max_stops = 20
tp = 5 

# Initialize network
coords = readdlm("Coords.txt")
OD = readdlm("Demand.txt")
network = readdlm("Network.txt")

lineplan = [
    1 27  9 13  20  18  23 19  14   7   6  22  16  11   3  30  28  17 8 5;
    1 19 23 26  29   8  5 25  21  15   2   4  12  18  20  13   9  27  0  0;
    30  3 16  6  22  11  28  8   5  25  21  24  15  12  18  23   1  19  20  13;
    29 26 23  1  19  14   7  6  22  16  11   3  30  28   8  21  25   2  4  12;
    23  1  27   9  13 20  18  12   4   2  10  24  15  25   5  21   8  17 7 16;
    20 13 1 14  7  22  16  11  3  30  28  17  29  26  12   4   2   5  25  15
]

n = size(network, 1)

# Step 1: Check structural feasibility of the line plan 
feasible = check_feasibility(lineplan, max_lines, max_stops, network)
if !feasible
    serviced = false
    println("Warning: Line plan is not feasible. Check feasibility conditions before continuing.")
else 
    # Step 2: Calculate the all-pairs shortest paths given the lineplan and the transfer penalty tp
    shortest, lineinfo, directlink, path = shortest_paths(network, lineplan, tp)

    # Step 3 Check if all OD pairs with a demand are served (in finite time) or not
    serviced, nonserved_OD = check_serviced(shortest, OD)
    if !serviced
    println("Warning: Not all OD pairs with a demand can be served by the lineplan. Check nonserved OD pairs before continuing. ")
    end
end

# Step 4: Calculate total passenger travel time given the lineplan and tp, ONLY if lineplan is feasible and all OD pairs with a demand are serviced
if !feasible || !serviced
    println("Warning: Current lineplan is not possible. Total Travel Time (TTT) and Average Travel Time (AVT) are set to Infinity")
    TTT = Inf
    AVT = Inf
else
    # Line plan is structrally feasible and all OD pairs with a demand are serviced
    # Compute the total passenger travel time 
    TTT = sum(shortest[OD .> 0] .* OD[OD .> 0])
    AVT = TTT / sum(OD)
    println("Total passenger travel time (TTT): ", @sprintf("%.2f", TTT))
    println("Average passenger travel time (AVT): ", @sprintf("%.2f", AVT))
end

# Example usage of helper function to reconstruct the shortest path, transfers, ridetime and lines taken 
if feasible && serviced 
    origin = 9
    destination = 5
    stopsvisited, linestaken, ridetime = reconstruct_shortestroute(origin, destination, path, lineinfo, directlink)
    total_shortest = shortest[origin, destination]
    total_ridetime = sum(ridetime)
    transfer_penalty_total = tp * (length(linestaken) - 1)

    println()
    println("--- Example ----")
    println("Example OD pair: From $origin To $destination")
    println("Stops visited: $stopsvisited")
    println("Lines taken: $linestaken", " → Total transfer penalty: $transfer_penalty_total")
    println("Ridetime per line: $ridetime", " → Total ridetime: $total_ridetime")
    println("Total shortest path time (ridetime + transfers): $total_shortest")

    origin = 17
    destination = 27
    stopsvisited, linestaken, ridetime = reconstruct_shortestroute(origin, destination, path, lineinfo, directlink)
    total_shortest = shortest[origin, destination]
    total_ridetime = sum(ridetime)
    transfer_penalty_total = tp * (length(linestaken) - 1)
    println()
    println("--- Example ----")
    println("Example OD pair: From $origin To $destination")
    println("Stops visited: $stopsvisited")
    println("Lines taken: $linestaken", " → Total transfer penalty: $transfer_penalty_total")
    println("Ridetime per line: $ridetime", " → Total ridetime: $total_ridetime")
    println("Total shortest path time (ridetime + transfers): $total_shortest")

end 

# Step 5: Define your KPI for direct travelers and evaluate
# KPI 2 = % of passengers whose fastest route (incl. tp per transfer) needs no transfer
if feasible && serviced
    KPI2 = direct_travellers(shortest, directlink, OD)
    println()
    println("KPI 2 - direct travellers: ", @sprintf("%.2f", KPI2), " %")
end


# Step 6: Define your KPI for fairness and evaluate

# KPI 3 = % of passengers with travel time > THETA (1.5) x the shortest ride time possible
best_network = floyd_warshall(Float64.(network))[1]   # b*_ij: infrastructure only, no transfers
if feasible && serviced
    f = fairness(shortest, best_network, OD; thetas = [THETA])
    println("KPI 3 - underserved passengers (r > $THETA): ", @sprintf("%.2f", f.SHARE[1]), " %")
    println("        maximum detour ratio (MDR): ", @sprintf("%.2f", f.MDR), " (OD pair $(f.worst[1])-$(f.worst[2]))")
end

# Step 7: All three KPIs of the initial plan and of our best plan (Lineplanbest.txt,
# made by manual_changes.jl)
if isfile("Lineplanbest.txt")
    println()
    println("--- Initial plan vs. our best plan (tp = $tp, θ = $THETA) ---")
    k_init = evaluate_plan(lineplan, network, OD, tp, max_lines, max_stops, best_network)
    k_best = evaluate_plan(Int.(readdlm("Lineplanbest.txt")), network, OD, tp, max_lines, max_stops, best_network; verbose = true)
    k_init === nothing || print_kpis("Initial plan", k_init)
    k_best === nothing ? println("Lineplanbest.txt is not feasible or does not serve all OD pairs") :
                         print_kpis("Best plan", k_best)
end
