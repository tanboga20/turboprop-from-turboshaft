function S = archCase(arch, n_out, n_prop, varargin)
%ARCHCASE A design case of the study forced to one architecture, as gbd.run takes it.
%   S = archCase(arch, n_out, n_prop) enters into the study registry (studyRegistry) the
%   architecture arch (a forced run), the propeller axis the catalog gives that
%   architecture (gbd.arch.catalog), a mass limit m_max_kg of 1000 kg (the test checks
%   the architecture, not the 100 kg of SYS-06) and the speeds n_out_rpm = n_out and
%   n_prop_rpm = n_prop, and returns toStruct(): the derived values come with it, current,
%   and gbd.run ignores and computes them again.
%   S = archCase(arch, n_out, n_prop, id, value, ...) enters the name-value pairs after
%   these, in turn.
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
reg.set('m_max_kg', 1000);
reg.set('n_out_rpm', n_out);
reg.set('n_prop_rpm', n_prop);
for k = 1:2:numel(varargin)
    reg.set(varargin{k}, varargin{k + 1});
end
S = reg.toStruct();
end
