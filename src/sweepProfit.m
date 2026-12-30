function G = sweepProfit(P, nRuns, seed)
%SWEEPPROFIT  Profit landscape over two decisions (a grid of simulations).
%   G = sweepProfit(P, nRuns, seed)
%
%   x axis: reorder-point multiplier (how early the store reorders stock)
%   y axis: weekend snack discount (fraction off, 0.15 = 15% off)
%   z     : mean profit per quarter (INR thousand), with rush-hour staffing on
%
%   Every grid point reuses the same seed (common random numbers), so the
%   surface is smooth instead of jittery.

nH   = numel(P.hours);
peak = false(1, nH);
peak([3 4 8 9 10]) = true;
rush = P.staffBase + peak;

G.reorderMult = linspace(0.6, 2.0, 8);
G.discount    = linspace(0, 0.30, 7);
G.profit      = zeros(numel(G.discount), numel(G.reorderMult));   % rows = discount, cols = reorder

for i = 1:numel(G.discount)
    for j = 1:numel(G.reorderMult)
        s = makeScenario(P, 'sweep', 'staffByHour', rush, ...
                         'discount', [0 G.discount(i) 0], 'discountDays', 'weekend', ...
                         'reorderMult', G.reorderMult(j), 'orderQtyMult', 1.2);
        o = simulateStore(P, s, nRuns, seed);
        G.profit(i, j) = mean(o.totalProfit) / 1e3;
    end
end

[G.best, k] = max(G.profit(:));
[bi, bj]    = ind2sub(size(G.profit), k);
G.bestDiscount    = G.discount(bi);
G.bestReorderMult = G.reorderMult(bj);
end
