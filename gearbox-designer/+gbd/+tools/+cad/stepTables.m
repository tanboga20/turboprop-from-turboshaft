function [T, C] = stepTables(s)
%STEPTABLES The steps of the ladder and the checks of their parts as tables.
%   [T, C] = gbd.tools.cad.stepTables(s): s the steps of gbd.calc.housingfea.ladder, one or more. T has one row
%   for each step, C one row for each check of a step, with the number of its step. The CAD page saves both
%   with the project (gbd.tools.cad.sizedDesign).

s = s(:);
why = arrayfun(@(x) {strjoin(x.why, ' ')}, s);
T = table([s.step].', {s.coupling}.', {s.mount}.', [s.SH].', [s.SF].', [s.um].', double([s.teeth].'), ...
    double([s.parts].'), double([s.ok].'), double([s.exact].'), [s.kg].', why, [s.width].', [s.share].', ...
    'VariableNames', {'step', 'coupling', 'mount', 'SH', 'SF', 'crown_um', 'teeth', 'parts', 'ok', 'exact', 'kg', 'why', 'width', 'share'});
c = [s.checks];
n = arrayfun(@(x) numel(x.checks), s);
C = table(repelem([s.step].', n, 1), {c.id}.', [c.value].', [c.limit].', {c.unit}.', [c.D].', double([c.ok].'), ...
    'VariableNames', {'step', 'id', 'value', 'limit', 'unit', 'D', 'ok'});
end
