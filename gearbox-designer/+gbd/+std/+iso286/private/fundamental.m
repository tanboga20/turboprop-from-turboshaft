function [fd, delta, fromException] = fundamental(letter, grade, D, useExceptions)
%FUNDAMENTAL The fundamental deviation of an ISO 286 tolerance class.
%   [fd, delta, fromException] = fundamental(letter, grade, D, useExceptions) is the
%   fundamental deviation fd [µm, signed] of the letter (upper case a hole, lower case a
%   shaft; not JS or js) in grade at the basic size D [mm], 0 < D <= 500: es for shafts
%   a to h, ei for j to zc, EI for holes A to H, ES for J to ZC. delta is the Δ added to
%   a hole deviation (0 when none is) and fromException whether a value of the
%   exceptions file went into fd. With useExceptions false the file is not read.
%
%   Sources. The relations of the shafts are those of BS EN 20286-1:1993
%   (ISO 286-1:1988), Table 9, PDF s. 38, rounded by Table 10, PDF s. 39 (roundIso), with
%   D the geometric mean of the size step (A.2, PDF s. 32): the main steps, the
%   intermediate steps of Table 4 (PDF s. 33) for a, b, c and r to zc. Where a relation
%   gives a range (p: IT7 + 0 to 5; s up to 50 mm: IT8 + 1 to 4) its lower end is taken.
%   cd, ef and fg, which Table 9 gives up to 10 mm, are computed up to 50 mm, as far as
%   the tables of ISO 286-1:2010 list them. The holes follow from the shafts
%   (A.4.2, PDF s. 36-37; ISO 286-1:2010, 4.3.2.5): EI = -es for A to H, ES = -ei for K to
%   ZC, and ES = -ei + Δ, Δ = IT_n - IT_(n-1), for K, M and N up to IT8 and P to ZC up to
%   IT7 above 3 mm (A.4.2 b); K above IT8 has a deviation of 0 up to 3 mm (Table 9,
%   footnote e), N above IT8 above 3 mm too (A.4.2 a). j and J are given only in the
%   tables (Table 9, footnote b): their deviations come from the exceptions file alone.
%   Which values enter: the relations of Table 9 take the values of the relations of
%   their inputs (the IT terms, and the deviations whose geometric mean gives cd, ef, fg
%   and r); the rules that derive one value from another take the values as they stand,
%   an exception included (a hole from its shaft, Δ from the two standard tolerances).
%   A cell of the exceptions file, for the class itself, is taken as it is.
%   Error gbd:iso286:notComputed for a class and size the standard does not define:
%     - a, b, A, B up to 1 mm and N above IT8 up to 1 mm (BS EN 20286-1:1993, B.2, PDF
%       s. 39; ISO 286-1:2010, Tables 2 to 5, footnotes);
%     - K above IT8 above 3 mm (B.2, PDF s. 39, which narrows the 0 of Table 9,
%       footnote e, to 3 mm; ISO 286-2:2010, Table 8, footnote b);
%     - t, T up to 24 mm, v, V up to 14 mm and y, Y up to 18 mm (Table 9; B.2);
%     - cd, ef, fg, CD, EF, FG above 50 mm (not in the tables of ISO 286-1:2010);
%     - j and J in a grade or size the tables do not list (J9 and above are not passed
%       here: gbd.std.iso286.limits gives them as JS);
%     - holes K, M, N and P to ZC of grades 1 and 2 above 3 mm: their deviation needs Δ,
%       which the standard gives from IT3 to IT8 only (Table 3, footnote c, PDF s. 29,
%       and its Δ columns, PDF s. 30; ISO 286-1:2010, Table 3).

D = double(D);
hole = strcmp(letter, upper(letter));
l = lower(letter);
if (any(strcmp(l, {'a', 'b'})) && D <= 1) || (strcmp(letter, 'N') && grade > 8 && D <= 1) ...
        || (strcmp(l, 't') && D <= 24) || (strcmp(l, 'v') && D <= 14) || (strcmp(l, 'y') && D <= 18) ...
        || (any(strcmp(l, {'cd', 'ef', 'fg'})) && D > 50) || (strcmp(letter, 'K') && grade > 8 && D > 3)
    notComputed(letter, grade, D, 'the standard does not define it at this size');
end
delta = 0;
if useExceptions
    [fd, fromException] = exceptions('fd', letter, grade, D);
    if fromException
        return
    end
end
if strcmp(l, 'j')
    notComputed(letter, grade, D, 'the tables of ISO 286 do not list it');
end
if ~hole
    [fd, fromException] = shaft(letter, grade, D, useExceptions);
    return
end
if any(strcmp(l, {'a', 'b', 'c', 'cd', 'd', 'e', 'ef', 'f', 'fg', 'g', 'h'}))
    [es, fromException] = shaft(l, grade, D, useExceptions);
    fd = 0 - es;     % 0 - es keeps a zero deviation positive
    return
