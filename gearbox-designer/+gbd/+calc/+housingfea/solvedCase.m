function q = solvedCase(r, seats, at, o, Q)
%SOLVEDCASE What the loads do to a housing, solved once for the same casting.
%   q = gbd.calc.housingfea.solvedCase(r, seats, at, o, Q): r a cell of read housings (gbd.calc.housingfea.readHousing)
%   that differ in their loads only, seats, at and o those of gbd.calc.housingfea.modelOf with h and one support,
%   Q a cell with the loads of the seats of each, 6xS. The housings solved last are kept: another coupling or
%   another mount of the planets leaves the casting as it is and needs no new solution. q has the fields
%     case     C, Cp and Cw of gbd.calc.housingfea.housingFea, enough for the tilts of gbd.calc.housingfea.respond
%     volume   1x9, the metal of each zone (gbd.calc.housingfea.zoneNames) in the half that is solved [mm³]
%     peak     a cell, for each load the largest stress in each zone, as gbd.calc.housingfea.respond has it
%     unread   how many places between two ribs have no stress of their own (gbd.calc.housingfea.footRead)
%     nodes    how many nodes the mesh has

persistent kept
KEEP = 80;                                           % each takes less than a megabyte
H = r{1}.H;
other = intersect(fieldnames(H), {'meshes', 'masses', 'drive', 'over', 'rest', 'seats'});
key = {{r{1}.parts.features}, rmfield(H, other), rmfield(H.seats, 'F'), rmfield(o, 'rigid'), Q};
for k = 1:numel(kept)
    if isequaln(kept(k).key, key)
        q = kept(k).q;
        kept = kept([k, 1:k - 1, k + 1:end]);
        return
    end
end

s = gbd.calc.housingfea.solvedWith(r{1}.parts, seats, o);
X = s.mesh.X(:, 1:s.mesh.n_corner);
[near, s.zone] = gbd.calc.housingfea.reach(H, s.mesh);
s.on = gbd.calc.housingfea.readable(s.mesh, s.case.held, seats, near, H);
E = s.mesh.E(1:4, :);
p = @(k) X(:, E(k, :));
[~, zone] = gbd.calc.housingfea.wallAt(H, (p(1) + p(2) + p(3) + p(4)) / 4);
q = struct('case', struct('C', s.case.C, 'Cp', s.case.Cp, 'Cw', s.case.Cw), ...
    'volume', accumarray(zone(:), abs(dot(p(2) - p(1), cross(p(3) - p(1), p(4) - p(1)))).' / 6, [9 1]).', 'peak', {cell(1, numel(Q))}, 'unread', 0, ...
    'nodes', size(s.mesh.X, 2));
for k = 1:numel(Q)
    A = gbd.calc.housingfea.respond(s, Q{k}, r{k}.H, at, r{k}.pair, []);
    q.peak{k} = A.peak;
end
foot = gbd.calc.housingfea.footRead(s.mesh, s.on, H);
q.unread = foot.unread;
kept = [struct('key', {key}, 'q', q), kept];
kept = kept(1:min(end, KEEP));
end
