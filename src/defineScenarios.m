function S = defineScenarios(P)
%DEFINESCENARIOS  The what-if decisions the store manager is weighing.
%   The first scenario must stay the baseline: every comparison is made
%   against it. Add your own with one more makeScenario line.

nH   = numel(P.hours);
peak = false(1, nH);
peak([3 4 8 9 10]) = true;                 % 12-14h and 17-20h
rush = P.staffBase + peak;                 % one extra person during the rushes

c = {};
c{end+1} = makeScenario(P, 'Baseline');
c{end+1} = makeScenario(P, 'Rush-hour staffing', 'staffByHour', rush);
c{end+1} = makeScenario(P, 'Weekend snack promo', 'discount', [0 0.15 0], 'discountDays', 'weekend');
c{end+1} = makeScenario(P, 'Smarter reordering', 'reorderMult', 1.4, 'orderQtyMult', 1.2);
c{end+1} = makeScenario(P, 'All three combined', 'staffByHour', rush, ...
                        'discount', [0 0.15 0], 'discountDays', 'weekend', ...
                        'reorderMult', 1.4, 'orderQtyMult', 1.2);
S = [c{:}];
end
