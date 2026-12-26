function yes = hubsHold(L, in)
%HUBSHOLD Whether the hub of every planet carrier has room between the holes of its planet pins.
%   yes = gbd.cad.plan.hubsHold(L, in): L is a design of any architecture, in its inputs. The hub
%   goes round the shaft that the carrier drives. It has to hold the torque at the short-time
%   load and to stay between the holes (gbd.cad.plan.splineHub), so a thick shaft on a small
%   planetary stage has no room. True for a design without a planetary stage. Thin discs as the
%   coupling (in.cad.coupling 'diaphragm') need no such hub on the last carrier.

L = gbd.cad.plan.plates(L, in);
yes = true;
if isfield(L, 't1') && isfield(L, 'inter')  % the first of two carriers drives the next sun
    T = in.K_over * in.T_PT * L.t1.i;
    S = gbd.cad.plan.plainSpline(T, L.inter.sh.d_o, L.inter.sh.d_i, in.shaft_sy);
    yes = gbd.cad.plan.splineHub(T, S, max(S.L, gbd.cad.rule('coupling_hub_min')), gbd.cad.plan.hubRoom(L.s1)).ok;
end
last = L.(char(intersect({'s', 's2'}, fieldnames(L))));
discs = isfield(in, 'cad') && strcmp(in.cad.coupling, 'diaphragm');
if isfield(last, 'brg') && isfield(last.brg, 'd_pin') && ~discs
    teeth = L.(char(intersect({'t', 't2'}, fieldnames(L))));
    front = gbd.cad.plan.frontOf(in, teeth, last, L.prop.sh.d_o);
    yes = yes && gbd.cad.plan.coupling(L, in, 0, front).hub.ok;
end
end
