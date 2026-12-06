# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# myfunctions.jl - ALL our own functions (KPI evaluation and helpers for the
# manual changes). The provided functions in evaluator.jl are used as they are
# and are NOT modified. We use manual changes only: no heuristics or
# metaheuristics.

include("evaluator.jl")
using Printf, DelimitedFiles

# Threshold of KPI 3: a passenger is underserved when the travel time is more
# than 1.5 times the shortest ride time that is physically possible (r_ij > 1.5).
const THETA = 1.5

# ---------------------------------------------------------------------------
# 1. The three KPIs
# ---------------------------------------------------------------------------

"""
    direct_travellers(shortest, directlink, OD)

KPI 2: % of passengers whose fastest route (including tp per transfer) uses one
line only. A pair counts as direct when the best single-line ride is as fast as
the fastest route (ties count as direct). Higher is better.
"""
function direct_travellers(shortest, directlink, OD)
    n = size(OD, 1)
    total = 0.0; direct = 0.0
    for i in 1:n, j in 1:n
        (i == j || OD[i, j] <= 0) && continue
        total += OD[i, j]
        if isfinite(directlink[i, j]) && directlink[i, j] <= shortest[i, j] + 1e-8
            direct += OD[i, j]
        end
    end
    return 100 * direct / total
end

"""
    fairness(shortest, best_network, OD; thetas = [THETA])

KPI 3: detour ratio r_ij = s_ij / b*_ij, with b*_ij the shortest ride time on the
infrastructure network alone (no lines, no transfers).
Returns
  SHARE : % of passengers with r_ij > theta (one value per theta) - lower is better
  MDR   : maximum detour ratio over all OD pairs with demand (worst-served pair)
  worst : that worst-served OD pair (i, j)
"""
function fairness(shortest, best_network, OD; thetas = [THETA])
    n = size(OD, 1)
    total = 0.0; MDR = 0.0; worst = (0, 0)
    under = zeros(length(thetas))
    for i in 1:n, j in 1:n
        (i == j || OD[i, j] <= 0) && continue
        total += OD[i, j]
        r = shortest[i, j] / best_network[i, j]
        if r > MDR
            MDR = r; worst = (i, j)
        end
        for k in eachindex(thetas)
            r > thetas[k] && (under[k] += OD[i, j])
        end
    end
    return (SHARE = 100 .* under ./ total, MDR = MDR, worst = worst)
end

"""
    evaluate_plan(lineplan, network, OD, tp, max_lines, max_stops, best_network; thetas, verbose)

All KPIs of one line plan, as a NamedTuple:
  TTT, AVT (KPI 1, computed exactly as in main.jl), KPI2 (% direct travellers),
  SHARE (KPI 3, % underserved per theta), MDR, worst, thetas.
Returns `nothing` if the plan is not feasible or does not serve every OD pair
with demand.
"""
function evaluate_plan(lineplan, network, OD, tp, max_lines, max_stops, best_network;
                       thetas = [THETA], verbose = false)
    # The provided check prints its warnings; only show them when verbose = true
    feasible = verbose ? check_feasibility(lineplan, max_lines, max_stops, network) :
                         redirect_stdout(devnull) do
                             check_feasibility(lineplan, max_lines, max_stops, network)
                         end
    feasible || return nothing

    shortest, lineinfo, directlink, path = shortest_paths(network, lineplan, tp)
    all(isfinite(shortest[i, j]) for i in axes(OD, 1), j in axes(OD, 2) if OD[i, j] > 0) || return nothing

    TTT  = sum(shortest[OD .> 0] .* OD[OD .> 0])          # KPI 1, as in main.jl
    AVT  = TTT / sum(OD)
    KPI2 = direct_travellers(shortest, directlink, OD)    # KPI 2
    f    = fairness(shortest, best_network, OD; thetas = thetas)   # KPI 3
    return (TTT = TTT, AVT = AVT, KPI2 = KPI2, MDR = f.MDR, worst = f.worst,
            SHARE = f.SHARE, thetas = thetas)
end

# ---------------------------------------------------------------------------
# 2. Comparing plans
# ---------------------------------------------------------------------------

"""
    score(k, k0; w_time, w_direct, w_fair)

Overall index (lower = better, initial plan = 1). Each KPI is divided by its
value in the initial plan k0, so all three terms are on the same scale:
  time     : TTT / TTT0
  direct   : (100 - KPI2) / (100 - KPI2_0)   (share of passengers who still transfer)
  fairness : mean of SHARE / SHARE0 and MDR / MDR0
Only used to COMPARE candidate manual changes; it never changes a plan itself.
"""
function score(k, k0; w_time = 1/3, w_direct = 1/3, w_fair = 1/3)
    rel(a, a0) = a0 > 0 ? a / a0 : a
    time   = k.TTT / k0.TTT
    direct = rel(100 - k.KPI2, 100 - k0.KPI2)
    fair   = (sum(rel.(k.SHARE, k0.SHARE)) + k.MDR / k0.MDR) / (length(k.SHARE) + 1)
    return w_time * time + w_direct * direct + w_fair * fair
end

"Pareto check: candidate k is not worse than plan c on any KPI (TTT, KPI 2, SHARE, MDR)."
function no_kpi_worse(k, c)
    return k.TTT <= c.TTT + 1e-6 && k.KPI2 >= c.KPI2 - 1e-9 &&
           k.MDR <= c.MDR + 1e-9 && all(k.SHARE .<= c.SHARE .+ 1e-9)
end

# ---------------------------------------------------------------------------
# 3. Line plan <-> list of lines (to make manual changes easy to write)
# ---------------------------------------------------------------------------

to_lines(lineplan) = [Int[x for x in lineplan[r, :] if x > 0] for r in 1:size(lineplan, 1)]

function to_matrix(lines, max_stops)
    M = zeros(Int, length(lines), max_stops)
    for (r, s) in enumerate(lines)
        M[r, 1:length(s)] = s
    end
    return M
end

# ---------------------------------------------------------------------------
# 4. Printing
# ---------------------------------------------------------------------------

function print_kpis(name, k)
    @printf("%-14s TTT %8.0f | AVT %5.2f | direct %6.2f%% | underserved (θ=%.1f) %5.2f%% | MDR %4.2f\n",
            name, k.TTT, k.AVT, k.KPI2, k.thetas[1], k.SHARE[1], k.MDR)
end

function print_lineplan(M)
    for r in 1:size(M, 1)
        println("    ", join(lpad.(M[r, :], 2), " "))
    end
end
