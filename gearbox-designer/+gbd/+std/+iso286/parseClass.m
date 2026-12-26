function c = parseClass(cls)
%PARSECLASS The letter and grade of an ISO 286 tolerance class.
%   c = gbd.std.iso286.parseClass(cls) reads a tolerance class written as its
%   fundamental deviation letter(s) followed by its standard tolerance grade, such as
%   'H7', 'js6' or 'ZC10' (ISO 286-1:2010, 4.2.1). c has the fields
%     letter   the letters as written: A, B, C, CD, D, E, EF, F, FG, G, H, J, JS, K, M,
%              N, P, R, S, T, U, V, X, Y, Z, ZA, ZB, ZC for a hole, the same in lower case
%              for a shaft
%     grade    the grade, 1 to 18 (the grades IT01 and IT0 are outside this module)
%     isHole   true for upper-case letters (a hole), false for lower case (a shaft)
%   Error gbd:iso286:class for any other text, a mixed-case letter, a grade outside 1-18
%   or written with a leading zero, and for input that is not text.

letters = {'A', 'B', 'C', 'CD', 'D', 'E', 'EF', 'F', 'FG', 'G', 'H', 'J', 'JS', 'K', 'M', ...
    'N', 'P', 'R', 'S', 'T', 'U', 'V', 'X', 'Y', 'Z', 'ZA', 'ZB', 'ZC'};
if isstring(cls) && isscalar(cls)
    cls = char(cls);
end
tok = {};
if ischar(cls) && (isrow(cls) || isempty(cls))
    tok = regexp(cls, '^([A-Za-z]{1,2})([1-9][0-9]?)$', 'tokens', 'once');
end
if isempty(tok)
    fail(cls);
end
letter = tok{1};
grade = str2double(tok{2});
isHole = all(isstrprop(letter, 'upper'));
if ~(isHole || all(isstrprop(letter, 'lower'))) || ~any(strcmpi(letter, letters)) || grade > 18
    fail(cls);
end
c = struct('letter', letter, 'grade', grade, 'isHole', isHole);
end

function fail(cls)
if ischar(cls) || (isstring(cls) && isscalar(cls))
    shown = ['''' char(cls) ''''];
else
    shown = ['a ' class(cls)];
end
error('gbd:iso286:class', ['%s is no ISO 286 tolerance class: a fundamental deviation letter ' ...
    '(A to ZC for a hole, a to zc for a shaft) followed by a grade from 1 to 18, such as H7.'], shown);
end
