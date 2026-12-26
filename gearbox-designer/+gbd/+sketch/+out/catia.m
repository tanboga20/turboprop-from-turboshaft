function r = catia(M, kind, file, lang, opts)
%CATIA A drawing sent to a running CATIA V5, measured there and saved.
%   r = gbd.sketch.out.catia(M, 'part', file, lang)      the lines, circles, arcs and points
%     on visible layers as the sketch of a new part on its XY plane, in their real size. Ends
%     that meet are one point there, so a closed outline can be made a pad at once. Lines of a
%     layer that is not solid (centre lines) are construction elements. Texts, dimensions, signs
%     and hatches do not go into a sketch.
%   r = gbd.sketch.out.catia(M, 'drawing', file, lang)   the paper of M as a drawing: the lines
%     in their real size in a view at the scale of the paper, dimensions, signs and hatches as
%     lines and texts, frame and title block in the background.
%   file is where the document is saved, .CATPart or .CATDrawing; it is replaced. CATIA works
%   in a folder of its own with plain letters (gbd.cad.stagingRoot) and the file is copied
%   afterwards; where the path of file has plain letters only, it is opened in CATIA then.
%   r has the fields
%     state    'done'; 'off' (CATIA does not answer; tr and en say why and what to do); 'nothing'
%              (no line for a sketch); 'timeout'; 'failed' (the step and the message of CATIA in
%              step and text); 'differs' (saved, but CATIA counts or measures something else)
%     tr, en, step, text
%     curves, length     number and whole length [mm] of the lines and arcs as CATIA measured
%              them after they were drawn; want [curves length] as they are in the drawing
%     texts    number of the texts CATIA made
%     opened   'yes' when the saved file is open in CATIA; 'old' when CATIA has had it open since
%              before, as it was then; 'no' when CATIA cannot open it from here
%   opts, for the tests: probe and run in the place of gbd.cad.probe and gbd.cad.runScript,
%   staging (gbd.cad.stagingRoot), pdf true for a PDF that CATIA writes of a drawing beside it.
%   Error gbd:io:write when file cannot be written.
%
%   CATIA is never started. Lines of 0.5 mm and those of 0.25 mm get the widths 0.35 and
%   0.13 mm, the nearest of the table CATIA comes with that keep them apart.

given = struct('probe', @gbd.cad.probe, 'run', @gbd.cad.runScript, 'staging', '', 'pdf', false);
if nargin > 4
    for f = reshape(fieldnames(opts), 1, [])
        given.(f{1}) = opts.(f{1});
    end
end
r = struct('state', 'done', 'tr', '', 'en', '', 'step', '', 'text', '', 'curves', NaN, 'length', NaN, ...
    'want', [0 0], 'texts', NaN, 'opened', 'no');
isPart = strcmp(kind, 'part');
if isPart
    [data, r.want] = sketchData(M);
    ext = '.CATPart';
else
    [data, r.want] = sheetData(M, lang);
    ext = '.CATDrawing';
end
if isPart && r.want(1) == 0
    r.state = 'nothing';
    return
end
c = given.probe();
if ~strcmp(c.state, 'connected')
    [r.state, r.tr, r.en] = deal('off', strtrim([c.msg_tr ' ' c.action_tr]), strtrim([c.msg_en ' ' c.action_en]));
    return
end

job = ['cizim_' char(datetime('now', 'Format', 'yyyyMMdd_HHmmss_SSS'))];
stage = fullfile(gbd.cad.stagingRoot(struct('staging', given.staging, 'job', job)), job);
for f = {'Betikler', 'CAD', 'GeriOkuma'}
    mkdir(fullfile(stage, f{1}));
end
done = onCleanup(@() rmdir(stage, 's'));
[~, name] = fileparts(file);
name = gbd.cad.asciiName(name);
name = name(1:min(end, 40));
scripts = fullfile(stage, 'Betikler');
templates = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'cad_templates');
copyfile(fullfile(templates, 'catlib.vbs'), scripts);
copyfile(fullfile(templates, 'sketch.vbs'), scripts);
writeUnicode(fullfile(scripts, 'cizim.txt'), strjoin(data, newline));
steps = {'A new, empty part', 'Document', sprintf('NewPart "%s", "%s"', name, name)
    'The lines, circles, arcs and points of cizim.txt as a sketch', 'Draw', sprintf('DrawSketch "%s"', name)};
if ~isPart
    steps = {'The paper, the lines and the texts of cizim.txt as a drawing', 'Draw', sprintf('DrawSheet "%s"', name)};
    if given.pdf
        steps(end + 1, :) = {'The drawing as a PDF in the folder Aktarim', 'Pdf', sprintf('ExportSheet "%s"', name)};
    end
