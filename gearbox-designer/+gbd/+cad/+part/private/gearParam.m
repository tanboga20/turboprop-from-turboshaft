function p = gearParam(p, opts, name, value, unit, source)
%GEARPARAM One parameter of a part, with its source.
%   p = gearParam(p, opts, name, value, unit, source) adds a row to p.params. Its source is
%   opts.src.(name), the place of the design the caller names; else source, a rule of
%   gbd.cad.rule ('rule:hub_ratio'); else 'input:<name>', a value the caller gave alone.

if nargin < 6 || isempty(source)
    source = ['input:' name];
end
if isfield(opts, 'src') && isfield(opts.src, name)
    source = opts.src.(name);
end
p.params(end + 1) = struct('name', name, 'value', value, 'unit', unit, 'source', source);
end
