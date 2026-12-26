function [t, fromException] = tolerance(D, n, useExceptions)
%TOLERANCE The ISO 286 standard tolerance of grade n at a basic size, and its origin.
%   [t, fromException] = tolerance(D, n, useExceptions) is the standard tolerance t [µm]
%   of grade ITn, n 1 to 18, at the basic size D [mm], 0 < D <= 3150 (gbd.std.iso286.it
%   checks them), and fromException whether the value came from the exceptions file
%   (for IT11 and above, also through the grade it is ten times). With useExceptions
%   false the file is not read. The relations and rounding are those gbd.std.iso286.it
%   documents.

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
