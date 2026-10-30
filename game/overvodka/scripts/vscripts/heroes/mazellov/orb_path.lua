local Path = {PREVIEW_POINTS = 16}

function Path.Build(origin, control, direction, straight, range, speed)
    local delta = control - origin
    delta.z = 0
    if straight or delta:Length2D() < 1 then
        return {
            {p = origin, length = 0, t = 0, time = 0},
            {p = origin + direction * range, length = range, t = 1, time = range / speed},
        }
    end
    local endpoint = control + direction * (range * 0.6)
    local incoming = (control - origin):Length2D()
    local outgoing = (endpoint - control):Length2D()
    local function time(t)
        return (2 * incoming * t + (outgoing - incoming) * t * t) / speed
    end
    local function point(t)
        return origin * ((1 - t) ^ 2) + control * (2 * (1 - t) * t) + endpoint * (t * t)
    end
    local points = {{p = origin, length = 0, t = 0, time = 0}}
    local function append(t0, p0, t1, p1, depth)
        local midpoint_t = (t0 + t1) / 2
        local midpoint = point(midpoint_t)
        if depth < 14 and ((midpoint - (p0 + p1) * 0.5):Length2D() > 0.25 or (p1 - p0):Length2D() > 25) then
            append(t0, p0, midpoint_t, midpoint, depth + 1)
            append(midpoint_t, midpoint, t1, p1, depth + 1)
        else
            table.insert(points, {p = p1, length = 0, t = t1, time = time(t1)})
        end
    end
    local bend = endpoint - control - (control - origin)
    local turn = math.max(0, math.min(1, -(delta.x * bend.x + delta.y * bend.y) / math.max(bend:Length2D() ^ 2, 0.000001)))
    local split = (delta.x * direction.x + delta.y * direction.y) < 0 and turn > 0 and turn < 1
    if split then
        append(0, origin, turn, point(turn), 0)
        append(turn, point(turn), 1, endpoint, 0)
    else
        append(0, origin, 1, endpoint, 0)
    end
    local extra = math.max(0, range * 2 - speed * time(1))
    local steps = math.ceil(extra / 25)
    for i = 1, steps do
        local distance = extra * i / steps
        table.insert(points, {
            p = endpoint + direction * distance,
            t = 1 + distance / math.max(2 * outgoing, 1),
            time = time(1) + distance / speed,
        })
    end
    local result = {points[1]}
    local limit = range * 2
    for i = 2, #points do
        local previous = result[#result]
        local position = points[i].p
        local distance = (position - previous.p):Length2D()
        local fraction = math.min(1, (limit - previous.length) / math.max(distance, 0.001))
        if (position - origin):Length2D() > range then
            local low, high = 0, 1
            for _ = 1, 24 do
                local middle = (low + high) / 2
                if (previous.p + (position - previous.p) * middle - origin):Length2D() > range then
                    high = middle
                else
                    low = middle
                end
            end
            fraction = math.min(fraction, low)
        end
        table.insert(result, {
            p = previous.p + (position - previous.p) * fraction,
            length = previous.length + distance * fraction,
            t = previous.t + (points[i].t - previous.t) * fraction,
            time = previous.time + (points[i].time - previous.time) * fraction,
        })
        if split and points[i].t == turn and fraction == 1 then
            result.turn = result[#result].length
            result.turn_t = turn
            local tangent = (control - origin) * (1 - turn) + (endpoint - control) * turn
            if tangent:Length2D() > 0.01 then result.turn_direction = tangent:Normalized() end
        end
        if fraction < 1 then break end
    end
    result.incoming = control - origin
    result.bend = bend
    return result
end

function Path.Heading(current, direction, dt)
    if direction:Length2D() < 0.001 then return current or 0 end
    local target = math.atan2(direction.y, direction.x)
    if current == nil then return target end
    local turn = math.atan2(math.sin(target - current), math.cos(target - current))
    if math.abs(math.abs(turn) - math.pi) < 0.001 then turn = math.pi end
    local step = turn * (1 - math.exp(-math.max(0, dt) / 0.12))
    return current + math.max(-math.rad(360) * dt, math.min(math.rad(360) * dt, step))
end

function Path.DistanceAtTime(path, elapsed)
    for i = 2, #path do
        local previous, point = path[i - 1], path[i]
        if point.time >= elapsed then
            local fraction = math.max(0, (elapsed - previous.time) / math.max(point.time - previous.time, 0.000001))
            return previous.length + (point.length - previous.length) * fraction
        end
    end
    return path[#path].length
end

function Path.At(path, distance)
    distance = math.max(0, math.min(distance, path[#path].length))
    for i = 2, #path do
        if path[i].length >= distance then
            local previous, point = path[i - 1], path[i]
            local direction = point.p - previous.p
            local fraction = (distance - previous.length) / math.max(point.length - previous.length, 0.001)
            return previous.p + direction * fraction, direction:Normalized()
        end
    end
    return path[#path].p, Vector(1, 0, 0)
end

function Path.Bank(current, target, dt)
    target = math.max(-math.rad(18), math.min(math.rad(18), target * 0.22))
    return current + (target - current) * (1 - math.exp(-math.max(0, dt) / 0.12))
end

function Path.Preview(path)
    local result, sections, directions = {}, {}, {}
    local smooth = path.incoming and (not path.turn or path.turn_direction)
    local finish = path[#path].t
    local segment = 2
    local function append(t, section)
        while segment < #path and path[segment].t < t do
            segment = segment + 1
        end
        local previous, point = path[segment - 1], path[segment]
        local fraction = (t - previous.t) / math.max(point.t - previous.t, 0.000001)
        local position = previous.p + (point.p - previous.p) * fraction
        if path.incoming and t < finish then
            local curve_t = math.min(t, 1)
            position = path[1].p + path.incoming * (2 * curve_t) + path.bend * (curve_t * curve_t)
            if t > 1 then
                position = position + (path.incoming + path.bend) * (2 * (t - 1))
            end
        end
        table.insert(result, position)
        table.insert(sections, section)
        if smooth then
            directions[#result] = (path.incoming + path.bend * math.min(t, 1)):Normalized()
        end
    end
    if path.turn then
        local turn = path.turn_t
        local split = not path.turn_direction
        local intervals = Path.PREVIEW_POINTS - (split and 2 or 1)
        local minimum = split and 1 or 2
        local before = math.max(minimum, math.min(intervals - minimum, math.floor(intervals * turn / finish + 0.5)))
        local after = intervals - before
        if split then
            for i = 0, before do
                append(turn * i / before, 0)
            end
            for i = 0, after do
                append(turn + (finish - turn) * i / after, 1)
            end
        else
            local step = math.min(turn / before, (finish - turn) / after)
            for i = 0, before - 1 do
                append((turn - step) * i / (before - 1), 0)
            end
            append(turn, 0)
            for i = 1, after do
                append(turn + step + (finish - turn - step) * (i - 1) / (after - 1), 0)
            end
        end
    else
        for i = 0, Path.PREVIEW_POINTS - 1 do
            append(finish * i / (Path.PREVIEW_POINTS - 1), 0)
        end
    end
    return result, sections, directions
end

function Path.Edges(points, sections, radius, directions)
    local left, right = {}, {}
    local side = 1
    for i, point in ipairs(points) do
        local before = i > 1 and sections[i - 1] == sections[i] and points[i - 1] or point
        local after = i < #points and sections[i + 1] == sections[i] and points[i + 1] or point
        local tangent = directions[i] or (after - before):Normalized()
        local normal = Vector(-tangent.y, tangent.x, 0)
        if i > 1 and sections[i - 1] ~= sections[i] then
            side = -side
        end
        normal = normal * side
        left[i] = point + normal * radius
        right[i] = point - normal * radius
    end
    for _, edge in ipairs({left, right}) do
        for i = 1, #edge - 2 do
            for j = i + 2, #edge - 1 do
                local a, b = edge[i], edge[j]
                local incoming = edge[i + 1] - a
                local outgoing = edge[j + 1] - b
                local cross = incoming.x * outgoing.y - incoming.y * outgoing.x
                if math.abs(cross) > 0.000001 then
                    local delta = b - a
                    local t = (delta.x * outgoing.y - delta.y * outgoing.x) / cross
                    local u = (delta.x * incoming.y - delta.y * incoming.x) / cross
                    if t >= 0 and t <= 1 and u >= 0 and u <= 1 then
                        local intersection = a + incoming * t
                        for k = i + 1, j do
                            edge[k] = intersection
                        end
                    end
                end
            end
        end
    end
    return left, right
end

return Path
