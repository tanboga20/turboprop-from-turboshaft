function [sheet, W] = partSheet(part, P, R, opts)
%PARTSHEET The drawing plan of one part.
%   [sheet, W] = gbd.cad.drw.partSheet(part, P, R, opts): part one of P.parts (a part plan of
%   gbd.cad.partPlan with its numbers), R the drawing rules (gbd.cad.drw.rules). Fields of
%   opts: lang, revision, date, overrides, res (gbd.cad.drawingPlan). sheet as described there, W
%   the warnings of the proposals.

if isempty(opts.res)
    part = gbd.cad.drw.seatBearings(part, P);
else
    part = gbd.cad.drw.seatBearings(part, P, opts.res);
end
[T, W] = gbd.cad.drw.proposals(part, R, opts.overrides);
lang = opts.lang;
grade = gbd.prod.grade(gbd.cad.partMaterial(part).grade);
heat = [];
if any(strcmp(part.kind, {'gear', 'ring', 'shaft', 'pin', 'carrier', 'housing', 'sleeve', 'liner', 'retainer', 'spacer'}))
    heat = gbd.prod.heat(part, grade, struct('res', opts.res));
    heat.case_HV = grade.case_HV;
end
V = gbd.cad.drw.viewsOf(part);
sheet = struct('id', part.file, 'partId', part.id, 'kind', 'part', 'lang', lang, 'size', '', 'paper', [], ...
    'catiaPaper', NaN, 'scale', NaN, 'scaleText', '', 'area', [], 'titleRect', [], 'tableRect', [], ...
    'noteRect', [], 'noteLines', {{}}, 'fill', NaN, 'tried', [], 'views', [], 'dims', [], 'frames', [], ...
    'datumSymbols', [], 'surfaceSymbols', [], 'callouts', [], 'marks', [], 'notes', {gbd.cad.drw.notesOf(part, T, lang, R, heat, V, P)}, ...
    'gearTable', gbd.cad.drw.gearTable(part, P, T, lang), 'bom', [], 'balloons', [], 'title', [], ...
    'proposals', T, 'prims', [], 'findings', struct('code', {}, 'msg_tr', {}, 'msg_en', {}));

D = gbd.cad.drw.dimsOf(part, T, V, lang);
M = gbd.cad.drw.annotate(part, T, V, D, lang);
sheet = gbd.cad.drw.layoutSheet(sheet, part, V, D, M, R);

sheet.title = struct('partNo', part.partNo, 'name', part.(['name_' lang]), 'material', grade.name, ...
    'mass', part.mass_kg, 'scale', sheet.scaleText, 'sheet', '1/1', 'revision', opts.revision, 'date', opts.date, ...
    'rules', R.version, 'standard', R.standard);
sheet = gbd.cad.drw.toPrims(sheet, R);
[sheet.frames, sheet.datumSymbols, sheet.surfaceSymbols, sheet.callouts] = records(sheet.marks, lang);
end

function [F, D, S, C] = records(M, lang)
% The marks as the lists of frames, datums, roughness signs and texts with a leader.
F = struct('key', {}, 'also', {}, 'view', {}, 'characteristic', {}, 'zone', {}, 'value_mm', {}, 'modifier', {}, 'pattern', {}, ...
    'datumRefs', {}, 'cells', {}, 'at', {}, 'leader', {}, 'ruleId', {}, 'source', {}, 'origin', {});
D = struct('letter', {}, 'of', {}, 'at', {}, 'leader', {}, 'direction', {}, 'stem', {});
S = struct('key', {}, 'also', {}, 'surfaceId', {}, 'Ra', {}, 'at', {}, 'ruleId', {}, 'source', {}, 'origin', {});
C = struct('surfaceId', {}, 'text', {}, 'at', {}, 'leader', {});
for m = M
    if strcmp(m.kind, 'datum')
        D(end + 1) = struct('letter', m.letter, 'of', m.of, 'at', m.at, 'leader', m.ext, 'direction', m.way, 'stem', m.stem); %#ok<AGROW>
        continue
    end
    if ~isempty(m.text)
        C(end + 1) = struct('surfaceId', m.surfaceId, 'text', m.text, 'at', m.at, 'leader', m.leader); %#ok<AGROW>
    end
    for k = 1:numel(m.frames)
        f = m.frames(k);
        F(end + 1) = struct('key', f.key, 'also', {pickKeys(m.also, f.key)}, 'view', m.view, ...
            'characteristic', f.characteristic, 'zone', f.zone, 'value_mm', f.value_mm, 'modifier', f.modifier, ...
            'pattern', f.pattern, ...
            'datumRefs', {f.datumRefs}, 'cells', {cellsOf(f, lang)}, 'at', m.items(k, :), 'leader', m.leader, ...
            'ruleId', f.ruleId, 'source', f.(['source_' lang]), 'origin', f.origin); %#ok<AGROW>
    end
    if ~isempty(m.Ra)
        q = m.Ra;
        S(end + 1) = struct('key', q.key, 'also', {pickKeys(m.also, q.key)}, 'surfaceId', q.surfaceId, 'Ra', q.Ra, ...
            'at', m.items(end, :), 'ruleId', q.ruleId, 'source', q.(['source_' lang]), 'origin', q.origin); %#ok<AGROW>
    end
end
end

function k = pickKeys(also, key)
% The keys of the same proposal on the equal surfaces.
last = regexp(key, '[^/]+$', 'match', 'once');
k = also(endsWith(also, ['/' last]));
end
