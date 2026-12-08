function [t, fromException] = it(D, grade, varargin)
%IT The ISO 286 standard tolerance of a grade at a basic size.
%   t = gbd.std.iso286.it(D, grade) is the standard tolerance [µm] of grade 'IT1' to
%   'IT18' at the basic size D [mm], 0 < D <= 3150. D is taken in its basic size step of
%   ISO 286-1 (the main steps): a step holds its upper end and not its lower one, so
%   D = 50 is in the step 30-50 mm.
%   t = gbd.std.iso286.it(D, grade, 'exceptions', false) gives the relation alone,
%   without the exceptions file (the local comparison with the tables uses it).
%   [t, fromException] = gbd.std.iso286.it(...) also says whether the value came from
%   the exceptions file (for IT11 and above, also through the grade it is ten times).
%
%   A cell of the exceptions file (data/std/iso286_exceptions.csv: the cells of
%   ISO 286-1:2010, Table 1 the relations miss) is taken as it is; otherwise the value
%   is that of the relations and rounding rules of BS EN 20286-1:1993 (ISO 286-1:1988),
%   Annex A:
%     D        the geometric mean of the step, sqrt(D1 D2); for the first step (up to
%              3 mm) sqrt(1 x 3) (A.2, PDF s. 32; the steps of Table 4, PDF s. 33)
%     i        0.45 D^(1/3) + 0.001 D up to 500 mm (A.3.2.2, PDF s. 34)
%     I        0.004 D + 2.1 above 500 mm (A.3.3, PDF s. 35)
%     IT5-IT10 7, 10, 16, 25, 40, 64 times i (Table 7, PDF s. 35); above 500 mm IT1 to
%              IT10 are 2, 2.7, 3.7, 5, 7, 10, 16, 25, 40, 64 times I
%     IT1      0.8 + 0.020 D up to 500 mm (Table 6, PDF s. 34)
%     IT2-IT4  the geometric progression between IT1 and IT5 (A.3.2.1, PDF s. 34):
%              IT1 (IT5/IT1)^((n-1)/4) with the values of the relations of IT1 and IT5
%     IT11 and above   ten times the grade five below (A.3.2.2, PDF s. 35; ISO
%              286-1:2010, 4.1.2.3, Note 2), with that grade's value as this function
%              gives it (an exception included), so that they need no rounding (A.3.4)
%   Values up to IT10 are rounded by Table 8 (A.3.4, PDF s. 35-36).
%   Errors gbd:iso286:range: D not a real number in (0, 3150], grade not 'IT1' to
%   'IT18', or an option other than 'exceptions' with a logical value.

useExceptions = exceptionsOption(varargin);
n = [];
if (ischar(grade) && isrow(grade)) || (isstring(grade) && isscalar(grade))
    tok = regexp(char(grade), '^IT([1-9][0-9]?)$', 'tokens', 'once');
    if ~isempty(tok)
        n = str2double(tok{1});
    end
end
if isempty(n) || n > 18
    error('gbd:iso286:range', 'The grade must be ''IT1'' to ''IT18''.');
end
if ~(isnumeric(D) && isscalar(D) && isreal(D) && D > 0 && D <= 3150)
    error('gbd:iso286:range', 'The basic size must be above 0 and at most 3150 mm.');
end
[t, fromException] = tolerance(double(D), n, useExceptions);
end

function [t, fromException] = tolerance(D, n, useExceptions)
% The standard tolerance of grade n at D: the exceptions file, then the relations.
fromException = false;
if useExceptions
    [t, fromException] = exceptions('it', '', n, D);
    if fromException
        return
    end
end
if n >= 11
    [t, fromException] = tolerance(D, n - 5, useExceptions);
    t = 10 * t;
    return
end
steps = [0 3 6 10 18 30 50 80 120 180 250 315 400 500 630 800 1000 1250 1600 2000 2500 3150];
k = find(D <= steps, 1);
if k == 2
    Dm = sqrt(1 * 3);
else
    Dm = sqrt(steps(k - 1) * steps(k));
end
if D <= 500
    if n >= 5
        times = [7 10 16 25 40 64];
        t = roundIso(times(n - 4) * (0.45 * Dm^(1 / 3) + 0.001 * Dm), 'it', D);
    elseif n == 1
        t = roundIso(0.8 + 0.020 * Dm, 'it', D);
    else
        it1 = tolerance(D, 1, false);
        it5 = tolerance(D, 5, false);
        t = roundIso(it1 * (it5 / it1)^((n - 1) / 4), 'it', D);
    end
else
    times = [2 2.7 3.7 5 7 10 16 25 40 64];
    t = roundIso(times(n) * (0.004 * Dm + 2.1), 'it', D);
end
end

function useExceptions = exceptionsOption(opts)
% The option 'exceptions' (true by default).
useExceptions = true;
if isempty(opts)
    return
end
if numel(opts) ~= 2 || ~(ischar(opts{1}) || isstring(opts{1})) || ~strcmp(opts{1}, 'exceptions') ...
        || ~((islogical(opts{2}) || isnumeric(opts{2})) && isscalar(opts{2}) && any(opts{2} == [0 1]))
    error('gbd:iso286:range', 'The only option is ''exceptions'' with true or false.');
end
useExceptions = logical(opts{2});
end
