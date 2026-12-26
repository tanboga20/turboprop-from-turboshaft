function t = limits(Y, t, A)
%LIMITS What the place of a take-off asks of its gear train, before anything is placed.
%   t = gbd.agb.limits(Y, t, A) for the take-off t of Y = gbd.agb.site(res) and the accessories A
%   (gbd.agb.duties) gives t with two more fields, which gbd.agb.speedPlans and
%   gbd.agb.planBound read:
%     tip_max   the largest tip radius of a gear on this shaft [mm]: its box has to pass the
%               engine shaft with a wall and the joint flange. Inf for a box that is driven from
%               the engine shaft
%     least     1xK, how far each accessory stands at least from this shaft [mm]: what may not be
%               touched on the faces it can take

r = gbd.agb.rules();
O = obstacles(Y, t, struct());
t.tip_max = min([Inf; vecnorm(O.tunnel(:, 1:2) - t.xy, 2, 2) - O.tunnel(:, 3) - O.flange - r.gap_wall - r.wall]);
t.least = zeros(1, numel(A));
for j = 1:numel(A)
    allowed = O.sides;
    if ~strcmp(A(j).side, 'any')
        allowed = 1 - 2 * strcmp(A(j).side, 'front');
    end
    d = zeros(size(allowed));
    for q = 1:numel(allowed)
        C = O.front;
        if allowed(q) > 0
            C = rearOf(O, A(j));
        end
        R = max([0; C(vecnorm(C(:, 1:2) - t.xy, 2, 2) < 1e-6, 3)]);
        if allowed(q) < 0 && ~isempty(O.hull)
            R = max(R, O.hull(5));
        end
        d(q) = (R + A(j).D / 2 + r.gap_unit) * (R > 0);
    end
    t.least(j) = min(d);
end
end
