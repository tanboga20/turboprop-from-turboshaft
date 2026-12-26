function y = roundIso(x, rule, D)
%ROUNDISO A calculated value of ISO 286 rounded by the rules of the standard.
%   y = roundIso(x, rule, D) rounds x [µm], calculated for the basic size D [mm], to a
%   multiple of the step its rule gives for its magnitude, half up:
%     'it'   a standard tolerance up to IT11, BS EN 20286-1:1993 (ISO 286-1:1988),
%            A.3.4 and Table 8, PDF s. 35-36; the step depends on whether D is up to
%            500 mm or above
%     'ag'   a fundamental deviation a to g (A to G), Table 10, PDF s. 39
%     'kz'   a fundamental deviation k to zc (K to ZC), Table 10, PDF s. 39
%   Table 10 starts above 5 µm; a smaller value is rounded to 1 µm, an assumption of
%   this module (the values that small are those of the tables, which the local
%   comparison with ISO 286-1:2010 checks).

if strcmp(rule, 'it')
    top = [60 100 200 500 1000 2000 5000 10000 20000 50000];
    if D <= 500
        q = [1 1 5 10 NaN NaN NaN NaN NaN NaN];
    else
        q = [1 2 5 10 20 50 100 200 500 1000];
    end
else
    top = [5 45 60 100 200 300 500 560 600 800 1000 2000 5000];
    if strcmp(rule, 'ag')
        q = [1 1 2 5 5 10 10 10 20 20 20 50 NaN];
    else
        q = [1 1 1 1 2 2 5 5 5 10 20 50 100];
    end
end
k = find(x <= top, 1);
step = NaN;
if ~isempty(k)
    step = q(k);
end
y = step * floor(x / step + 0.5);
end
