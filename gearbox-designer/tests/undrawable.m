function res = undrawable(res)
%UNDRAWABLE A result the app cannot show.
%   res = undrawable(res) is the run result res with no formula of its trace that can be
%   drawn (texImage raises gbd:report:tex), so the window fails in the trace, after the
%   other views took it.
%
%   Shared helper of the tests (not a test itself).

for k = 1:numel(res.trace)
    res.trace(k).formula_tex = '\notacommand{x}';
end
end
