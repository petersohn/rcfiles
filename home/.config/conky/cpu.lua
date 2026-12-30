local last_update
local last_busy, last_total
local samples = {}
local usage = '0'

local function cpu_times()
    local stat = io.open('/proc/stat', 'r')
    if not stat then
        return
    end
    local line = stat:read('*l')
    stat:close()

    local user, nice, system, idle, iowait, irq, softirq, steal =
        (line or ''):match('^cpu%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)%s+(%d+)')
    if user then
        local busy = user + nice + system + irq + softirq + steal
        return busy, busy + idle + iowait
    end
end

function conky_cpu_usage(cpu_count, sample_count)
    local update = conky_parse('${updates}')
    if update == last_update then
        return usage
    end
    last_update = update

    local busy, total = cpu_times()
    if not total then
        usage = ('%.0f'):format(conky_parse('${cpu}') * cpu_count)
        return usage
    end
    if last_total and total > last_total then
        local fraction = (busy - last_busy) / (total - last_total)
        samples[#samples + 1] = math.max(0, math.min(1, fraction))
        if #samples > math.max(1, tonumber(sample_count)) then
            table.remove(samples, 1)
        end

        local sum = 0
        for _, sample in ipairs(samples) do
            sum = sum + sample
        end
        usage = ('%.0f'):format(100 * cpu_count * sum / #samples)
    end
    last_busy, last_total = busy, total
    return usage
end
