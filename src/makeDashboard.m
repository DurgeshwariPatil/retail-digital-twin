function fig = makeDashboard(results, R, P, C, best, outFile)
%MAKEDASHBOARD  One-figure summary of the digital twin (the hero image).
%   makeDashboard(results, R, P, C, best, outFile)
%     results  cell array of simulateStore outputs (results{1} = baseline)
%     R        output of summarizeResults
%     P        parameters from defaultParams
%     C        palette from setTheme
%     best     index of the scenario to feature against the baseline
%     outFile  PNG path ('' to skip saving)

base  = results{1};
alt   = results{best};
n     = numel(results);
nH    = numel(P.hours);
nRuns = numel(base.totalProfit);
col   = scenColor(C, best);

fig = figure('Color', C.bg, 'Position', [30 30 1600 900], 'Name', 'Retail store digital twin');
t = tiledlayout(fig, 2, 3, 'TileSpacing', 'loose', 'Padding', 'loose');
title(t, 'RETAIL STORE DIGITAL TWIN', 'Color', C.text, 'FontSize', 22, 'FontWeight', 'bold');
try
    subtitle(t, sprintf('%d simulated %d-day quarters per scenario  |  hourly footfall, checkout queues and inventory', ...
        nRuns, P.nDays), 'Color', C.muted, 'FontSize', 12);
catch
    % subtitle is not available in older releases
end

%% 1. When customers arrive ---------------------------------------------------
ax = nexttile(t);
heat = zeros(7, nH);
for k = 1:7
    idx = base.dow == k;
    heat(k, :) = squeeze(mean(mean(base.arrH(:, idx, :), 1), 2))';
end
imagesc(ax, heat);
colormap(ax, heatColormap(C));
ax.XTick = 1:nH;   ax.XTickLabel = arrayfun(@num2str, P.hours, 'UniformOutput', false);
ax.YTick = 1:7;    ax.YTickLabel = P.dowNames;
ax.TickLength = [0 0];
top = max(heat(:));
for i = 1:7
    for j = 1:nH
        if heat(i, j) > 0.5 * top, tc = C.bg; else, tc = C.text; end
        text(ax, j, i, sprintf('%.0f', heat(i, j)), 'Color', tc, 'FontSize', 9, ...
            'HorizontalAlignment', 'center');
    end
end
isWe = base.dow >= 6;
lift = mean(mean(base.arrivals(:, isWe))) / mean(mean(base.arrivals(:, ~isWe))) - 1;
title(ax, sprintf('Weekends bring %.0f%% more customers', 100 * lift));
xlabel(ax, 'Hour of day (average customers arriving)');
polish(ax, C);

%% 2. Where the queue builds ----------------------------------------------------
ax = nexttile(t);   hold(ax, 'on');
hrs = P.hours(:);
q0  = squeeze(mean(mean(base.queueH, 1), 2));   q0 = q0(:);
area(ax, hrs, q0, 'FaceColor', C.muted, 'FaceAlpha', 0.15, 'EdgeColor', 'none');
h1 = plot(ax, hrs, q0, '-o', 'Color', C.muted, 'MarkerFaceColor', C.muted, 'MarkerSize', 5);
sk = 0;                                          % first scenario that changes the staffing
for k = 2:n
    if any(results{k}.scen.staffByHour ~= base.scen.staffByHour), sk = k; break; end
end
if sk > 0
    q1 = squeeze(mean(mean(results{sk}.queueH, 1), 2));   q1 = q1(:);
    h2 = plot(ax, hrs, q1, '-o', 'Color', scenColor(C, sk), ...
        'MarkerFaceColor', scenColor(C, sk), 'MarkerSize', 5);
    legend(ax, [h1 h2], {base.name, results{sk}.name}, 'Location', 'northwest', ...
        'Box', 'off', 'TextColor', C.text);
end
ax.XTick = P.hours;   ax.YGrid = 'on';
title(ax, sprintf('Queues drive away %.0f customers a day', mean(base.balked(:))));
xlabel(ax, 'Hour of day');   ylabel(ax, 'Customers waiting (average)');
polish(ax, C);

