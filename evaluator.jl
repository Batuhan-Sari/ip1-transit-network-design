# Integrated Practicum 1 - Case 1: Transit Network Design - Assignment 1a
# Group 2 - members (name, surname, student ID):
#   Batuhan Sarı           r1128818
#   Samin Moradi           r1136045
#   Abin Dalirikhomami     r1141771
#
# evaluator.jl - provided by the course. Only this comment header was added;
# the functions below are unchanged.

function directlinknetworkinit(network, lineplan)
    nbnodes = size(network, 1)
    nblines, maxnode = size(lineplan)
    
    lineinfo   = zeros(Int, nbnodes, nbnodes)
    directlink = fill(Inf, nbnodes, nbnodes)

    for j in 1:nblines
        # check if the line is a loop
        startnode = lineplan[j, 1]
        startid   = findall(x -> x == startnode, lineplan[j, :])

        if length(startid) <= 1
            # Line is not a loop
            for k in 1:maxnode-1
                originid = lineplan[j, k]
                for l in k+1:maxnode
                    destinationid = lineplan[j, l]
                    if originid == 0 || destinationid == 0
                        break
                    end
                    ridedist = 0.0
                    for p in k:l-1
                        ridedist += network[lineplan[j, p], lineplan[j, p+1]]
                    end
                    directlink[originid, originid] = 0.0
                    lineinfo[originid, originid]   = 0
                    if ridedist < directlink[originid, destinationid]
                        directlink[originid, destinationid] = ridedist
                        lineinfo[originid, destinationid]   = j
                    end
                    if ridedist < directlink[destinationid, originid]
                        directlink[destinationid, originid] = ridedist
                        lineinfo[destinationid, originid]   = j
                    end
                end
            end
        else
            # Line is a loop
            linelength = 0.0
            for i in 1:maxnode-1
                if lineplan[j, i] == 0 || lineplan[j, i+1] == 0
                    break
                end
                linelength += network[lineplan[j, i], lineplan[j, i+1]]
            end
            for k in 1:maxnode-1
                originid = lineplan[j, k]
                if originid == 0
                    break
                end
                for l in k+1:maxnode
                    destinationid = lineplan[j, l]
                    if destinationid == 0
                        break
                    end
                    ridedist = 0.0
                    for p in k:l-1
                        ridedist += network[lineplan[j, p], lineplan[j, p+1]]
                    end
                    directlink[originid, originid] = 0.0
                    lineinfo[originid, originid]   = 0
                    if ridedist < directlink[originid, destinationid]
                        directlink[originid, destinationid] = ridedist
                        lineinfo[originid, destinationid]   = j
                    end
                    if linelength - ridedist < directlink[destinationid, originid]
                        directlink[destinationid, originid] = linelength - ridedist
                        lineinfo[destinationid, originid]   = j
                    end
                end
            end
        end
    end

    return directlink, lineinfo
end

function floyd_warshall(Dist::Matrix{Float64})
    n = size(Dist, 1)
    shortest = copy(Dist)
    prevD = copy(shortest)
    path = zeros(Int, n, n)  # store intermediate node
    
    for k in 1:n
        for i in 1:n
            for j in 1:n
                if isfinite(shortest[i,k]) && isfinite(shortest[k,j])
                    if shortest[i,j] > shortest[i,k] + shortest[k,j]
                        shortest[i,j] = shortest[i,k] + shortest[k,j]
                        path[i,j] = k
                    end
                end
            end
        end
    end
    
    return shortest, path
end

function shortest_paths(network, lineplan, tp)
    # Step 1: Build direct link network
    directlink, lineinfo = directlinknetworkinit(network, lineplan)

    # Step 2: Add transfer penalty to all non-diagonal entries
    n = size(directlink, 1)
    directlink_with_tp = copy(directlink)
    for i in 1:n, j in 1:n
        if i != j && isfinite(directlink[i,j])
            directlink_with_tp[i,j] += tp
        end
    end

    # Step 3: Compute all-pairs shortest paths using Floyd-Warshall Algorithm
    shortest, path = floyd_warshall(directlink_with_tp)
    
    # Step 4: Deduce one transfer penalty per OD (to correct for first boarding)
    for i in 1:n, j in 1:n
        if i != j && isfinite(shortest[i,j])
            shortest[i,j] -= tp
        end
    end

    return shortest, lineinfo, directlink, path

end

function check_feasibility(lineplan, max_buslines, max_busstops, network)

    feasible = true 

    # 1. Check maximum number of lines
    if size(lineplan, 1) > max_buslines 
        println("Warning: Number of lines exceeds maximum allowed.")
        feasible = false 
    end

    # 2. Check max stops per line and connection feasibility
    nlines = size(lineplan, 1)
    for i in 1:nlines
        # Extract stops (ignore zeros)
        stops = filter(x -> x > 0, lineplan[i, :])
        nstops = length(stops)
        
        # Check max stops
        if i <= max_buslines
            if nstops > max_busstops
                println("Warning: Bus line $i exceeds max number of stops ($nstops > $max_busstops)")
                feasible = false
            end
        end
        
        # Check consecutive stop connections
        for j in 1:(nstops-1)
            if !isfinite(network[stops[j], stops[j+1]])
                println("Infeasible connection in line $i: Stop $(stops[j]) -> Stop $(stops[j+1]) not possible")
                feasible = false
            end
        end

        # Check repeated stops (only first and last may coincide to form a loop line)
        if length(unique(stops)) < length(stops)
            if !(stops[1] == stops[end] &&
                length(unique(stops)) == length(stops) - 1)
                println("Warning: Line $i contains repeated stops other than a valid loop closure.")
                feasible = false
            end
        end
    end
    return feasible
end

function check_serviced(shortest, OD)

    serviced = true
    # Check if all OD pairs with a demand is reachable or not
    nbnodes = size(shortest, 1)

    nonserved_OD = Tuple{Int,Int}[]
    for o in 1:nbnodes
        for d in 1:nbnodes
            if OD[o, d] > 0 && !isfinite(shortest[o, d])
                push!(nonserved_OD, (o, d))
            end
        end
    end
    if !isempty(nonserved_OD)
        println("Warning: The following OD pairs with demand are not serviced: ", nonserved_OD)
        serviced = false 
    end
    return serviced, nonserved_OD
end 

function reconstruct_shortestroute(origin, destination, path, lineinfo, directlink)
    stops = [origin]
    lines_taken = Int[]
    current = origin

    while current != destination
        next_node = path[current, destination]  # 0 if direct ride
        if next_node == 0
            push!(lines_taken, lineinfo[current, destination])
            push!(stops, destination)
            break
        else
            # transfer occurs at intermediate node
            push!(lines_taken, lineinfo[current, next_node])
            push!(stops, next_node)
            current = next_node
        end
    end

    # compute ridetimes for each segment
    ridetime = [directlink[stops[s], stops[s+1]] for s in 1:length(stops)-1]

    return stops, lines_taken, ridetime
end
