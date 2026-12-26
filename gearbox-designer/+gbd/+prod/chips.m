function V = chips(op, part, r, B)
%CHIPS The volume an operation cuts off the blank.
%   V = gbd.prod.chips(op, part, r, B) [mm³] for the operation op of the route r of a part with
%   the blank B. The chips of the blank (V_chip of gbd.prod.blank) are cut once: a gun-drilled
%   bore is not turned as well; of a carrier the lathe takes what lies outside its steps
%   (gbd.prod.outline) and the mill the rest; operations of one kind share theirs equally. The
%   finishing mill roughs the pockets of a carrier or a housing whose route has no rough
%   milling. 0 for every other operation.

E = gbd.prod.envelope(part);
ops = {r.ops.op};
V = B.V_chip;
if any(strcmp(ops, 'gun_drill')) && E.d > 0
    V = V - pi / 4 * E.d^2 * E.L;
end
if ~(V > 0)
    V = 0;
    return
end
turned = nnz(strcmp(ops, 'rough_turn'));
milled = nnz(strcmp(ops, 'rough_mill'));
if milled == 0
    if any(strcmp(part.kind, {'carrier', 'housing'}))
        milled = nnz(strcmp(ops, 'finish_mill'));     % it roughs the pockets too
    end
    if strcmp(op, 'finish_mill') && milled == 0
        V = 0;
        return
    end
elseif strcmp(op, 'finish_mill')
    V = 0;
    return
end
onLathe = 1;                               % the share of the lathe
if turned == 0
    onLathe = 0;
elseif milled > 0
    S = gbd.prod.outline(part);
    onLathe = min(max(B.V_blank - sum(pi / 4 * S(:, 3).^2 .* diff(S(:, 1:2), 1, 2)), 0) / V, 1);
end
switch op
    case 'rough_turn'
        V = V * onLathe / max(turned, 1);
    case {'rough_mill', 'finish_mill'}
        V = V * (1 - onLathe) / max(milled, 1);
    otherwise
        V = 0;
end
end
