# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# screen_changes.jl - helps us choose the NEXT manual change.
# For a given line plan it lists logical candidate changes of three kinds and
# evaluates each one with all KPIs (tp = 5, KPI 3 with θ = 1.5):
#   1. remove a DETOUR stop: a -> x -> b on a line, while the road a -> b is
#      shorter and stop x is still served by another line
#   2. REVERSE a section of a line, so that two new pairs of stops become neighbours
#   3. INSERT a stop between two neighbours a, b (line must have room, roads must exist)
#   4. SWAP (for full lines): remove a stop that is served by >= 3 other lines and insert,
#      in the same line, a stop on the shortest road path of one of the 8 worst-served
#      OD pairs, so that pair can get a direct ride
# It also prints the worst-served OD pairs of the plan (the motivation for a change).
#
# Usage: julia screen_changes.jl Lineplanbest.txt [time | fair]
#   (no mode) ranks the candidates by the overall index (all three KPIs)
#   'time'    ranks the candidates by TTT (KPI 1)
#   'fair'    ranks by the share of passengers with detour ratio > 1.5 (KPI 3),
#             then MDR, then TTT, and lists the OD pairs above 1.5 first

cd(@__DIR__)
include("myfunctions.jl")

max_lines = 6; max_stops = 20; tp = 5
network = readdlm("Network.txt"); OD = readdlm("Demand.txt")
best_network = floyd_warshall(Float64.(network))[1]
k0 = nothing   # set below, once THETAS is known

file  = isempty(ARGS) ? "Lineplanbest.txt" : ARGS[1]
MODE   = length(ARGS) >= 2 ? ARGS[2] : ""
THETAS = [THETA]
lines = to_lines(Int.(readdlm(file)))
k0    = evaluate_plan(Int.(readdlm("Lineplan.txt")), network, OD, tp, max_lines, max_stops, best_network; thetas = THETAS)
kc    = evaluate_plan(to_matrix(lines, max_stops), network, OD, tp, max_lines, max_stops, best_network; thetas = THETAS)

ride(a, b) = network[a, b]
served_by(x, lines) = [l for l in eachindex(lines) if x in lines[l]]

# --- Worst-served OD pairs of the current plan --------------------------------
shortest, lineinfo, directlink, path = shortest_paths(network, to_matrix(lines, max_stops), tp)
n = size(network, 1)
loss = [((shortest[i, j] - best_network[i, j]) * OD[i, j], i, j) for i in 1:n, j in 1:n if i < j && OD[i, j] > 0]
sort!(loss, rev = true)
if MODE == "fair"     # KPI 3: focus on the OD pairs above the threshold, largest demand first
    loss = [(OD[i, j], i, j) for (_, i, j) in loss if shortest[i, j] / best_network[i, j] > THETA]
    sort!(loss, rev = true)
    println("\nOD pairs with detour ratio > $(THETA): $(length(loss)) (both directions counted once)")
end
println("\nCurrent plan $file:")
@printf("current        TTT %8.0f | AVT %5.2f | direct %6.2f%% | θ=%.1f %5.2f%% | MDR %4.2f\n", kc.TTT, kc.AVT, kc.KPI2, THETAS[1], kc.SHARE[1], kc.MDR)
println("Pairs losing most passenger-minutes (both directions):")
for (l, i, j) in loss[1:min(8, end)]
    @printf("  %2d-%2d  demand %3.0f  time %4.0f vs best %4.0f min  ratio %.2f\n",
            i, j, OD[i, j], shortest[i, j], best_network[i, j], shortest[i, j] / best_network[i, j])
end

