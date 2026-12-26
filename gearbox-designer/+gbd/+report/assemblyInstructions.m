function [ok, why, htmlFile] = assemblyInstructions(P, S, I, file, lang, opts)
%ASSEMBLYINSTRUCTIONS The assembly sheet: how a gearbox is put together, a page per step.
%   [ok, why, htmlFile] = gbd.report.assemblyInstructions(P, S, I, file, lang, opts)
%     P, S, I    the numbered part plan, its gbd.cad.assemblySequence and
%                gbd.cad.assemblyStepInfo
%     file       the PDF
%     lang       'tr' or 'en'
%     opts       optional: pictures, a cellstr with a picture file per step (those of CATIA,
%                gbd.cad.stagePictures); without them the app draws the steps itself
%                (gbd.cad.StageView). print, the function that prints, [ok, why] = f(html, pdf),
%                gbd.report.printPdf when left out
%   The first page has the name of the design and the order of all steps, then comes one page
%   per step: its picture, the parts, how they are joined with the numbers, what to check, what
%   is needed, and a line to sign. The foot of every page says that this is a preliminary
%   output. The texts do not address the reader. ok and why are those of
%   gbd.report.printPdf; when the PDF cannot be printed the page is kept as htmlFile beside
%   it, else htmlFile is ''.

if nargin < 6
    opts = struct();
end
if ~isfield(opts, 'print')
    opts.print = @gbd.report.printPdf;
end
if ~isfield(opts, 'pictures') || numel(opts.pictures) ~= numel(S) || ~all(isfile(opts.pictures))
    opts.pictures = {};
end
t = @(key) gbd.ui.str(['cadstage_' key], lang);
n = numel(S);
parts = P.parts;
page = cell(1, n + 1);
rows = cell(1, n);
for k = 1:n
    rows{k} = sprintf('<tr><td class="no">%d</td><td>%s</td></tr>', k, esc(I(k).(['title_' lang])));
end
head = [P.project ' ' P.arch];
page{1} = sprintf(['<section><p class="kicker">%s</p><h1>%s</h1><p class="design">%s</p><p class="note">%s</p>' ...
    '<h2>%s</h2><table class="order">%s</table></section>'], esc(head), esc(t('doc_title')), ...
    gbd.ui.prose(sprintf(t('doc_design'), P.design_line), 'html'), esc(t('doc_note')), esc(t('doc_order')), [rows{:}]);

V = [];
if isempty(opts.pictures)
    f = figure('Visible', 'off', 'Color', 'w', 'Position', [0 0 1100 620]);
    closer = onCleanup(@() delete(f));
    V = gbd.cad.StageView(axes(f, 'Position', [0 0 1 1]), P, S);
end
A = gbd.cad.assemblyPlan(P);
places = gbd.cad.placesOf(A, true);
of = {places.name};
for k = 1:n
    if isempty(V)
        uri = gbd.report.pngUri(opts.pictures{k});
    else
        show(V, k, 0.55);
        tmp = [tempname '.png'];
        exportgraphics(V.Axes, tmp, 'Resolution', 110);
        uri = gbd.report.pngUri(tmp);
        delete(tmp);
    end
    list = '';
    ids = {places(ismember(of, S(k).moves)).partId};
    for id = unique(ids, 'stable')
        p = parts(strcmp({parts.id}, id{1}));
        list = [list, sprintf('<tr><td class="pn">%s</td><td>%s</td><td class="no">%d</td></tr>', esc(p.partNo), ...
            esc(p.(['name_' lang])), nnz(strcmp(ids, id{1})))]; %#ok<AGROW>
    end
    how = cellfun(@(s) ['<p>' esc(s) '</p>'], I(k).(['how_' lang]), 'UniformOutput', false);
    page{k + 1} = sprintf(['<section><p class="kicker">%s</p><h1>%s</h1><img src="%s" alt="">' ...
        '<div class="two"><div><h2>%s</h2><table><tr><th>%s</th><th>%s</th><th>%s</th></tr>%s</table></div>' ...
        '<div><h2>%s</h2>%s%s%s<p class="needs">%s</p></div></div>' ...
        '<p class="source">%s</p><p class="sign">%s: <span></span></p></section>'], ...
        esc(sprintf(t('doc_step'), num2str(k), num2str(n))), esc(I(k).(['title_' lang])), uri, ...
        esc(t('doc_parts')), esc(t('doc_part_no')), esc(t('doc_name')), esc(t('doc_qty')), list, ...
        esc(t('facts')), [how{:}], factTable(I(k).facts, lang), checkTable(I(k).checks, lang, t('checks')), ...
        esc(sprintf(t('tools'), I(k).(['tools_' lang]))), esc(sprintf(t('sources'), I(k).(['source_' lang]))), ...
        esc(t('doc_sign')));
