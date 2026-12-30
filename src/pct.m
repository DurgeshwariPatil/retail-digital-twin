function q = pct(x, p)
%PCT  Percentiles of a vector without the Statistics Toolbox.
%   q = pct(x, [5 50 95]) returns a column vector; p is in percent (0-100).
%   Linear interpolation between order statistics.

x   = sort(x(:));
n   = numel(x);
pos = 1 + (n - 1) * p(:) / 100;
lo  = floor(pos);
hi  = ceil(pos);
w   = pos - lo;
q   = x(lo) .* (1 - w) + x(hi) .* w;
end
