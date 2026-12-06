# Transit Network Design – improving a bus line plan

Course project for **Integrated Practicum 1: Organisation of Logistics and Transportation (H0T97a)**, KU Leuven, 2026–2027 – Case 1, Assignment 1a.

We start from a given bus line plan (30 stops, 6 lines, at most 20 stops per line) and improve it with **manual changes only** – no heuristics or metaheuristics. Every change is motivated in the code. The plans are compared with three KPIs:

| KPI | Measure | Better |
|---|---|---|
| 1 – Travel time | Total passenger travel time (TTT), with a 5 min penalty per transfer | lower |
| 2 – Direct travellers | % of passengers whose fastest route needs no transfer | higher |
| 3 – Fairness | % of passengers whose travel time is more than 1.5 × the shortest ride time possible for them | lower |

## Results

| Plan | TTT | Direct | Underserved |
|---|---:|---:|---:|
| Initial plan | 5,983,810 | 61.61% | 22.72% |
| Best for KPI 1 (`Lineplan_bestKPI1.txt`) | **5,234,420** | 70.62% | 3.31% |
| Best for KPI 2 (`Lineplan_bestKPI2.txt`) | 5,606,230 | **85.05%** | 10.11% |
| Best for KPI 3 (`Lineplan_bestKPI3.txt`) | 5,365,490 | 68.33% | **0.86%** |

## How to reproduce

Requires [Julia](https://julialang.org/downloads/) 1.10 or newer (tested with 1.13). Only standard libraries are used, so nothing needs to be installed.

```bash
git clone <this repository>
cd <repository folder>
julia run_all.jl
```

`run_all.jl` runs the scripts below in order and writes all line plans and tables to the repository folder. You get the same numbers every time: the changes are fixed, nothing is random.

## Files

| File | What it does |
|---|---|
| `run_all.jl` | Runs the whole study with one command |
| `manual_changes.jl` | Applies changes A–AA one at a time → `Lineplan_manual1–27.txt`, `Lineplanbest.txt` |
| `best_per_kpi.jl` | Builds the best plan for each KPI → `Lineplan_bestKPI1/2/3.txt`, `best_per_kpi_steps.csv` |
| `evaluate_plans.jl` | KPI table of every plan → `results_table.csv` |
| `main.jl` | Course template, completed with KPI 2 and KPI 3 |
| `screen_changes.jl` | Lists and scores candidate changes for a plan (helps choose the next manual change) |
| `myfunctions.jl` | Our KPI functions |
| `evaluator.jl` | Provided by the course: direct-link network, Floyd–Warshall, feasibility checks |
| `Network.txt`, `Demand.txt`, `Coords.txt`, `Lineplan.txt` | Provided data: travel times, OD demand, stop coordinates, initial plan |

A line plan file has one row per line; the numbers are stops in order, padded with `0` (same format as `Lineplan.txt`).

To try your own change, add it to `best_per_kpi.jl` (each change is a short list of operations such as `(:remove, line, stop)`) and run `julia run_all.jl` again.

## Authors

Group 2 – Batuhan Sarı, Samin Moradi, Abin Dalirikhomami (KU Leuven).

Our code is under the MIT licence. The data files and `evaluator.jl` were provided by the course.
