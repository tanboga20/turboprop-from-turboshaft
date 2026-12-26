function B = bearings(res, own)
%BEARINGS The bearing of every main position: the user's own, else the lightest that fits.
%   B = gbd.maint.bearings(res)
%   B = gbd.maint.bearings(res, own)
%
%   res   a gbd.run result; own the bearings the user has chosen (gbd.cad.bearingSelections)
%   B is a struct array with position, designation, d, D, B [mm], catalog_ref and own, true
%   for a bearing of the user. Where the user chose none, the bearing calculator
%   (gbd.calc.bearing.compute) selects one with the duty of the design and its default
%   inputs. A position for which no catalogue bearing fits has no element, and so has every
%   position without a design. The oil, its cleanliness and the largest outer diameter are
%   those defaults, so the user's own calculation may find another bearing.
%   The selection takes a second or two; the last design's is kept.

persistent key kept
if nargin < 2
    own = [];
end
B = struct('position', {}, 'designation', {}, 'd', {}, 'D', {}, 'B', {}, 'catalog_ref', {}, 'own', {});
sets = gbd.calc.bearing.designSets(res);
if ~isempty(sets)
    now = jsonencode({sets.values});
    if ~isequal(now, key)
        kept = picks(res, sets, B);
        key = now;
    end
    B = kept;
end
for b = reshape(own, 1, [])
    % a name for both rollers of a shaft stands for each of them, and the other way round
    same = strcmp({B.position}, b.position) | startsWith({B.position}, [char(b.position) '_']);
    B(same) = [];
    b.own = true;
    B(end + 1) = orderfields(b, fieldnames(B)); %#ok<AGROW>
end
end

function B = picks(res, sets, B)
S = gbd.calc.bearing.spec();
full = cell2struct({S.inputs.default}, {S.inputs.id}, 2);
for s = sets
    in = full;
    for f = reshape(fieldnames(s.values), 1, [])
        in.(f{1}) = s.values.(f{1});
    end
    in.brg_mode = 'select';
    for b = gbd.cad.bearingSelections(in, gbd.calc.bearing.compute(in, 'bore'), res)
        if ~isempty(b.position) && ~any(strcmp({B.position}, b.position))
            b.own = false;
            B(end + 1) = b; %#ok<AGROW>
        end
    end
end
end
