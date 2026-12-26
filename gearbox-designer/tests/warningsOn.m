function w = warningsOn(out, field)
%WARNINGSON The warnings of a calculator output on one input field.
%   w = warningsOn(out, field) are the warnings of out.warnings whose field is field
%   (empty when there is none).
%
%   Shared helper of the tests (not a test itself).

w = out.warnings(strcmp({out.warnings.field}, field));
end