# --- Build the candidate changes -------------------------------------------------
cands = Any[]
for (a, s) in enumerate(lines)
    m = length(s)
    # 1. detour stops
    for i in 2:m-1
        x, p, q = s[i], s[i-1], s[i+1]
        if isfinite(ride(p, q)) && ride(p, q) < ride(p, x) + ride(x, q) && length(served_by(x, lines)) >= 2
            L = deepcopy(lines); deleteat!(L[a], i)
            push!(cands, ("remove", "line $a: remove stop $x ($p→$x→$q = $(Int(ride(p,x)+ride(x,q))) min, road $p→$q = $(Int(ride(p,q))) min; $x also on lines $(setdiff(served_by(x, lines), [a])))", L))
        end
    end
    # 2. reversals
    for i in 1:m, j in i+1:m
        (i == 1 || isfinite(ride(s[i-1], s[j]))) || continue
        (j == m || isfinite(ride(s[i], s[j+1]))) || continue
        (i == 1 && j == m) && continue
        L = deepcopy(lines); L[a][i:j] = reverse(s[i:j])
        newpairs = String[]
        i > 1 && push!(newpairs, "$(s[i-1])-$(s[j])")
        j < m && push!(newpairs, "$(s[i])-$(s[j+1])")
        push!(cands, ("reverse", "line $a: reverse $(s[i])…$(s[j]) (new neighbours $(join(newpairs, ", ")))", L))
    end
    # 3. insertions
    if m < max_stops
        for i in 0:m, x in 1:n
            x in s && continue
            (i == 0 || isfinite(ride(s[i], x))) || continue
            (i == m || isfinite(ride(x, s[i+1]))) || continue
            L = deepcopy(lines); insert!(L[a], i + 1, x)
            where_ = i == 0 ? "at the start, before $(s[1])" : i == m ? "at the end, after $(s[m])" : "between $(s[i]) and $(s[i+1])"
            push!(cands, ("insert", "line $a: insert stop $x $where_ (served by $(length(served_by(x, lines))) line(s) now)", L))
        end
    end
end

# 4. swaps aimed at the worst-served pairs
spnodes(i, j) = begin                     # stops on the shortest road path i -> j
    D = floyd_warshall(Float64.(network)); nodes = Int[i, j]
    for k in 1:n
        k in (i, j) && continue
        abs(D[1][i, k] + D[1][k, j] - D[1][i, j]) < 1e-9 && push!(nodes, k)
    end
    nodes
end
targets = loss[1:min(8, end)]
for (a, s) in enumerate(lines), r in eachindex(s)
    x = s[r]
    length(served_by(x, lines)) >= 4 || continue          # x stays on >= 3 other lines
    base = deepcopy(lines); deleteat!(base[a], r)
    (r == 1 || r == length(s) || isfinite(ride(s[r-1], s[r+1]))) || continue
    t = base[a]; m = length(t)
    for (_, i, j) in targets, y in spnodes(i, j)
        (y in t) && continue
        for p in 0:m
            (p == 0 || isfinite(ride(t[p], y))) || continue
            (p == m || isfinite(ride(y, t[p+1]))) || continue
            L = deepcopy(base); insert!(L[a], p + 1, y)
            where_ = p == 0 ? "at the start" : p == m ? "at the end" : "between $(t[p]) and $(t[p+1])"
            push!(cands, ("swap", "line $a: remove stop $x (still on lines $(setdiff(served_by(x, lines), [a]))), insert stop $y $where_ (shortest path of worst pair $i-$j)", L))
        end
    end
end
unique!(c -> c[3], cands)

# --- Evaluate and print the best candidates of each kind --------------------------
for kind in ("remove", "reverse", "insert", "swap")
    res = Any[]
    for (k_, desc, L) in cands
        k_ == kind || continue
        k = evaluate_plan(to_matrix(L, max_stops), network, OD, tp, max_lines, max_stops, best_network; thetas = THETAS)
        k === nothing && continue
        push!(res, (score(k, k0), desc, k, no_kpi_worse(k, kc)))
    end
    sort!(res, by = x -> MODE == "time" ? (x[3].TTT, 0.0, 0.0) :
                         MODE == "fair" ? (x[3].SHARE[1], x[3].MDR, x[3].TTT) : (x[1], 0.0, 0.0))
    println("\n== Best '$kind' candidates (score: initial = 1, current = $(round(score(kc, k0), digits = 4))) ==")
    for (sc, desc, k, ok) in res[1:min(5, end)]
        @printf("  %.4f %s %s\n         TTT %+.2f%% | direct %+.2f pp | underserved %+.2f pp | MDR %.2f\n",
                sc, ok ? "[no KPI worse]" : "[trade-off]   ", desc,
                100 * (k.TTT / kc.TTT - 1), k.KPI2 - kc.KPI2, k.SHARE[1] - kc.SHARE[1], k.MDR)
    end
end
