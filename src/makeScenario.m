function s = makeScenario(P, name, varargin)
%MAKESCENARIO  Build a what-if scenario with sensible defaults.
%   s = makeScenario(P, 'My idea', 'discount', [0 0.10 0], 'discountDays', 'all')
%
%   Options (name/value pairs):
%     staffByHour   1 x nHours  people on duty in each opening hour
%     discount      1 x nCats   fraction off per category (0.15 = 15% off)
%     discountDays  'none' | 'weekend' | 'all'
%     reorderMult   scalar      multiplies every reorder point
%     orderQtyMult  scalar      multiplies every order quantity

s.name         = name;
s.staffByHour  = P.staffBase;
s.discount     = zeros(1, numel(P.cat));
s.discountDays = 'none';
s.reorderMult  = 1;
s.orderQtyMult = 1;
for i = 1:2:numel(varargin)
    s.(varargin{i}) = varargin{i+1};
end
end