%% 3. Profit is a range, not a number ------------------------------------------------
ax = nexttile(t);   hold(ax, 'on');
x1 = base.totalProfit / 1e3;    x2 = alt.totalProfit / 1e3;
lo = min([x1; x2]);   hi = max([x1; x2]);   pad = 0.15 * (hi - lo);
xi = linspace(lo - pad, hi + pad, 240);
f1 = kde(x1, xi);     f2 = kde(x2, xi);
p1 = fill(ax, [xi fliplr(xi)], [f1 zeros(1, numel(xi))], C.muted, ...
    'FaceAlpha', 0.25, 'EdgeColor', C.muted, 'LineWidth', 2);
p2 = fill(ax, [xi fliplr(xi)], [f2 zeros(1, numel(xi))], col, ...
    'FaceAlpha', 0.25, 'EdgeColor', col, 'LineWidth', 2);
ylim(ax, [0 1.35 * max([f1 f2])]);                 % headroom so the legend does not sit on the curves
xline(ax, mean(x1), '--', 'Color', C.muted, 'LineWidth', 1.2);
xline(ax, mean(x2), '--', 'Color', col,     'LineWidth', 1.2);
legend(ax, [p1 p2], {base.name, alt.name}, 'Location', 'northwest', 'Box', 'off', 'TextColor', C.text);
ax.YTick = [];
title(ax, sprintf('Beats baseline in %.0f%% of runs', 100 * R.probBeat(best)));
xlabel(ax, sprintf('Net profit over %d days (INR thousand)', P.nDays));
ylabel(ax, 'Likelihood');
polish(ax, C);

%% 4. Cumulative profit -----------------------------------------------------------
ax = nexttile(t);   hold(ax, 'on');
days = 1:P.nDays;
[lo1, md1, hi1] = fan(base.profit);
[lo2, md2, hi2] = fan(alt.profit);
fill(ax, [days fliplr(days)], [lo1 fliplr(hi1)], C.muted, 'FaceAlpha', 0.18, 'EdgeColor', 'none');
fill(ax, [days fliplr(days)], [lo2 fliplr(hi2)], col,     'FaceAlpha', 0.18, 'EdgeColor', 'none');
l1 = plot(ax, days, md1, 'Color', C.muted, 'LineWidth', 2.5);
l2 = plot(ax, days, md2, 'Color', col,     'LineWidth', 2.5);
legend(ax, [l1 l2], {base.name, alt.name}, 'Location', 'northwest', 'Box', 'off', 'TextColor', C.text);
xlim(ax, [1 P.nDays]);   ax.YGrid = 'on';
title(ax, 'Cumulative profit: median and 5-95% band');
xlabel(ax, 'Day');   ylabel(ax, 'INR thousand');
polish(ax, C);

%% 5. Gain versus baseline ----------------------------------------------------------
ax = nexttile(t);   hold(ax, 'on');
m   = n - 1;
up  = R.uplift(2:n)   / 1e3;
p5  = R.upliftP5(2:n) / 1e3;
p95 = R.upliftP95(2:n) / 1e3;
cd  = zeros(m, 3);
for k = 1:m, cd(k, :) = scenColor(C, k + 1); end
b = barh(ax, 1:m, up, 0.55, 'FaceColor', 'flat', 'EdgeColor', 'none');
b.CData = cd;
for k = 1:m
    plot(ax, [p5(k) p95(k)], [k k], '-', 'Color', C.text, 'LineWidth', 1.6);
end
lowEnd = min([0; p5(:)]);   highEnd = max([0; p95(:)]);   span = highEnd - lowEnd;
xlim(ax, [lowEnd - 0.08 * span, highEnd + 0.25 * span]);
ylim(ax, [0.4, m + 0.6]);
ax.YTick = 1:m;   ax.YTickLabel = R.name(2:n);   ax.YDir = 'reverse';
xline(ax, 0, '-', 'Color', C.muted, 'LineWidth', 1);
for k = 1:m
    text(ax, max(p95(k), up(k)) + 0.02 * span, k, sprintf('%+.0fk', up(k)), 'Color', C.text, ...
        'FontSize', 11, 'FontWeight', 'bold', 'VerticalAlignment', 'middle');
end
title(ax, 'Extra profit per quarter vs baseline');
xlabel(ax, 'INR thousand. Bar = average, line = 5th to 95th percentile');
polish(ax, C);