end
steps(end + 1, :) = {'The document saved in the folder CAD', 'Save', sprintf('SafeSaveAs Doc, JobRoot & "\\CAD\\%s%s"', name, ext)};
code = {''; ''' The report of this run.'; sprintf('StartReport "%s", "CAD\\%s%s"', name, name, ext)
    'Connect'; 'On Error Resume Next'};
for k = 1:size(steps, 1)
    code = [code; gbd.cad.vbs.step(steps{k, :})]; %#ok<AGROW>
end
script = fullfile(scripts, 'cizim.wsf');
gbd.io.writeAtomic(script, gbd.cad.vbs.scriptFile('cizim.wsf', ...
    ['makes ' name ext ' from a free drawing of the app. What it draws stands in cizim.txt'], ...
    [code; {''; 'EndReport'}], 'sketch.vbs'));
run = given.run(script);
report = rowsOf(fullfile(stage, 'GeriOkuma', [name '.csv']));
saved = fullfile(stage, 'CAD', [name ext]);
if strcmp(run.status, 'timeout')
    [r.state, r.text] = deal('timeout', run.seconds);
    if isfile(fullfile(stage, 'GeriOkuma', 'catia.alerts'))     % its question boxes on again
        script = fullfile(scripts, 'geri_al.wsf');
        gbd.io.writeAtomic(script, gbd.cad.vbs.scriptFile('geri_al.wsf', ...
            'puts back the question boxes of CATIA that a stopped script has left off', ...
            {''; 'Connect'; 'RestoreAlerts'}));
        given.run(script, gbd.cad.rule('probe_timeout_s'));
    end
    return
elseif strcmp(run.status, 'no_catia')
    c = given.probe();
    [r.state, r.tr, r.en] = deal('off', strtrim([c.msg_tr ' ' c.action_tr]), strtrim([c.msg_en ' ' c.action_en]));
    return
elseif strcmp(run.status, 'no_script')
    why = gbd.calc.shared.say('cadbatch_no_script');
    [r.state, r.tr, r.en] = deal('off', why{:});
    return
elseif ~isfile(saved)
    [r.state, r.step, r.text] = deal('failed', run.step, strtrim([run.stdout ' ' run.stderr]));
    if isfield(report, 'error')
        r.text = report.error;
    end
    return
end
gbd.io.writeAtomic(file, @(tmp) copyfile(saved, tmp));
if given.pdf && ~isPart
    copyfile(fullfile(stage, 'Aktarim', [name '.pdf']), regexprep(file, '\.\w+$', '_catia.pdf'));
end
[r.curves, r.length, r.texts] = deal(str2double(report.curves), str2double(report.length), str2double(report.texts));
if r.curves ~= r.want(1) || abs(r.length - r.want(2)) > 1e-4 * max(1, r.want(2) / 1e3)
    r.state = 'differs';
end
if all(file >= ' ' & file <= '~')
    script = fullfile(scripts, 'ac.vbs');
    gbd.io.writeAtomic(script, sprintf(['SetLocale 1033\nSet c = GetObject(, "CATIA.Application")\n' ...
        'file = "%s"\nFor Each d In c.Documents\n' ...
        '    If LCase(d.FullName) = LCase(file) Then WScript.Echo "old" : WScript.Quit 0\nNext\n' ...
        'c.Documents.Open file\nWScript.Echo "yes"\n'], strrep(file, '/', '\')));
    run = given.run(script);
    if strcmp(run.status, 'ok') && any(strcmp(run.stdout, {'yes', 'old'}))
        r.opened = run.stdout;
    end
end
end

function R = rowsOf(file)
% The rows of the report by their item, the last of each; the ones looked for are there.
R = struct('curves', 'NaN', 'length', 'NaN', 'texts', 'NaN');
if ~isfile(file)
    return
end
for line = reshape(readlines(file), 1, [])
    f = strsplit(char(line), ';', 'CollapseDelimiters', false);
    if numel(f) >= 5 && any(strcmp(f{2}, {'curves', 'length', 'texts', 'error'}))
        R.(f{2}) = strjoin(f(5:end), ';');
    end
end
end

function [L, want] = sketchData(M)
% The lines of the drawing for DrawSketch, their number and whole length.
F = gbd.sketch.geom.flat(M);
type = {F.entities.type};
rows = find(ismember(type, {'line', 'polyline', 'circle', 'arc'}));
[P, own] = gbd.sketch.geom.scene(F, rows);
want = [size(P, 1), sum(gbd.sketch.geom.lengths(P))];
solid = {F.layers(strcmp({F.layers.linetype}, 'continuous')).name};
aux = ~ismember({F.entities(own).layer}, solid);
whole = P(:, 7) > 0 & abs(P(:, 9)) >= 360;
X = [P(~whole, 1:2); P(~whole, 3:4)];
at = zeros(0, 1);
L = cell(1, 0);
if ~isempty(X)
    [~, first, at] = uniquetol(X, 1e-6, 'ByRows', true, 'DataScale', 1);
    L = compose('N;%.9f;%.9f', X(first, :)).';
end
n = nnz(~whole);
ends = zeros(size(P, 1), 2);
ends(~whole, :) = [at(1:n), at(n + 1:end)] - 1;
for k = 1:size(P, 1)
    p = P(k, :);
    if whole(k)
        L{end + 1} = sprintf('C;%.9f;%.9f;%.9f;%d', p(5:7), aux(k)); %#ok<AGROW>
    elseif p(7) == 0
        L{end + 1} = sprintf('L;%d;%d;%d', ends(k, :), aux(k)); %#ok<AGROW>
    else
        [a, e] = turn(p, ends(k, :));
        L{end + 1} = sprintf('A;%.9f;%.9f;%.9f;%.12f;%.12f;%d;%d;%d', p(5:7), a, e, aux(k)); %#ok<AGROW>
    end
end
for e = F.entities(strcmp(type, 'point'))
    L{end + 1} = sprintf('P;%.9f;%.9f', e.geom.p); %#ok<AGROW>
end
end

function [L, want] = sheetData(M, lang)
% The paper for DrawSheet; number and whole length of the lines in the view.
W = gbd.sketch.out.page(M, lang);
sizes = struct('A0', 2, 'A1', 3, 'A2', 4, 'A3', 5, 'A4', 6);
L = {sprintf('S;%d;%d', sizes.(M.paper.size), ~M.paper.upright), ...
    sprintf('V;%.9f;%.9f;%.9g', -W.origin * W.scale, W.scale)};
want = [0 0];
fixed = numel(W.items);
if M.paper.frame                                    % the frame and the title block come first
    N = M;
    N.entities = M.entities([]);
    fixed = numel(gbd.sketch.out.page(N, lang).items);
    order = [fixed + 1:numel(W.items), 0, 1:fixed];
else
    order = [1:numel(W.items), 0];
end
for k = order
    if k == 0
        L{end + 1} = 'B'; %#ok<AGROW>
        continue
    end
    q = W.items(k);
    inView = ~M.paper.frame || k > fixed;
    if strcmp(q.kind, 'text')
        p = q.p + q.h / 2 * [-sind(q.a), cosd(q.a)];
        if inView
            p = p / W.scale + W.origin;
        end
        L{end + 1} = sprintf('T;%.9f;%.9f;%.6g;%.9f;%s', p, q.h, q.a, q.s); %#ok<AGROW>
        continue
    end
    L{end + 1} = sprintf('Y;%d;%d', 1 + (q.lw > 0.35) + (q.lw > 0.6), lineType(q.dash)); %#ok<AGROW>
    P = q.P;
    if inView                                       % back to the size of the drawing
        r = P(:, 7) > 0;
        P(:, 1:4) = P(:, 1:4) / W.scale + W.origin([1 2 1 2]);
        P(r, 5:6) = P(r, 5:6) / W.scale + W.origin;
        P(:, 7) = P(:, 7) / W.scale;
        want = want + [size(P, 1), sum(gbd.sketch.geom.lengths(P))];
    end
    for p = P.'
        if p(7) == 0
            L{end + 1} = sprintf('L;%.9f;%.9f;%.9f;%.9f', p(1:4)); %#ok<AGROW>
        elseif abs(p(9)) >= 360
            L{end + 1} = sprintf('C;%.9f;%.9f;%.9f', p(5:7)); %#ok<AGROW>
        else
            L{end + 1} = sprintf('A;%.9f;%.9f;%.9f;%.12f;%.12f', p(5:7), turn(p, [0 0])); %#ok<AGROW>
        end
    end
end
end

function t = lineType(dash)
% CATIA's number of a line type: solid, dot-dashed, dashed, two dots.
t = 1;
if ~isempty(dash)
    t = 3 + (numel(dash) == 4) + 2 * (numel(dash) == 6);
end
end

function [a, e] = turn(p, e)
% The angles of an arc [rad], anticlockwise from 0 to a turn, its ends in that order.
a = [p(8), p(8) + p(9)];
if p(9) < 0
    a = a([2 1]);
    e = e([2 1]);
end
a = (a - 360 * floor(a(1) / 360)) * pi / 180;
end

function writeUnicode(file, text)
% UTF-16 with its mark, as the script host reads Unicode.
fid = fopen(file, 'w');
if fid < 0
    error('gbd:io:write', '%s cannot be written.', file);
end
fwrite(fid, [255 254], 'uint8');
fwrite(fid, unicode2native(text, 'UTF-16LE'), 'uint8');
fclose(fid);
end
