function [upper, lower, info] = limits(D, cls, varargin)
%LIMITS The limit deviations of an ISO 286 tolerance class at a basic size.
%   [upper, lower] = gbd.std.iso286.limits(D, cls) are the upper and lower limit
%   deviations [µm] of the tolerance class cls (such as 'H7', 'js6' or 'u6';
%   gbd.std.iso286.parseClass) at the basic size D [mm], 0 < D <= 500: ES and EI for a
%   hole, es and ei for a shaft. D is taken in its size step, which holds its upper end
%   and not its lower one.
%   [upper, lower, info] = gbd.std.iso286.limits(D, cls) also gives info with the fields
%     isHole, letter, grade   the class (parseClass)
%     IT              the standard tolerance of its grade [µm] (gbd.std.iso286.it)
%     fd              its fundamental deviation [µm]; for JS and js the upper deviation
%     delta           the Δ added to the deviation of a hole [µm], 0 when none is
%     fromException   true when the fundamental deviation or a standard tolerance it
%                     uses came from the exceptions file
%   [...] = gbd.std.iso286.limits(D, cls, 'exceptions', false) uses the relations alone.
%
%   The fundamental deviation is the cell of the exceptions file of the class, or else
%   that of the relations (see private/fundamental.m); the other limit follows from it
%   by the standard tolerance of the grade (ISO 286-1:2010, 4.3.2.4, Figures 8 and 9):
%   upper = fd + IT for shafts j to zc and holes A to H, lower = fd - IT for shafts a to h
%   and holes J to ZC. JS and js are +-IT/2 (BS EN 20286-1:1993 (ISO 286-1:1988), 9.3,
%   PDF s. 25), not rounded.
%   Errors: gbd:iso286:class (cls no tolerance class), gbd:iso286:range (D not a real
%   number in (0, 500] or a bad option), gbd:iso286:notComputed (a class and size the
%   standard does not define, or a j and J the tables do not list).

c = gbd.std.iso286.parseClass(cls);
if ~(isnumeric(D) && isscalar(D) && isreal(D) && D > 0 && D <= 500)
    error('gbd:iso286:range', 'The basic size of a tolerance class must be above 0 and at most 500 mm.');
end
D = double(D);
[IT, itException] = gbd.std.iso286.it(D, sprintf('IT%d', c.grade), varargin{:});
useExceptions = isempty(varargin) || logical(varargin{2});
if strcmpi(c.letter, 'js')
    fd = IT / 2;
    delta = 0;
    fdException = false;
    upper = IT / 2;
    lower = -IT / 2;
else
    [fd, delta, fdException] = fundamental(c.letter, c.grade, D, useExceptions);
    below = any(strcmpi(c.letter, {'a', 'b', 'c', 'cd', 'd', 'e', 'ef', 'f', 'fg', 'g', 'h'}));
    if below ~= c.isHole       % shafts a to h and holes J to ZC: fd is the upper limit
        upper = fd;
        lower = fd - IT;
    else
        lower = fd;
        upper = fd + IT;
    end
end
info = struct('isHole', c.isHole, 'letter', c.letter, 'grade', c.grade, 'IT', IT, 'fd', fd, ...
    'delta', delta, 'fromException', itException || fdException);
end
