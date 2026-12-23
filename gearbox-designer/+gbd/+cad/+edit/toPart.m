function [p, W] = toPart(E, part)
%TOPART The part of the part plan an edited list makes.
%   [p, W] = gbd.cad.edit.toPart(E, part): E a list of gbd.cad.edit.fromPart, part the
%   design's part it belongs to, which stays as it is. W are the warnings of
%   gbd.cad.edit.check. p is
%     []          when the list has an error: no such part can be made
%     part itself when the list is that of the design
%     else a part of gbd.cad.newPart with the body, features, surfaces, volume and mass of
%     the list and the names, places and numbers of part. A parameter is named after its item
%     and size, 'step_1_d', its source 'design' or 'edit'; those of the teeth stay, and a
%     shaft keeps d_o and flange_d, the diameters its way of making is chosen by. Its
%     findings are those of part that are not about its shoulders, the finding edited_part
%     (that it departs from the design, by what mass and which diameters) and one per warning.

W = gbd.cad.edit.check(E, part);
p = [];
if any(strcmp({W.severity}, 'error'))
    return
end
D = gbd.cad.edit.departure(E, part);
p = part;
if ~D.changed
    return
end
B = gbd.cad.edit.build(E, part);
p.profile = B.profile;
p.features = B.features;
p.volume_mm3 = B.volume_mm3;
p.mass_kg = B.volume_mm3 * gbd.cad.material(part.material).rho * part.fill;
p.surfaces = B.surfaces;
p.refs = B.refs;

teeth = {'z', 'mn', 'alpha_n', 'beta', 'x', 'b', 'da'};
P = reshape(part.params(ismember({part.params.name}, teeth) & strcmp(part.kind, 'gear')), 1, []);
base = gbd.cad.edit.fromPart(part);
T = gbd.cad.edit.types(E.body);
for I = E.items
    t = T(strcmp({T.type}, I.type));
    old = base.items(strcmp({base.items.id}, I.id));
    for f = t.fields
        source = 'edit';
        if ~isempty(old) && isequaln(old.(f{1}), I.(f{1}))
            source = 'design';
        end
        P(end + 1) = struct('name', sprintf('%s_%s_%s', I.type, regexp(I.id, '\d+$', 'match', 'once'), f{1}), ...
            'value', I.(f{1}), 'unit', gbd.cad.edit.unitOf(f{1}), 'source', source); %#ok<AGROW>
    end
end
p.params = [P, mainDiameters(E, base, part)];

F = part.findings;
if ~isempty(F)
    F = F(~strcmp({F.code}, 'shaft_no_shoulder'));
end
F(end + 1) = struct('code', 'edited_part', 'msg_tr', D.text_tr, 'msg_en', D.text_en);
for w = W
    name = gbd.cad.edit.itemName(E.items(strcmp({E.items.id}, w.field)));
    F(end + 1) = struct('code', w.code, 'msg_tr', [name{1} ': ' w.msg_tr], 'msg_en', [name{2} ': ' w.msg_en]); %#ok<AGROW>
end
p.findings = reshape(F, 1, []);
end

function P = mainDiameters(E, base, part)
% The parameters d_o and flange_d of a shaft: the diameter now of the steps that had it in the
% design. Without one of these left d_o is the largest diameter and there is no flange_d.
P = part.params([]);
if ~strcmp(part.kind, 'shaft')
    return
end
steps = E.items(strcmp({E.items.type}, 'step'));
for name = {'d_o', 'flange_d'}
    q = part.params(strcmp({part.params.name}, name{1}));
    if isempty(q)
        continue
    end
    was = base.items(strcmp({base.items.type}, 'step') & abs([base.items.d] - q.value) <= 1e-6);
    d = max([steps(ismember({steps.id}, {was.id})).d]);
    if isempty(d) && strcmp(name{1}, 'd_o')
        d = max([steps.d]);
    end
    if ~isempty(d)
        sources = {'design', 'edit'};
        P(end + 1) = struct('name', name{1}, 'value', d, 'unit', 'mm', ...
            'source', sources{1 + (abs(d - q.value) > 1e-6)}); %#ok<AGROW>
    end
end
P = reshape(P, 1, []);
end
