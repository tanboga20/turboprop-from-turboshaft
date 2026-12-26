function [s, why] = variant(t, T, n, in, v, n_lo)
%VARIANT One stage at a given module, face width and face load factor.
%   s = gbd.arch.stage.variant(t, T, n, in, v)
%   s = gbd.arch.stage.variant(t, T, n, in, v, n_lo)
%   [s, why] = gbd.arch.stage.variant(...)
%
%   t is the tooth set of the stage: of a planetary one a struct with zs, zp, zr, N and gap
%   (gbd.arch.stage.planetarySets), of a parallel one a struct with z1, z2, tooth ('helical'
%   or 'spur') and, where a gear has two mates, contacts (gbd.arch.stage.parallelSize; [1 1]
%   without it). T [N·m] and n [rpm] are the torque and speed of its pinion or sun, in the
%   sizing inputs, v the variant (mn, psi, KHb: gbd.arch.stage.only) and n_lo the
%   lowest speed of the sun, n by default (gbd.arch.stage.planetarySize).
%   s is what the search keeps of a stage that takes this module and width (the output of
%   size_stage1 or planet_stage, of gbd.arch.stage.plainPlanetarySize with plain
%   planet bearings), [] when the stage fails a criterion with them; why then says which
%   (gbd.arch.stage.parallelSize, planetarySize).
%   Up to MOST sizes are kept (gbd.calc.shared.known): settling a design tries other steels for its
%   shafts and other alloys for its housing, and a stage has nothing of them.

MOST = 20000;
if nargin < 6
    n_lo = n;
end
[in, number] = ofStage(in);
both = nargout > 1;
key = [{number, both, T, n, n_lo}, described(t), described(v)];
x = gbd.calc.shared.known('stage_variant', key, @() sized(t, T, n, gbd.arch.stage.only(in, v), n_lo, both), MOST);
[s, why] = x{:};
end

function x = sized(t, T, n, in, n_lo, both)
if isfield(t, 'zs')
    size1 = @() gbd.arch.stage.planetarySize(t, T, n, in, n_lo);
else
    contacts = [1 1];
    if isfield(t, 'contacts')
        contacts = t.contacts;
    end
    size1 = @() gbd.arch.stage.parallelSize(t.z1, t.z2, T, n, in, t.tooth, NaN, contacts);
end
x = cell(1, 2);
if both                                     % the reason takes time of its own
    [x{:}] = size1();
else
    x{1} = size1();
end
end

function [in, number] = ofStage(in)
% The sizing inputs without what the metals of the shafts and of the housing give (gbd.mat.put), so
% that a stage cannot read it, and a number that inputs with the same rest share.
OTHERS = {'mat', 'shaft_su', 'shaft_sy', 'shaft_E', 'shaft_rho', 'ka', 'rho_al', 'cast_sy', 'carrier_rho', 'carrier_plate'};
persistent last seen count
if isempty(last)
    [last, seen, count] = deal({struct(), struct(), 0}, cell(0, 2), 0);
end
if ~isequaln(in, last{1})
    rest = rmfield(in, intersect(OTHERS, fieldnames(in)));
    k = find(cellfun(@(s) isequaln(s, rest), seen(:, 1)), 1);
    if isempty(k)
        count = count + 1;
        seen = [{rest, count}; seen(1:min(end, 7), :)];
        k = 1;
    end
    last = {in, rest, seen{k, 2}};
end
[in, number] = last{2:3};
end

function key = described(x)
% The fields of a struct and their values, for a key.
if isstruct(x)
    key = [{char(strjoin(fieldnames(x), ' '))}, reshape(struct2cell(x), 1, [])];
else
    key = {x};
end
end
