function R = summarizeResults(results, outPrefix)
%SUMMARIZERESULTS  Compare every scenario with the baseline (results{1}).
%   R = summarizeResults(results) returns a struct of column vectors.
%   R = summarizeResults(results, prefix) also writes prefix.csv and prefix.md.
%
%   "uplift" is the paired difference against the baseline run that used the
%   same random draws, so it isolates the effect of the decision.

n    = numel(results);
base = results{1};
nD   = size(base.profit, 2);

R.name = cell(n, 1);
numeric = {'meanProfit','p5','p95','uplift','upliftP5','upliftP95','probBeat', ...
           'fillRate','serviceLevel','lostSales','walkouts','revenue'};
for f = 1:numel(numeric), R.(numeric{f}) = zeros(n, 1); end

for k = 1:n
    r  = results{k};
    tp = r.totalProfit;
    d  = tp - base.totalProfit;
    q  = pct(tp, [5 95]);
    dq = pct(d,  [5 95]);

    R.name{k}         = r.name;
    R.meanProfit(k)   = mean(tp);
    R.p5(k)           = q(1);
    R.p95(k)          = q(2);
    R.uplift(k)       = mean(d);
    R.upliftP5(k)     = dq(1);
    R.upliftP95(k)    = dq(2);
    R.probBeat(k)     = mean(d > 0);
    R.fillRate(k)     = mean(r.fillRate);
    R.serviceLevel(k) = mean(r.serviceLevel);
    R.lostSales(k)    = mean(sum(r.lostRevenue, 2));   % INR of demand lost to stock-outs
    R.walkouts(k)     = mean(sum(r.balked, 2));        % customers lost to queues
    R.revenue(k)      = mean(sum(r.revenue, 2));
end

if nargin < 2 || isempty(outPrefix), return; end

% --- CSV ----------------------------------------------------------------------
fid = fopen([outPrefix '.csv'], 'w');
fprintf(fid, ['scenario,mean_profit_inr,p5_inr,p95_inr,uplift_inr,uplift_p5_inr,' ...
              'uplift_p95_inr,prob_beats_baseline,fill_rate,service_level,' ...
              'lost_sales_inr,walkouts\n']);
for k = 1:n
    fprintf(fid, '%s,%.0f,%.0f,%.0f,%.0f,%.0f,%.0f,%.3f,%.4f,%.4f,%.0f,%.0f\n', ...
        R.name{k}, R.meanProfit(k), R.p5(k), R.p95(k), R.uplift(k), R.upliftP5(k), ...
        R.upliftP95(k), R.probBeat(k), R.fillRate(k), R.serviceLevel(k), ...
        R.lostSales(k), R.walkouts(k));
end
fclose(fid);

% --- Markdown table (paste straight into the README) ---------------------------------
fid = fopen([outPrefix '.md'], 'w');
fprintf(fid, '| Scenario | Mean %d-day profit (INR k) | Uplift vs baseline (INR k, 5-95%% range) | Beats baseline | Product fill rate | Customers served |\n', nD);
fprintf(fid, '|---|---:|---:|---:|---:|---:|\n');
for k = 1:n
    if k == 1
        upl = '-';  beat = '-';
    else
        r0   = @(x) round(x / 1e3) + 0;            % "+ 0" turns -0 into 0
        upl  = sprintf('%+d (%+d to %+d)', r0(R.uplift(k)), r0(R.upliftP5(k)), r0(R.upliftP95(k)));
        beat = sprintf('%.0f%% of runs', 100 * R.probBeat(k));
    end
    fprintf(fid, '| %s | %.0f | %s | %s | %.1f%% | %.1f%% |\n', ...
        R.name{k}, R.meanProfit(k)/1e3, upl, beat, 100*R.fillRate(k), 100*R.serviceLevel(k));
end
fclose(fid);
end
