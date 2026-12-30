function out = simulateStore(P, scen, nRuns, seed)
%SIMULATESTORE  Hour-by-hour Monte Carlo simulation of the store.
%   out = simulateStore(P, scen, nRuns, seed)
%
%   Every hour: customers arrive (Poisson), queue at the checkout, some
%   give up waiting, and the ones served buy products if there is stock.
%   Every night: costs are booked and the reorder-point rule places orders
%   that arrive after the lead time.
%
%   All nRuns replications run at once (vectorised across runs). Using the
%   same seed for every scenario gives common random numbers, so the
%   difference between two scenarios is not drowned in sampling noise.

rng(seed);
nD = P.nDays;  nH = numel(P.hours);  nC = numel(P.cat);  L = P.leadTime;

staff        = scen.staffByHour;
reorderPoint = P.reorderPoint * scen.reorderMult;
orderQty     = P.orderQty * scen.orderQtyMult;

% --- state -----------------------------------------------------------------
stock    = repmat(P.stock0, nRuns, 1);          % nRuns x nC
incoming = zeros(nRuns, nC, nD + L + 1);        % deliveries on the way, by arrival day

% --- outputs ---------------------------------------------------------------
z = zeros(nRuns, nD);
out.name      = scen.name;
out.scen      = scen;
out.dow       = mod(P.startDow - 1 + (0:nD-1), 7) + 1;
out.revenue   = z;   out.cogs      = z;   out.lostRevenue = z;
out.arrivals  = z;   out.served    = z;   out.balked      = z;
out.staffCost = z;   out.holding   = z;   out.orderCost   = z;
out.rent      = P.rentPerDay * ones(nRuns, nD);
out.wantUnits = zeros(nRuns, nD, nC);
out.lostUnits = zeros(nRuns, nD, nC);
out.stockEnd  = zeros(nRuns, nD, nC);
out.arrH      = zeros(nRuns, nD, nH);           % arrivals by hour
out.queueH    = zeros(nRuns, nD, nH);           % people still waiting at the end of each hour

for d = 1:nD
    dow = out.dow(d);
    stock = stock + incoming(:, :, d);          % this morning's deliveries

    % is the promotion running today?
    promoOn = strcmp(scen.discountDays, 'all') || ...
              (strcmp(scen.discountDays, 'weekend') && dow >= 6);
    if promoOn, dToday = scen.discount; else, dToday = zeros(1, nC); end
    priceToday = P.price .* (1 - dToday);
    demandMult = (1 - dToday) .^ (-P.elasticity);        % constant-elasticity demand
    footfall   = 1 + P.trafficLift * max(dToday);

    shock = exp(P.dayNoiseSigma * randn(nRuns, 1) - P.dayNoiseSigma^2 / 2);   % mean 1
    queue = zeros(nRuns, 1);

    for h = 1:nH
        lam    = P.baseArrivals * P.hourProfile(h) * P.dowFactor(dow) * footfall * shock;
        arr    = poissonDraw(lam);
        demand = arr + queue;
        served = min(demand, staff(h) * P.serviceRate);
        left   = demand - served;
        balk   = round(P.balkRate * left);               % the impatient leave
        queue  = left - balk;

        out.arrivals(:, d) = out.arrivals(:, d) + arr;
        out.served(:, d)   = out.served(:, d)   + served;
        out.balked(:, d)   = out.balked(:, d)   + balk;
        out.arrH(:, d, h)  = arr;
        out.queueH(:, d, h) = queue;

        for c = 1:nC
            want = poissonDraw(served * P.attach(c) * demandMult(c));
            sold = min(want, stock(:, c));               % cannot sell what is not on the shelf
            lost = want - sold;
            stock(:, c) = stock(:, c) - sold;
            out.revenue(:, d)   = out.revenue(:, d)   + sold * priceToday(c);
            out.cogs(:, d)      = out.cogs(:, d)      + sold * P.unitCost(c);
            out.lostRevenue(:, d) = out.lostRevenue(:, d) + lost * priceToday(c);
            out.wantUnits(:, d, c) = out.wantUnits(:, d, c) + want;
            out.lostUnits(:, d, c) = out.lostUnits(:, d, c) + lost;
        end
    end
    out.balked(:, d) = out.balked(:, d) + queue;         % anyone still waiting at closing walks out

    % --- night: book costs, review inventory, reorder ---------------------------
    out.staffCost(:, d) = P.wagePerHour * sum(staff);
    out.holding(:, d)   = stock * P.holdCost';
    out.stockEnd(:, d, :) = reshape(stock, nRuns, 1, nC);

    onOrder = sum(incoming(:, :, d+1:end), 3);
    trigger = (stock + onOrder) <= repmat(reorderPoint, nRuns, 1);
    incoming(:, :, d+L) = incoming(:, :, d+L) + trigger .* repmat(orderQty, nRuns, 1);
    out.orderCost(:, d) = P.orderCost * sum(trigger, 2);
end

% --- roll-ups ----------------------------------------------------------------
out.grossProfit  = out.revenue - out.cogs;
out.profit       = out.grossProfit - out.staffCost - out.rent - out.holding - out.orderCost;
out.totalProfit  = sum(out.profit, 2);
out.fillRate     = 1 - sum(sum(out.lostUnits, 3), 2) ./ sum(sum(out.wantUnits, 3), 2);
out.serviceLevel = 1 - sum(out.balked, 2) ./ sum(out.arrivals, 2);
end
