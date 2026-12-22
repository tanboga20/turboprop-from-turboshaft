function D = drawingPlan(P, opts)
%DRAWINGPLAN The drawings of a part plan as data: one sheet for each part that is made.
%   D = gbd.cad.drawingPlan(P)
%   D = gbd.cad.drawingPlan(P, opts)
%     P      the part plan (gbd.cad.partPlan)
%     opts   every field optional:
%              res        the gbd.run result of the design. The fits of the bearings follow
%                         from their loads; without it these are taken as normal
%              lang       'tr' (default) or 'en', the language of the sheets
%              revision   'A'
%              date       today, as yyyy-mm-dd
%              overrides  the changes of the user to the tolerance proposals
%                         (gbd.cad.drw.proposals)
%              rules      gbd.cad.drw.rules()
%              include    ids of the parts to draw, [] for all
%   D has the fields
%     sheets     struct array, a sheet for each part to make, in the order of the plan
%     warnings   of the proposals (gbd.calc.warn), their field the key of the proposal
%     findings   code, msg_tr, msg_en of all sheets
%     rules, standard   the version of the drawing rules and the standard of the frames
%
%   A sheet has everything preview and CATIA draw. All places are in mm on the sheet from its
%   lower left corner:
%     id, partId, kind ('part'), lang
%     size, paper, catiaPaper, scale, scaleText, area, titleRect, tableRect, noteRect,
%     noteLines, fill, tried, findings   gbd.cad.drw.layoutSheet
%     views            gbd.cad.drw.viewsOf, with origin, scale, box and cuts
%     dims             gbd.cad.drw.dimsOf, with their lines and texts
%     frames           tolerance frames: those of the proposals with cells (the texts), at
%                      (lower left corner), leader (path, the arrow at its end; frames above
%                      each other share it) and also (keys of the equal surfaces it holds for)
%     datumSymbols     letter, at, leader (rows [x1 y1 x2 y2], an extension line, or none),
%                      direction [deg], stem [mm] (gbd.cad.drw.datumSymbol)
%     surfaceSymbols   surfaceId, Ra, at (the tip), key, ruleId, source, origin, also
%     callouts         texts on a leader (splined lengths): surfaceId, text, at, leader
%     marks            these four as placed, one element for each leader
%     notes, gearTable, title, proposals, bom, balloons ([] on the sheet of a part)
%     prims            what preview and CATIA draw alike (gbd.cad.drw.toPrims)
%   Bought parts (bearings) get no sheet.

if nargin < 2 || isempty(opts)
    opts = struct();
end
given = struct('lang', 'tr', 'revision', 'A', 'date', char(datetime('today', 'Format', 'yyyy-MM-dd')), ...
    'overrides', [], 'rules', [], 'include', [], 'res', []);
for f = fieldnames(given).'
    if ~isfield(opts, f{1}) || isempty(opts.(f{1}))
        opts.(f{1}) = given.(f{1});
    end
end
if ~any(strcmp(opts.lang, {'tr', 'en'}))
    error('gbd:ui:lang', 'The language of the sheets is ''tr'' or ''en''.');
end
R = opts.rules;
if isempty(R)
    R = gbd.cad.drw.rules();
end
D = struct('sheets', [], 'warnings', gbd.calc.warn(), 'findings', struct('code', {}, 'msg_tr', {}, 'msg_en', {}), ...
    'rules', R.version, 'standard', R.standard);
for part = P.parts(strcmp({P.parts.make_buy}, 'make'))
    if ~isempty(opts.include) && ~any(strcmp(part.id, opts.include))
        continue
    end
    [sheet, W] = gbd.cad.drw.partSheet(part, P, R, opts);
    D.sheets = [D.sheets, sheet];
    D.warnings = [D.warnings, reshape(W, 1, [])];
    D.findings = [D.findings, reshape(sheet.findings, 1, [])];
end
end