%% 6. Recommendation card ------------------------------------------------------------
ax = nexttile(t);
hold(ax, 'on');                    % without this, plot() below wipes the text and resets the axes
ax.XTick = [];   ax.YTick = [];   ax.Box = 'on';
ax.Color = C.panel;   ax.XColor = C.grid;   ax.YColor = C.grid;   ax.LineWidth = 1.2;
xlim(ax, [0 1]);   ylim(ax, [0 1]);
x0 = 0.07;
text(ax, x0, 0.93, 'RECOMMENDATION', 'Color', C.muted, 'FontSize', 11, 'FontWeight', 'bold', 'VerticalAlignment', 'top');
text(ax, x0, 0.85, alt.name, 'Color', col, 'FontSize', 21, 'FontWeight', 'bold', 'VerticalAlignment', 'top');
text(ax, x0, 0.71, sprintf('%+.0fk INR expected profit per quarter', R.uplift(best) / 1e3), ...
    'Color', C.text, 'FontSize', 12, 'VerticalAlignment', 'top');
text(ax, x0, 0.63, sprintf('Beats baseline in %.0f%% of simulated quarters', 100 * R.probBeat(best)), ...
    'Color', C.text, 'FontSize', 12, 'VerticalAlignment', 'top');
text(ax, x0, 0.55, sprintf('Bad-luck case (5th percentile): %+.0fk INR', R.upliftP5(best) / 1e3), ...
    'Color', C.text, 'FontSize', 12, 'VerticalAlignment', 'top');
plot(ax, [x0 1 - x0], [0.45 0.45], '-', 'Color', C.grid, 'LineWidth', 1);
text(ax, x0, 0.40, 'WHERE THE BASELINE LEAKS', 'Color', C.muted, 'FontSize', 11, 'FontWeight', 'bold', 'VerticalAlignment', 'top');
text(ax, x0, 0.31, sprintf('%.0f customers walk out of queues per quarter', R.walkouts(1)), ...
    'Color', C.coral, 'FontSize', 12, 'VerticalAlignment', 'top');
text(ax, x0, 0.23, sprintf('INR %.0fk of sales lost to empty shelves', R.lostSales(1) / 1e3), ...
    'Color', C.coral, 'FontSize', 12, 'VerticalAlignment', 'top');
text(ax, x0, 0.12, sprintf('%.1f%% of customers served  |  %.1f%% of demand in stock', ...
    100 * R.serviceLevel(1), 100 * R.fillRate(1)), 'Color', C.muted, 'FontSize', 10, 'VerticalAlignment', 'top');

drawnow;
if nargin >= 6 && ~isempty(outFile)
    try
        exportgraphics(fig, outFile, 'Resolution', 150, 'BackgroundColor', C.bg);
    catch
        saveas(fig, outFile);
    end
end
end

% ============================== local helpers ===============================

function c = scenColor(C, k)
c = C.scen(mod(k - 1, size(C.scen, 1)) + 1, :);
end

function cm = heatColormap(C)
cm = interp1([0 0.55 1], [C.panel; C.teal; C.amber], linspace(0, 1, 256));
end

function polish(ax, C)
ax.Color = C.panel;
ax.XColor = C.muted;   ax.YColor = C.muted;
ax.GridColor = C.grid; ax.GridAlpha = 1;
ax.FontSize = 10.5;
ax.Title.Color = C.text;   ax.Title.FontSize = 12.5;   ax.Title.FontWeight = 'bold';
ax.XLabel.Color = C.muted; ax.YLabel.Color = C.muted;
try
    ax.TitleHorizontalAlignment = 'left';
catch
end
end

function f = kde(x, xi)
% Gaussian kernel density estimate (Silverman bandwidth), base MATLAB only.
x  = x(:);
bw = 1.06 * std(x) * numel(x)^(-1/5);
if bw == 0, bw = 1; end
f = zeros(size(xi));
for i = 1:numel(xi)
    f(i) = mean(exp(-0.5 * ((xi(i) - x) / bw).^2)) / (bw * sqrt(2 * pi));
end
end

function [lo, md, hi] = fan(profit)
% 5th, 50th and 95th percentile of cumulative profit (INR thousand) for every day.
cum = cumsum(profit, 2) / 1e3;
nd  = size(cum, 2);
lo = zeros(1, nd);   md = lo;   hi = lo;
for d = 1:nd
    q = pct(cum(:, d), [5 50 95]);
    lo(d) = q(1);   md(d) = q(2);   hi(d) = q(3);
end
end
