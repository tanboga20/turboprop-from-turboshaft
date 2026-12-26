function [res, B, W] = again(res, B, run, box)
%AGAIN The reducer calculated again with the room of its accessory gearbox, then the box again.
%   [res, B, W] = gbd.agb.again(res, B, run, box) takes a design res and its accessory gearbox B
%   (gbd.agb.run) that bends the propeller shaft and moves the propeller forward until the shaft
%   is too weak (B.coupling.next_why 'overhang'). It asks run(mm, source) for the design with the
%   distance B.coupling.overhang.ask from the bearing to the propeller; source is the source text of
%   this input and names the moment of the box, for which the shaft is sized too (gbd.agb.fromBox).
%   Then it asks box(res) for the box of that design. The distance holds the box and a shaft one
%   step thicker, so the second box fits too. Where the shaft is still too weak a second round
%   follows, with a larger distance or moment; there is no third. run gives [] where there is no
%   design with them; the last design and its box stay then.
%
%   W tells what became of it, and B.again holds it for gbd.agb.facts:
%     rounds   how often the reducer was calculated, with a design found
%     mm       the distance before and now [mm]
%     reducer  the mass of the reducer without its allowance for accessories, before and now [kg]
%     box      the mass of the drawn box, before and now [kg]
%     both     the two gearboxes together, before and now [kg]
%     found    false where run gave no design
%     source   the source text of the distance now, '' where it stayed
%     walls    whether the housing of the design before was sized (gbd.calc.housingfea.sizeDesign): the new
%              design has the walls of the rules again

d = B.coupling.overhang.in;
W = struct('rounds', 0, 'mm', [d d], 'reducer', B.mass.reducer([1 1]), 'box', B.drawn.total([1 1]), ...
    'both', B.drawn.both([1 1]), 'found', true, 'source', '', ...
    'walls', isfield(res, 'detail') && isfield(res.detail, 'walls') && ~isempty(res.detail.walls));
before = {res.params.overhang_mm, ''};          % what the user had entered
if gbd.agb.heldByBox(res)
    before = gbd.agb.readFromBox(char(res.sources.overhang_mm)).before;
elseif isfield(res, 'sources') && isfield(res.sources, 'overhang_mm')
    before{2} = char(res.sources.overhang_mm);
end
while W.rounds < 2 && ~B.ok && B.found && strcmp(B.coupling.next_why, 'overhang')
    asked = B.coupling.overhang.ask;
    source = gbd.agb.fromBox(max(B.coupling.overhang.push, B.coupling.overhang.known), before);
    next = run(asked, source);
    if isempty(next) || ~next.ok
        W.found = false;
        break
    end
    res = next;
    B = box(res);
    W.rounds = W.rounds + 1;
    W.mm(2) = asked;
    W.source = source;
    if ~B.found
        break
    end
    [W.reducer(2), W.box(2), W.both(2)] = deal(B.mass.reducer, B.drawn.total, B.drawn.both);
end
if W.rounds > 0 && B.found
    B.again = W;
end
end
