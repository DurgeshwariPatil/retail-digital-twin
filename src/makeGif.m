function makeGif(base, alt, P, C, outFile)
%MAKEGIF  Animated GIF: one simulated quarter unfolding day by day.
%   makeGif(base, alt, P, C, outFile) replays the most typical baseline run
%   (the one closest to the median profit) and, for the same random draws,
%   the chosen alternative scenario.

[~, r] = min(abs(base.totalProfit - median(base.totalProfit)));
nD   = P.nDays;
nC   = numel(P.cat);
days = 1:nD;
col  = C.teal;
catCol = [C.teal; C.amber; C.violet];

cumB = cumsum(base.profit(r, :)) / 1e3;
cumA = cumsum(alt.profit(r, :))  / 1e3;
arr  = base.arrivals(r, :);
walk = base.balked(r, :);
isWe = base.dow >= 6;
stk  = squeeze(base.stockEnd(r, :, :));                      % nD x nC
stk  = stk ./ repmat(max(stk, [], 1), nD, 1) * 100;          % shelf fullness, % of the run's peak
stockoutDay = sum(base.lostUnits(r, :, :), 3) > 0;           % 1 x nD
yWd = arr;   yWd(isWe)  = NaN;                               % weekday bars
yWe = arr;   yWe(~isWe) = NaN;                               % weekend bars

fig = figure('Color', C.bg, 'Position', [100 100 960 540], 'Name', 'Quarter in motion');
t = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(t, 'A QUARTER IN THE LIFE OF THE STORE', 'Color', C.text, 'FontSize', 15, 'FontWeight', 'bold');

% --- top: cumulative profit ---------------------------------------------------
ax1 = nexttile(1, [1 2]);   hold(ax1, 'on');
hB = plot(ax1, NaN, NaN, 'Color', C.muted, 'LineWidth', 2.5);
hA = plot(ax1, NaN, NaN, 'Color', col,     'LineWidth', 2.5);
xlim(ax1, [1 nD]);
ylim(ax1, [min(0, min([cumB cumA])), max([cumB cumA]) * 1.1]);
ylabel(ax1, 'Cumulative profit (INR k)');
legend(ax1, [hB hA], {base.name, alt.name}, 'Location', 'southeast', 'Box', 'off', 'TextColor', C.text);
txt = text(ax1, 0.02, 0.93, '', 'Units', 'normalized', 'FontSize', 15, 'FontWeight', 'bold', ...
    'Color', C.text, 'VerticalAlignment', 'top');
polish(ax1, C);

% --- bottom left: shelves -----------------------------------------------------
ax2 = nexttile(3);   hold(ax2, 'on');
hS = gobjects(1, nC);
for c = 1:nC
    hS(c) = plot(ax2, NaN, NaN, 'Color', catCol(c, :), 'LineWidth', 1.8);
end
hX = plot(ax2, NaN, NaN, 's', 'MarkerFaceColor', C.coral, 'MarkerEdgeColor', 'none', 'MarkerSize', 6);
xlim(ax2, [1 nD]);   ylim(ax2, [-8 130]);   ax2.YTick = [0 50 100];
ylabel(ax2, 'Shelf fullness (%)');
title(ax2, 'Shelves (red = stock-out day)');
legend(ax2, hS, P.cat, 'Location', 'north', 'NumColumns', nC, 'Box', 'off', 'TextColor', C.text, 'FontSize', 9);
polish(ax2, C);

% --- bottom right: footfall and walk-outs ---------------------------------------------
ax3 = nexttile(4);   hold(ax3, 'on');
bWd = bar(ax3, days, zeros(1, nD), 0.85, 'FaceColor', C.muted, 'EdgeColor', 'none');
bWe = bar(ax3, days, zeros(1, nD), 0.85, 'FaceColor', C.amber, 'EdgeColor', 'none');
hW  = plot(ax3, NaN, NaN, '-', 'Color', C.coral, 'LineWidth', 1.8);
xlim(ax3, [0.5 nD + 0.5]);   ylim(ax3, [0 max(arr) * 1.2]);
ylabel(ax3, 'Customers per day');
title(ax3, 'Footfall (amber = weekend) and walk-outs (red)');
polish(ax3, C);

% --- animate ----------------------------------------------------------------------
frames = unique([2:2:nD, nD]);
for i = 1:numel(frames)
    k = frames(i);
    set(hB, 'XData', 1:k, 'YData', cumB(1:k));
    set(hA, 'XData', 1:k, 'YData', cumA(1:k));
    for c = 1:nC
        set(hS(c), 'XData', 1:k, 'YData', stk(1:k, c));
    end
    so = find(stockoutDay(1:k));
    set(hX, 'XData', so, 'YData', -4 * ones(size(so)));
    a = yWd;   a(k+1:end) = NaN;   set(bWd, 'YData', a);
    a = yWe;   a(k+1:end) = NaN;   set(bWe, 'YData', a);
    set(hW, 'XData', 1:k, 'YData', walk(1:k));
    set(txt, 'String', sprintf('Day %d  %s', k, P.dowNames{base.dow(k)}));
    drawnow;

    im = frame2im(getframe(fig));
    [A, map] = rgb2ind(im, 256);
    if i == 1
        imwrite(A, map, outFile, 'gif', 'LoopCount', Inf, 'DelayTime', 0.12);
    else
        imwrite(A, map, outFile, 'gif', 'WriteMode', 'append', 'DelayTime', 0.12);
    end
end
imwrite(A, map, outFile, 'gif', 'WriteMode', 'append', 'DelayTime', 3);   % hold the last frame
close(fig);
end

function polish(ax, C)
ax.Color = C.panel;
ax.XColor = C.muted;   ax.YColor = C.muted;
ax.GridColor = C.grid; ax.GridAlpha = 1;
ax.FontSize = 9.5;
ax.Title.Color = C.text;   ax.Title.FontSize = 10.5;   ax.Title.FontWeight = 'bold';
ax.YLabel.Color = C.muted;
ax.YGrid = 'on';
try
    ax.TitleHorizontalAlignment = 'left';
catch
end
end