end
% K to ZC: ES = -ei, plus Δ in the finer grades above 3 mm
switch letter
    case 'K'
        if grade > 8                % up to 3 mm only (checked above)
            fd = 0;
            fromException = false;
            return
        end
        [ei, fromException] = shaft('k', 5, D, useExceptions);   % k of the grades IT4 to IT7
        special = true;
    case {'M', 'N'}
        if strcmp(letter, 'N') && grade > 8 && D > 3
            fd = 0;
            fromException = false;
            return
        end
        [ei, fromException] = shaft(l, grade, D, useExceptions);
        special = grade <= 8;
    otherwise
        [ei, fromException] = shaft(l, grade, D, useExceptions);
        special = grade <= 7;
end
fd = 0 - ei;
if special && D > 3
    if grade <= 2
        notComputed(letter, grade, D, 'the standard gives its Δ from IT3 only');
    end
    [itn, e1] = tolerance(D, grade, useExceptions);
    [itp, e2] = tolerance(D, grade - 1, useExceptions);
    delta = itn - itp;
    fd = fd + delta;
    fromException = fromException || e1 || e2;
end
end

function [x, fromException] = shaft(l, grade, D, useExceptions)
% The fundamental deviation of shaft letter l: the exceptions file, then the relation.
fromException = false;
if useExceptions
    [x, fromException] = exceptions('fd', l, grade, D);
    if fromException
        return
    end
end
if strcmp(l, 'j')
    notComputed(l, grade, D, 'the tables of ISO 286 do not list it');
end
x = relation(l, grade, D);
end

function x = relation(l, grade, D)
% The fundamental deviation of shaft letter l by the relations of Table 9 alone, every
% input also by its relation.
if any(strcmp(l, {'a', 'b', 'c', 'r', 's', 't', 'u', 'v', 'x', 'y', 'z', 'za', 'zb', 'zc'}))
    steps = [0 3 6 10 14 18 24 30 40 50 65 80 100 120 140 160 180 200 225 250 280 315 355 400 450 500];
else
    steps = [0 3 6 10 18 30 50 80 120 180 250 315 400 500];
end
k = find(D <= steps, 1);
hi = steps(k);
if k == 2
    Dm = sqrt(1 * 3);
else
    Dm = sqrt(steps(k - 1) * hi);
end
IT = @(n) tolerance(D, n, false);
switch l
    case 'a'
        if hi <= 120
            x = -roundIso(265 + 1.3 * Dm, 'ag', D);
        else
            x = -roundIso(3.5 * Dm, 'ag', D);
        end
    case 'b'
        if hi <= 160
            x = -roundIso(140 + 0.85 * Dm, 'ag', D);
        else
            x = -roundIso(1.8 * Dm, 'ag', D);
        end
    case 'c'
        if hi <= 40
            x = -roundIso(52 * Dm^0.2, 'ag', D);
        else
            x = -roundIso(95 + 0.8 * Dm, 'ag', D);
        end
    case 'cd'
        x = -roundIso(sqrt(relation('c', grade, D) * relation('d', grade, D)), 'ag', D);
    case 'd'
        x = -roundIso(16 * Dm^0.44, 'ag', D);
    case 'e'
        x = -roundIso(11 * Dm^0.41, 'ag', D);
    case 'ef'
        x = -roundIso(sqrt(relation('e', grade, D) * relation('f', grade, D)), 'ag', D);
    case 'f'
        x = -roundIso(5.5 * Dm^0.41, 'ag', D);
    case 'fg'
        x = -roundIso(sqrt(relation('f', grade, D) * relation('g', grade, D)), 'ag', D);
    case 'g'
        x = -roundIso(2.5 * Dm^0.34, 'ag', D);
    case 'h'
        x = 0;
    case 'k'
        x = 0;
        if grade >= 4 && grade <= 7      % Table 9, footnote c
            x = roundIso(0.6 * Dm^(1 / 3), 'kz', D);
        end
    case 'm'
        x = IT(7) - IT(6);
    case 'n'
        x = roundIso(5 * Dm^0.34, 'kz', D);
    case 'p'
        x = IT(7);
    case 'r'
        x = roundIso(sqrt(relation('p', grade, D) * relation('s', grade, D)), 'kz', D);
    case 's'
        if hi <= 50
            x = IT(8) + 1;
        else
            x = roundIso(IT(7) + 0.4 * Dm, 'kz', D);
        end
    case 't'
        x = roundIso(IT(7) + 0.63 * Dm, 'kz', D);
    case 'u'
        x = roundIso(IT(7) + Dm, 'kz', D);
    case 'v'
        x = roundIso(IT(7) + 1.25 * Dm, 'kz', D);
    case 'x'
        x = roundIso(IT(7) + 1.6 * Dm, 'kz', D);
    case 'y'
        x = roundIso(IT(7) + 2 * Dm, 'kz', D);
    case 'z'
        x = roundIso(IT(7) + 2.5 * Dm, 'kz', D);
    case 'za'
        x = roundIso(IT(8) + 3.15 * Dm, 'kz', D);
    case 'zb'
        x = roundIso(IT(9) + 4 * Dm, 'kz', D);
    case 'zc'
        x = roundIso(IT(10) + 5 * Dm, 'kz', D);
end
end

function notComputed(letter, grade, D, why)
error('gbd:iso286:notComputed', 'ISO 286 class %s%d at %g mm is not computed: %s.', letter, grade, D, why);
end
