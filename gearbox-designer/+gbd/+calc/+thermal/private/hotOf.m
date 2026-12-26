function T = hotOf(M, A, k)
%HOTOF The highest temperature of the rings and rollers of bearing k.
%   T = hotOf(M, A, k) for the calculation A (analyse) of the temperature page: with the middle and
%   with the worst coefficients [°C].

b = M.bearings(k);
own = [b.ni, b.nw, b.no];
T = max(A.top(own(strcmp(M.group(own), 'bearing')), :), [], 1);
end
