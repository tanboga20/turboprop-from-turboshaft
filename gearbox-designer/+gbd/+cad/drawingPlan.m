function D = drawingPlan(P, opts)
%DRAWINGPLAN The drawings of a part plan as data: a sheet for each part that is made, then one of
%   the whole gearbox.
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
%              include    ids of the parts to draw, 'assembly' for the whole gearbox, [] for all
%              bom        the parts list of the assembly (gbd.cad.bom) in the language lang, []
%                         to make it here
%   D has the fields
%     sheets     struct array, a sheet for each part to make, in the order of the plan, and the
%                assembly (gbd.cad.drw.assemblySheet) where the plan has a layout
%     warnings   of the proposals (gbd.calc.warn), their field the key of the proposal
%     findings   code, msg_tr, msg_en of all sheets
%     rules, standard   the version of the drawing rules and the standard of the frames
%
%   A sheet has everything preview and CATIA draw. All places are in mm on the sheet from its
%   lower left corner:
%     id, partId, kind ('part' or 'assembly'), lang
%     size, paper, catiaPaper, scale, scaleText, area, titleRect, tableRect, noteRect,
%     noteLines, fill, tried, findings   gbd.cad.drw.layoutSheet
%     views            gbd.cad.drw.viewsOf, with origin, scale, box and cuts
%     dims             gbd.cad.drw.dimsOf, with their lines and texts. A size with basic true
%                      stands in a box; one of the kind 'hole' on a line that leads to a hole
%     frames           tolerance frames: those of the proposals with cells (the texts), at
%                      (lower left corner), leader (path, the arrow at its end; frames above
%                      each other share it) and also (keys of the equal surfaces it holds for)
%     datumSymbols     letter, of ('PD' beside the letter for a spline), at, leader (rows [x1 y1 x2 y2], an extension line, or none),
%                      direction [deg], stem [mm] (gbd.cad.drw.datumSymbol)
%     surfaceSymbols   surfaceId, Ra, at (the tip), key, ruleId, source, origin, also
%     callouts         texts on a leader (splined lengths): surfaceId, text, at, leader
%     marks            these four as placed, one element for each leader
%     notes, gearTable, title, proposals
%     bom, balloons    of the assembly (gbd.cad.drw.assemblySheet), [] on the sheet of a part
%     prims            what preview and CATIA draw alike (gbd.cad.drw.toPrims), last what the user
%                      has added; added is their number
%   Bought parts (bearings) get no sheet. Neither do parts that are not turned, or have no grade,
%   such as those of the oil system: the finding sheet_missing names them.

if nargin < 2 || isempty(opts)
    opts = struct();
end
given = struct('lang', 'tr', 'revision', 'A', 'date', char(datetime('today', 'Format', 'yyyy-MM-dd')), ...
    'overrides', [], 'rules', [], 'include', [], 'res', [], 'bom', [], 'added', []);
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
missing = {'', ''};
for part = P.parts(strcmp({P.parts.make_buy}, 'make'))
    if ~isempty(opts.include) && ~any(strcmp(part.id, opts.include))
        continue
    end
    if ~gbd.cad.drw.hasSheet(part)
        missing = strcat(missing, {', '}, {part.name_tr, part.name_en});
        continue
    end
    [sheet, W] = gbd.cad.drw.partSheet(part, P, R, opts);
    sheet = withAdded(sheet, opts);
    D.sheets = [D.sheets, sheet];
    D.warnings = [D.warnings, reshape(W, 1, [])];
    D.findings = [D.findings, reshape(sheet.findings, 1, [])];
end
if ~isempty(missing{1})
    msg = gbd.calc.shared.say('drwsheet_missing', cellfun(@(t) t(3:end), missing, 'UniformOutput', false));
    D.findings(end + 1) = struct('code', 'sheet_missing', 'msg_tr', msg{1}, 'msg_en', msg{2});
end
if isfield(P, 'layout') && (isempty(opts.include) || any(strcmp('assembly', opts.include)))
    sheet = withAdded(gbd.cad.drw.assemblySheet(P, R, opts), opts);
    D.sheets = [D.sheets, sheet];
    D.findings = [D.findings, reshape(sheet.findings, 1, [])];
end
end

function sheet = withAdded(sheet, opts)
% The sheet with what the user has added to it, and a finding when that leaves the paper.
sheet.added = 0;
for a = reshape(opts.added, 1, [])
    if ~strcmp(a.partId, sheet.partId)
        continue
    end
    [p, box] = gbd.sketch.background(gbd.sketch.decode(a.drawing), opts.lang);
    sheet.prims = [sheet.prims, p];
    sheet.added = sheet.added + numel(p);
    if ~isempty(box) && any([box(1:2) < 0, box(3:4) > sheet.paper])
        msg = gbd.calc.shared.say('drwsheet_added_outside', {sheet.title.name, sheet.title.name});
        sheet.findings(end + 1) = struct('code', 'added_outside', 'msg_tr', msg{1}, 'msg_en', msg{2});
    end
end
end
