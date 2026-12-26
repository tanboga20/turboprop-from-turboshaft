function pick = pickOf(c, group)
%PICKOF The candidate c of select as the bearing to take, by its group (rankOf); 4 takes none.

pick = struct('result', 'none', 'designation', '', 'cage', '', 'code', '', 'DN', NaN, 'DN_max', NaN, 'sure', true);
if group < 4
    results = {'standard', 'order', 'ask'};
    pick.result = results{group};
    pick.designation = c.designation;
    pick.DN = c.speed.DN;
    if ~c.pass
        [pick.cage, pick.code, pick.DN_max] = deal(c.speed.cage, c.speed.code, c.speed.DN_max);
        pick.sure = c.sure;
    end
end
end
