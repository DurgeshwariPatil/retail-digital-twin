function makeSurface(G, C, pngFile, gifFile)
%MAKESURFACE  3D profit landscape, plus an optional rotating GIF.
%   makeSurface(G, C, pngFile, gifFile)
%     G        output of sweepProfit
%     C        palette from setTheme
%     pngFile  still image path ('' to skip)
%     gifFile  rotating animation path ('' to skip)

% --- smooth the coarse grid so the surface looks continuous ----------------------
[X, Y] = meshgrid(G.reorderMult, 100 * G.discount);
xi = linspace(min(G.reorderMult), max(G.reorderMult), 70);
yi = linspace(100 * min(G.discount), 100 * max(G.discount), 70);
[Xi, Yi] = meshgrid(xi, yi);
Zi = interp2(X, Y, G.profit, Xi, Yi, 'spline');

[zBest, k] = max(Zi(:));                 % optimum of the smoothed surface
xBest = Xi(k);   yBest = Yi(k);
zMin  = min(Zi(:));
zLo   = zMin - 0.12 * (max(Zi(:)) - zMin);

fig = figure('Color', C.bg, 'Position', [60 60 1000 760], 'Name', 'Profit landscape');
ax  = axes(fig);   hold(ax, 'on');
ax.Color = C.bg;

s = surf(ax, Xi, Yi, Zi, 'EdgeColor', 'none', 'FaceColor', 'interp', 'FaceAlpha', 0.97);
colormap(ax, interp1([0 0.5 1], [0.20 0.16 0.42; C.teal; C.amber], linspace(0, 1, 256)));
contour3(ax, Xi, Yi, Zi, 12, 'LineColor', [1 1 1], 'LineWidth', 0.4);          % faint contour lines on the surface
contour(ax, Xi, Yi, Zi, 12, 'LineColor', C.muted, 'LineWidth', 0.8, ...        %#ok<*NASGU> floor map
    'ZLocation', zLo);

plot3(ax, [xBest xBest], [yBest yBest], [zLo zBest], '-', 'Color', C.coral, 'LineWidth', 1.6);
plot3(ax, xBest, yBest, zBest, 'o', 'MarkerSize', 11, 'MarkerFaceColor', C.coral, ...
    'MarkerEdgeColor', C.text, 'LineWidth', 1.5);
% caption in its own strip at the bottom of the figure, clear of the axes and the colorbar
annotation(fig, 'textbox', [0.03 0.01 0.94 0.06], ...
    'String', sprintf('Sweet spot: %.0f%% weekend snack promo + reorder x%.1f = INR %.0fk per quarter', ...
    yBest, xBest, zBest), 'EdgeColor', 'none', 'Color', C.coral, 'FontSize', 12, ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');

% --- axes, light, camera ----------------------------------------------------------------
ax.XColor = C.muted;   ax.YColor = C.muted;   ax.ZColor = C.muted;
ax.GridColor = C.grid; ax.GridAlpha = 1;
ax.XGrid = 'on';  ax.YGrid = 'on';  ax.ZGrid = 'on';
ax.FontSize = 11;
ax.Box = 'off';
xlim(ax, [min(xi) max(xi)]);   ylim(ax, [min(yi) max(yi)]);   zlim(ax, [zLo, max(Zi(:)) * 1.02]);
xlabel(ax, 'Reorder point (x current policy)', 'Color', C.muted, 'FontSize', 12);
ylabel(ax, 'Weekend snack discount (%)',        'Color', C.muted, 'FontSize', 12);
zlabel(ax, 'Profit per quarter (INR k)',        'Color', C.muted, 'FontSize', 12);
title(ax, 'PROFIT LANDSCAPE', 'Color', C.text, 'FontSize', 22, 'FontWeight', 'bold');
try
    subtitle(ax, 'Each point is the average of simulated quarters, with rush-hour staffing on', ...
        'Color', C.muted, 'FontSize', 12);
catch
end
view(ax, -38, 28);
pbaspect(ax, [1.2 1 0.85]);              % taller box so the hill looks like a hill
lighting(ax, 'gouraud');   material(ax, 'dull');
camlight(ax, 'headlight');   camlight(ax, 'left');
try
    ax.Projection = 'perspective';
catch
end
cb = colorbar(ax);
cb.Color = C.muted;   cb.Label.String = 'INR thousand';   cb.Label.Color = C.muted;
ax.Position = [0.09 0.14 0.71 0.68];       % leave room for the caption strip
cb.Position = [0.89 0.27 0.02 0.46];
drawnow;

% --- still image --------------------------------------------------------------------------
if nargin >= 3 && ~isempty(pngFile)
    try
        exportgraphics(fig, pngFile, 'Resolution', 150, 'BackgroundColor', C.bg);
    catch
        saveas(fig, pngFile);
    end
end

% --- rotating GIF -------------------------------------------------------------------------
if nargin >= 4 && ~isempty(gifFile)
    set(fig, 'Position', [60 60 800 620]);
    az = -38 + (0:6:354);                  % one full turn in 60 frames
    for i = 1:numel(az)
        view(ax, az(i), 28);
        drawnow;
        im = frame2im(getframe(fig));
        [A, map] = rgb2ind(im, 128);
        if i == 1
            imwrite(A, map, gifFile, 'gif', 'LoopCount', Inf, 'DelayTime', 0.06);
        else
            imwrite(A, map, gifFile, 'gif', 'WriteMode', 'append', 'DelayTime', 0.06);
        end
    end
end
end
