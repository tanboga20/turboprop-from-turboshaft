function P = cadEditedPlan()
%CADEDITEDPLAN A numbered part plan whose parts carry every operation of the part editor.
%   P = cadEditedPlan(): the parts of editParts with
%     mid_shaft    a keyway with round ends at 30°, one with square ends at 200°, two ring
%                  grooves, a thread relief at each of two shoulders, a cross hole through both
%                  walls at 75° and one through a single wall at -40°
%     planet_pin   solid, a centre hole at both ends and a cross hole
%     pinion       a gear shaft with a keyway and a ring groove beside its helical teeth
%     gear         a disc with lightening holes, a keyway at 55° and two chamfers in its bore
%   The sizes are chosen so that no cut meets another one. Shared helper of the tests (not a
%   test itself).

part = editParts();
of = @(id) part(strcmp({part.id}, id));

p = of('mid_shaft');
E = gbd.cad.edit.fromPart(p);
E = put(E, 'keyway', 'step3', 'a', 30, 'z', 6, 'L', 30);
E = put(E, 'keyway', 'step3', 'a', 200, 'z', 45, 'L', 24, 'form', 'B');
E = put(E, 'groove', 'step5');
E = put(E, 'groove', 'step3', 'z', 104);
E = put(E, 'relief', 'step1');
E = put(E, 'cross_hole', 'step3', 'a', 75, 'z', 84, 'd', 8, 'n', 2);
E = put(E, 'cross_hole', 'step3', 'a', -40, 'z', 96, 'd', 5, 'n', 1);
parts = made(E, p);

p = gbd.cad.part.pin('planet_pin', 28, 60, 0, struct('b', 40, 'qty', 1));
E = gbd.cad.edit.fromPart(p);
E = put(E, 'centre_hole', '', 'side', 'start');
E = put(E, 'centre_hole', '', 'side', 'end');
E = put(E, 'cross_hole', 'step1', 'a', 10, 'z', 30, 'd', 5, 'n', 2);
parts(2) = made(E, p);

p = of('pinion');
E = gbd.cad.edit.fromPart(p);
steps = E.items(strcmp({E.items.type}, 'step'));
[~, k] = max([steps.L]);
E = put(E, 'keyway', steps(k).id, 'a', 120, 'z', 3, 'L', 16);
E = put(E, 'groove', steps(end).id, 'z', 8);
parts(3) = made(E, p);

p = of('gear');
E = gbd.cad.edit.fromPart(p);
E = put(E, 'keyway', '', 'a', 55);
E = put(E, 'chamfer', '');
E = put(E, 'chamfer', '');
E = put(E, 'holes', '');
parts(4) = made(E, p);

P = struct('version', 1, 'arch', 'M1', 'project', 'RGB', 'units', 'mm', 'parts', parts);
P = gbd.cad.numbering(P, [], 'RGB');
end

function E = put(E, type, on, varargin)
% The list with one more operation and its sizes.
if isempty(on)
    [E, id] = gbd.cad.edit.add(E, type);
else
    [E, id] = gbd.cad.edit.add(E, type, on);
end
for k = 1:2:numel(varargin)
    E = gbd.cad.edit.change(E, id, varargin{k}, varargin{k + 1});
end
end

function q = made(E, p)
[q, W] = gbd.cad.edit.toPart(E, p);
if isempty(q)
    error('cadEditedPlan:list', 'The list of %s makes no part: %s', p.id, ...
        strjoin({W(strcmp({W.severity}, 'error')).msg_en}, ' '));
end
end