end
html = sprintf(['<!DOCTYPE html>\n<html lang="%s"><head><meta charset="utf-8"><title>%s</title>\n<style>%s</style></head>\n' ...
    '<body>%s</body></html>\n'], lang, esc([head ' ' t('doc_title')]), css(t('doc_note'), head), [page{:}]);

[folder, name] = fileparts(char(file));
htmlFile = fullfile(folder, [name '.html']);
tmp = [tempname '.html'];
gbd.io.writeAtomic(tmp, html);
[ok, why] = opts.print(tmp, char(file));
delete(tmp);
if ok
    htmlFile = '';
else
    gbd.io.writeAtomic(htmlFile, html);
end
end

function s = factTable(F, lang)
s = '';
for f = F
    s = [s, sprintf('<tr><td>%s</td><td><b>%s</b></td></tr>', esc(f.(['label_' lang])), esc(f.(['value_' lang])))]; %#ok<AGROW>
end
if ~isempty(s)
    s = ['<table>' s '</table>'];
end
end

function s = checkTable(F, lang, title)
s = '';
for f = F
    s = [s, sprintf('<tr><td class="box">&#9744;</td><td>%s</td><td>%s</td></tr>', esc(f.(['label_' lang])), ...
        esc(f.(['value_' lang])))]; %#ok<AGROW>
end
if ~isempty(s)
    s = ['<h2>' esc(title) '</h2><table>' s '</table>'];
end
end

function s = css(note, head)
% A step stays on one page: its picture gets smaller when the text beside it is long.
q = @(x) strrep(strrep(x, '\', '\\'), '"', '\"');
s = ['@page{size:A4;margin:14mm 14mm 16mm;@bottom-left{content:"' q(note) '";font:8pt Arial;color:#5b6675}' ...
    '@bottom-right{content:"' q(head) '  " counter(page) "/" counter(pages);font:8pt Arial;color:#5b6675}}' ...
    'body{font:10pt Arial,sans-serif;color:#1d2733;margin:0}section{break-after:page;display:flex;flex-direction:column;max-height:264mm}section:last-child{break-after:auto}' ...
    'h1{font-size:15pt;margin:2mm 0 4mm}h2{font-size:10.5pt;margin:4mm 0 1.5mm;color:#1b5ca8}' ...
    '.kicker{color:#5b6675;margin:0;font-size:9pt}.note{font-weight:bold}.design,.source{color:#5b6675;font-size:8.5pt}' ...
    'img{width:100%;min-height:45mm;max-height:105mm;object-fit:contain;border:0.3mm solid #d5dbe3}' ...
    'table{border-collapse:collapse;width:100%}td,th{border-bottom:0.2mm solid #d5dbe3;padding:1mm 1.5mm;text-align:left;vertical-align:top}' ...
    '.pn{white-space:nowrap}.no{text-align:right;width:12mm}.box{width:6mm}.two{display:grid;grid-template-columns:1fr 1.25fr;gap:7mm}' ...
    'p{margin:1.5mm 0}.sign{margin-top:6mm}.sign span{display:inline-block;width:55mm;border-bottom:0.2mm solid #1d2733}'];
end

function s = esc(s)
s = strrep(strrep(strrep(strrep(char(s), '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '"', '&quot;');
end
