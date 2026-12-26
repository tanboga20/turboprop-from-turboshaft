function W = check(E, part)
%CHECK The rules of an edited shaft, planet pin or gear blank, before any CAD.
%   W = gbd.cad.edit.check(E, part): E a list of gbd.cad.edit.fromPart, part the design's
%   part it belongs to. W is a list of gbd.calc.warn, field the id of the item a warning
%   belongs to, code its name without a prefix. A broken rule is never refused, only
%   marked, with what to change, which way and how far:
%     'error'     the part cannot be made: gbd.cad.edit.toPart gives none
%     'warning'   it can be made, against a rule
%     'info'      nothing to correct, something to know
%
%   Limits: the standard tables of gbd.cad.edit.standard (retaining ring grooves DIN 471,
%   keys DIN 6885-1, thread undercuts ISO 4755, centre holes ISO 866), the rules of
%   gbd.cad.edit.rule (each with its source or its reason), the spline relations of
%   gbd.calc.shafthub.spline and the shoulder_fillet of gbd.cad.rule. A size within
%   rule('table_tol') of its table counts as that of the table.
%   Against the design: bearings, gears, splines and teeth keep their places and diameters
%   (the assembly and the bearings are laid out for them), and a section weaker than the
%   one the design's strength check was made for, by its section modulus (d^4 - d_i^4)/d,
%   asks for a new check (codes strength, strength_bore, strength_hole, strength_rim). A
%   keyway alone does not: the design's notch factors, 2.0 in bending and 1.6 in torsion,
%   are those of a profiled keyway in a quenched and drawn shaft, for the section without
%   the keyway (NASA RP-1123, Table V: 1/0.50 and 1/0.63).
%
%   The sizes and the places of the items are checked first; while one of them is wrong the
%   rest is not evaluated.

W = values(E);
if ~isempty(W)
    return
end
if strcmp(E.body, 'disc')
    W = checkDisc(E, part);
else
    W = checkShaft(E, part);
end
end

function W = values(E)
% Every size a number of the right kind, every item on one that exists.
W = gbd.calc.warn();
T = gbd.cad.edit.types(E.body);
if strcmp(E.body, 'shaft') && ~any(strcmp({E.items.type}, 'step'))
    W(end + 1) = mark('no_step', '', 'error', {}, {});
end
for need = {'gear', 'bore'}
    if strcmp(E.body, 'disc') && ~any(strcmp({E.items.type}, need{1}))
        W(end + 1) = mark('no_bore', '', 'error', {}, {}); %#ok<AGROW>
    end
end
for I = E.items
    t = T(strcmp({T.type}, I.type));
    for f = t.fields
        v = I.(f{1});
        name = fieldName(I.type, f{1});
        whole = strcmp(f{1}, 'n');
        ok = isscalar(v) && isfinite(v) && (v > 0 || any(strcmp(f{1}, {'z', 'a'})));
        if ok && strcmp(f{1}, 'z')
            ok = v >= 0;
        end
        if ~ok
            code = 'value';
            if strcmp(f{1}, 'z')
                code = 'value_zero';
            elseif strcmp(f{1}, 'a')
                code = 'value_any';
            end
            W(end + 1) = mark(code, I.id, 'error', {name}, {name}); %#ok<AGROW>
        elseif whole && (v ~= round(v) || (strcmp(I.type, 'cross_hole') && v > 2) || (strcmp(I.type, 'holes') && v < 2))
            W(end + 1) = mark(['number_' I.type], I.id, 'error', {name, v}, {name}); %#ok<AGROW>
        end
    end
    if ~isempty(t.host)
        host = E.items(strcmp({E.items.id}, I.on));
        if isempty(host) || ~any(strcmp(host.type, t.host))
            W(end + 1) = mark('no_host', I.id, 'error', {}, {}); %#ok<AGROW>
        end
    end
    if t.sided && ~any(strcmp(I.side, {'start', 'end'}))
        W(end + 1) = mark('no_side', I.id, 'error', {}, {}); %#ok<AGROW>
    end
end
% one item of a kind in one place
sided = {T([T.sided]).type};
for k = 1:numel(E.items)
    I = E.items(k);
    before = E.items(1:k - 1);
    if any(strcmp({T([T.single]).type}, I.type))
        twin = any(strcmp({before.type}, I.type));
    else
        twin = any(strcmp(I.type, sided)) && any(strcmp({before.type}, I.type) & strcmp({before.on}, I.on) ...
            & strcmp({before.side}, I.side));
    end
    if twin
        W(end + 1) = mark('twice', I.id, 'error', {}, {}); %#ok<AGROW>
    end
end
end
