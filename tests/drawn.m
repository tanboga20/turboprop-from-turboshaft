function ax = drawn(res)
%DRAWN The selected design of a run, drawn into the axes of a hidden figure.
%   ax = drawn(res) draws res.R.best with the draw of its architecture, the entry of
%   res.arch in the catalog of the run (res.catalog), into the axes of a new invisible
%   figure and returns the axes. The caller closes the figure, as a test does with
%   tc.addTeardown(@close, ancestor(ax, 'figure')).
%
%   Shared helper of the tests (not a test itself).

a = res.catalog(strcmp({res.catalog.code}, res.arch));
assert(isscalar(a), 'drawn: the catalog of the run holds no architecture %s', res.arch);
fig = figure('Visible', 'off');
ax = axes(fig);
a.draw(ax, res.R.best);
end
