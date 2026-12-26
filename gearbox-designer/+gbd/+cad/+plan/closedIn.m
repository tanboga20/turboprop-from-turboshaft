function F = closedIn(parts, walls, ends)
%CLOSEDIN The gears a part of the housing shuts in, so that they cannot be put in place.
%   F = gbd.cad.plan.closedIn(parts, walls, ends): parts of the plan, walls of
%   gbd.cad.plan.wall and ends [z_rear z_front], the closed ends of the housing [mm]. A gear
%   comes into a half from its joint, so it has to pass every inner wall of that half that
%   stands before its place. It passes through a hole about its axis no smaller than its tip
%   circle. F has the finding wall_closes_stage for each wall that stops a gear, with the
%   largest gear it stops; it is empty for none.

F = struct('code', {}, 'msg_tr', {}, 'msg_en', {});
for w = walls
    rear = strcmp(w.part, 'rear');
    if strcmp(w.part, 'mid') || abs(w.z - ends(2 - rear)) < 1e-6
        continue
    end
    holes = [w.seats(:, 1:3); w.passes];
    worst = struct('da', 0, 'name', []);
    for p = parts(~cellfun(@isempty, {parts.gear}))
        teeth = p.surfaces(strcmp({p.surfaces.type}, 'gear_teeth'));
        for q = p.instances
            z = q.t(3) + [teeth.z0, teeth.z1];
            behind = rear && z(2) <= w.z || ~rear && z(1) >= w.z;
            d = max(p.gear.da, p.gear.df);
            through = holes(:, 3) / 2 >= hypot(holes(:, 1) - q.t(1), holes(:, 2) - q.t(2)) + d / 2;
            if behind && ~any(through) && d > worst.da
                worst = struct('da', d, 'name', {{p.name_tr, p.name_en}});
            end
        end
    end
    if worst.da > 0
        F(end + 1) = gbd.cad.plan.finding('wall_closes_stage', worst.name, worst.da, w.z); %#ok<AGROW>
    end
end
end
