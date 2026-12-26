function B = blankAt(r, B, op)
%BLANKAT The blank as it reaches an operation of the route r.
%   B = blankAt(r, B, op) is the blank B (gbd.prod.blank), its mass that of the finished part
%   once a roughing cut stands before op: the furnace holds the part and not its chips.

ops = {r.ops.op};
at = find(strcmp(ops, op), 1);
cut = find(ismember(ops, {'rough_turn', 'rough_mill'}), 1);
if ~isempty(at) && ~isempty(cut) && cut < at && B.V_part > 0
    B.mass_kg = B.mass_kg * B.V_part / B.V_blank;
end
end
