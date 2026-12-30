%% RETAIL STORE DIGITAL TWIN
%  Which decision makes a small store more profitable: staffing the rush
%  hours, a weekend promotion, or smarter reordering?
%
%  Press Run. It simulates hundreds of 90-day quarters per scenario and
%  writes everything to the results/ folder:
%    dashboard.png         the hero image
%    quarter_in_motion.gif the animation
%    profit_landscape.png  3D surface of profit vs stock policy and promo depth
%    profit_landscape.gif  the same surface, rotating
%    summary.csv / .md     numbers per scenario

clear; clc; close all;
here = fileparts(mfilename('fullpath'));
if isempty(here), here = pwd; end
addpath(fullfile(here, 'src'));
resDir = fullfile(here, 'results');
if ~exist(resDir, 'dir'), mkdir(resDir); end

%% Settings
nRuns = 500;      % simulated quarters per scenario
seed  = 2026;     % same seed for every scenario = common random numbers

%% Simulate every scenario
P = defaultParams();
S = defineScenarios(P);
results = cell(1, numel(S));
for k = 1:numel(S)
    fprintf('Simulating %-22s ', S(k).name);
    tic;
    results{k} = simulateStore(P, S(k), nRuns, seed);
    fprintf('(%.1f s)\n', toc);
end

%% Summarise and pick the best alternative
R = summarizeResults(results, fullfile(resDir, 'summary'));
[~, order] = sort(R.meanProfit, 'descend');
best = order(1);
if best == 1, best = order(2); end

fprintf('\n%-22s %14s %20s %12s\n', 'Scenario', 'Profit (INR k)', 'vs baseline (INR k)', 'Beats base');
for k = 1:numel(S)
    if k == 1
        fprintf('%-22s %14.0f %20s %12s\n', R.name{k}, R.meanProfit(k)/1e3, '-', '-');
    else
        fprintf('%-22s %14.0f %+20.0f %11.0f%%\n', R.name{k}, R.meanProfit(k)/1e3, ...
            R.uplift(k)/1e3, 100*R.probBeat(k));
    end
end

%% Headline findings 
base = results{1};
isWe = base.dow >= 6;
lift = mean(mean(base.arrivals(:, isWe))) / mean(mean(base.arrivals(:, ~isWe))) - 1;
lostUnits = squeeze(sum(sum(base.lostUnits, 1), 2))';          % 1 x nCategories
lostRev   = lostUnits .* P.price / nRuns;                      % INR per quarter
[~, topCat] = max(lostRev);

H = {};
H{end+1} = sprintf('Weekend footfall is %.0f%% higher than on weekdays.', 100*lift);
H{end+1} = sprintf('Baseline: queues drive away %.0f customers per quarter (%.1f%% of arrivals).', ...
    R.walkouts(1), 100*(1 - R.serviceLevel(1)));
H{end+1} = sprintf('Baseline: empty shelves cost INR %.0fk of sales per quarter, %.0f%% of it in %s.', ...
    R.lostSales(1)/1e3, 100*lostRev(topCat)/sum(lostRev), P.cat{topCat});
H{end+1} = sprintf('Best alternative: %s, +INR %.0fk per quarter (5th-95th percentile: %+.0fk to %+.0fk), beating the baseline in %.0f%% of runs.', ...
    R.name{best}, R.uplift(best)/1e3, R.upliftP5(best)/1e3, R.upliftP95(best)/1e3, 100*R.probBeat(best));
for k = 2:numel(S)
    if R.uplift(k) < 0
        H{end+1} = sprintf('%s loses INR %.0fk per quarter on its own.', R.name{k}, -R.uplift(k)/1e3); %#ok<SAGROW>
    end
end
if numel(S) == 5
    H{end+1} = sprintf('The three levers alone add up to %+.0fk, but together they deliver %+.0fk.', ...
        sum(R.uplift(2:4))/1e3, R.uplift(5)/1e3);
end

fid = fopen(fullfile(resDir, 'headlines.txt'), 'w');
fprintf(fid, '%s\n', H{:});
fclose(fid);
fprintf('\n');
fprintf('- %s\n', H{:});

%% Figures 
if exist('OCTAVE_VERSION', 'builtin')
    fprintf('\nOctave detected: simulation done. The dashboard and GIF need MATLAB.\n');
    return
end
C = setTheme();
makeDashboard(results, R, P, C, best, fullfile(resDir, 'dashboard.png'));
makeGif(results{1}, results{best}, P, C, fullfile(resDir, 'quarter_in_motion.gif'));

%% 3D profit landscape 
fprintf('\nBuilding the profit landscape...\n');
G = sweepProfit(P, 150, seed);
makeSurface(G, C, fullfile(resDir, 'profit_landscape.png'), fullfile(resDir, 'profit_landscape.gif'));
fprintf('Sweet spot: %.0f%% weekend snack promo with reorder points x%.1f -> INR %.0fk per quarter.\n', ...
    100*G.bestDiscount, G.bestReorderMult, G.best);

fprintf('\nSaved dashboard.png, quarter_in_motion.gif, profit_landscape.png/.gif, summary and headlines to:\n  %s\n', resDir);
