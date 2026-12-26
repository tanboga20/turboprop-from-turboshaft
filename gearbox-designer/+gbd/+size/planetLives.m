function P = planetLives(res)
%PLANETLIVES How long the planet bearings of a design last while it runs.
%   P = gbd.size.planetLives(res) has an element per planetary stage with roller bearings:
%     key     its key (gbd.arch.parts)
%     name    its name {tr, en}
%     teeth   [zs zp zr m b] of the stage, m and b in mm
%     life    that of its planet bearing (ISO/TS 16281, with the clearance and the temperatures of
%             gbd.size.withRunning where res has them) and the one asked for [h]

P = struct('key', {}, 'name', {}, 'teeth', {}, 'life', {});
stages = gbd.arch.parts(res).planetary;     % in the order of the sets
sets = gbd.calc.planetary.designSets(res);
for k = 1:numel(sets)
    s = sets(k);
    in = gbd.calc.shared.standard('planetary');
    for f = fieldnames(s.values)'
        in.(f{1}) = s.values.(f{1});
    end
    c = gbd.calc.planetary.compute(in).checks;
    c = c(strcmp({c.id}, 'Lnm'));
    if ~isempty(c) && ~isnan(c.value)
        P(end + 1) = struct('key', stages(k).key, 'name', {strtok({s.label_tr, s.label_en}, ':')}, ...
            'teeth', [in.zs, in.zp, in.zr, in.m_mm, in.b_mm], 'life', [c.value, c.limit]); %#ok<AGROW>
    end
end
end
