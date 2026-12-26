function S = archCase(arch, n_out, n_prop, varargin)
%ARCHCASE A design case of the study forced to one architecture, as gbd.run takes it.
%   S = archCase(arch, n_out, n_prop) enters into the study registry (studyRegistry) the
%   architecture arch (a forced run), the propeller axis the catalog gives that
%   architecture (gbd.arch.catalog) and the speeds n_out_rpm = n_out and
%   n_prop_rpm = n_prop, and returns toStruct(): the derived values come with it, current,
%   and gbd.run ignores and computes them again.
%   S = archCase(arch, n_out, n_prop, id, value, ...) enters the name-value pairs after
%   these, in turn.
%   The 1P moment of the case (M_1P_Nm) is that of the study times its propeller torque over
%   the study's, unless the pairs give it: a load of the case's own, as the app itself
%   scales nothing.
%   The case keeps the study's propeller, so its propeller speed stays at 1703.5 rpm or
%   below (the tip Mach limit), unless the pairs change the propeller or the cruise.
%
%   Shared helper of the tests (not a test itself).

C = gbd.arch.catalog();
a = C(strcmp({C.code}, arch));
assert(isscalar(a), 'archCase: the catalog holds no architecture %s', arch);
reg = studyRegistry();
reg.set('architecture', arch);
reg.set('axis_layout', a.axis);
reg.set('n_out_rpm', n_out);
reg.set('n_prop_rpm', n_prop);
for k = 1:2:numel(varargin)
    reg.set(varargin{k}, varargin{k + 1});
end
if ~any(strcmp(varargin(1:2:end), 'M_1P_Nm'))
    base = exampleInputs();
    P = reg.value('T_design_Nm') * (reg.value('n_out_rpm') * 2 * pi / 60);
    reg.set('M_1P_Nm', base.M_1P * (P / (reg.value('n_prop_rpm') * 2 * pi / 60) / base.T_prop));
end
S = reg.toStruct();
end
