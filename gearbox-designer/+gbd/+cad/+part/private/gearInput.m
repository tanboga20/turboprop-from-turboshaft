function [G, g] = gearInput(G, internal)
%GEARINPUT The data of a gear with its defaults, and its radii.
%   [G, g] = gearInput(G, internal): G as gbd.cad.part.gear takes it, returned with every
%   field; g the gbd.cad.gearData output, with the tip diameter G.da when the design gives
%   one. A spur gear has the hand 'none'.
%   Error gbd:cad:gear for a missing or bad value.

default = struct('beta', 0, 'hand', 'none', 'x', 0, 'mate', '', 'da', []);
for f = fieldnames(default)'
    if ~isfield(G, f{1}) || isempty(G.(f{1}))
        G.(f{1}) = default.(f{1});
    end
end
for f = {'z', 'mn', 'alpha_n', 'b'}
    if ~isfield(G, f{1}) || ~(isscalar(G.(f{1})) && isfinite(G.(f{1})) && G.(f{1}) > 0)
        error('gbd:cad:gear', 'A gear needs a value above zero for %s.', f{1});
    end
end
if G.beta == 0
    G.hand = 'none';
elseif ~(G.beta > 0 && any(strcmp(G.hand, {'right', 'left'})))
    error('gbd:cad:gear', ...
        'A helical gear takes its helix angle without a sign and its hand, ''right'' or ''left''.');
end
g = gbd.cad.gearData(G.z, G.mn, G.beta, G.alpha_n, G.x, internal, G.da);
if (g.ra - g.rf) * (1 - 2 * internal) <= 0
    error('gbd:cad:gear', 'The tip circle (%.4g mm) leaves no tooth over the root circle (%.4g mm).', ...
        2 * g.ra, 2 * g.rf);
end
end
