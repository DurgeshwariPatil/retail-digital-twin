function k = poissonDraw(lambda)
%POISSONDRAW  Vectorised Poisson random numbers using base MATLAB only.
%   k = poissonDraw(lambda) returns an array the same size as lambda.
%
%   Inverse-transform sampling: no Statistics Toolbox needed, and exactly
%   one rand() per element, which keeps the random stream aligned across
%   scenarios (common random numbers).

u = rand(size(lambda));
k = zeros(size(lambda));
p = exp(-lambda);                 % P(K = 0)
s = p;                            % running CDF
for it = 1:400
    active = u > s;
    if ~any(active(:)), break; end
    k(active) = k(active) + 1;
    p(active) = p(active) .* lambda(active) ./ k(active);
    s(active) = s(active) + p(active);
end
end
