function z = holdFree(h)
%HOLDFREE The plane another part may come up to before the ring that keeps a liner.
%   z = gbd.cad.plan.holdFree(h) [mm]: h a hold of gbd.cad.plan.linerHold in the frame of the
%   assembly, as P.layout.liners has it. The ring stands before the housing, the heads of its
%   screws before the ring, and rule('hold_free') is left before them.

z = h.ring.z(1 + (h.side > 0)) + h.side * (h.screw.head + gbd.cad.rule('hold_free'));
end
