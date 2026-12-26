function C = choiceCards(id, drawing)
%CHOICECARDS The options of a choice with their drawings and explanations (data/choices).
%   C = gbd.ui.choiceCards(id) is what the page shows beside choice id, a struct with
%     id
%     note_tr, note_en   what the drawings of this choice have in common, '' for nothing
%     drawing            a drawing of the choice as a whole, '' for none
%     no_drawing         why the choice has no drawings, '' when it has
%     options            one element per option in the order of the table: value, drawing (the
%                        name of its file, '' for none), explain_tr and explain_en
%     css, js            the look and the script of the cards (cards.css, cards.js)
%   options is empty for a choice the table does not have.
%
%   uri = gbd.ui.choiceCards(id, drawing) is the drawing as a data URI for an <img>.
%   L = gbd.ui.choiceCards() is the whole table as a struct array, one element per row.
%
%   data/choices/choices.csv has a row per option: choice (the id of the input), value (one of
%   its choices), drawing (the name of a file of the folder, without .svg), explain_tr and
%   explain_en, no_drawing. The first sentence of an explanation says what the option is: the
%   page shows it alone under the field. A row without a value belongs to the choice as a whole:
%   its explanation is the note above the cards, its no_drawing the reason why the options have
%   none. A choice with this row alone, and a drawing in it, is shown by that one drawing and
%   its text (the letters of a datum). The name of an option is that of the lists
%   (gbd.ui.choiceName).
%   A drawing is an SVG of 160 x 100 with the line widths and the colours of the others and no
%   words in it; what differs between the options is blue, a load orange.
%   The cards of the materials have no files: their rows and drawings come from the material library
%   (gbd.mat.drawing), the drawing is named mat_<part>/<grade>.
%   Table, look and drawings are read once per MATLAB session.

persistent K drawings
folder = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'choices');
if isempty(K)
    T = gbd.lib.readLibrary(fullfile(folder, 'choices.csv'), {});
    for v = T.Properties.VariableNames
        T.(v{1}) = cellstr(fillmissing(T.(v{1}), 'constant', ""));
    end
    K.rows = [reshape(table2struct(T), 1, []), materials(T.Properties.VariableNames)];
    K.css = fileread(fullfile(folder, 'cards.css'), 'Encoding', 'UTF-8');
    K.js = fileread(fullfile(folder, 'cards.js'), 'Encoding', 'UTF-8');
    drawings = containers.Map();
end
if nargin == 0
    C = K.rows;
    return
end
if nargin > 1
    if ~isKey(drawings, drawing)
        if contains(drawing, '/')                % made from the values of the library
            at = split(drawing, '/');
            svg = gbd.mat.drawing(erase(at{1}, 'mat_'), at{2});
        else
            svg = fileread(fullfile(folder, [drawing '.svg']), 'Encoding', 'UTF-8');
        end
        drawings(drawing) = ['data:image/svg+xml;base64,' ...
            char(matlab.net.base64encode(unicode2native(svg, 'UTF-8')))];
    end
    C = drawings(drawing);
    return
end
mine = K.rows(strcmp({K.rows.choice}, id));
whole = mine(cellfun(@isempty, {mine.value}));
C = struct('id', id, 'note_tr', '', 'note_en', '', 'drawing', '', 'no_drawing', '', ...
    'options', rmfield(mine(~cellfun(@isempty, {mine.value})), {'choice', 'no_drawing'}), ...
    'css', K.css, 'js', K.js);
if ~isempty(whole)
    [C.note_tr, C.note_en] = deal(whole(1).explain_tr, whole(1).explain_en);
    [C.drawing, C.no_drawing] = deal(whole(1).drawing, whole(1).no_drawing);
end
end

function R = materials(names)
% The rows of the choices of materials: what the library says about each grade for the part.
say = @gbd.calc.shared.say;
C = gbd.mat.data('components');
U = gbd.mat.data('uses');
R = cell(0, numel(names));
for p = gbd.mat.inputs()
    c = C(C.id == p.part, :);
    a = say('materials_auto_card');
    note = strcat({char(c.decides_tr), char(c.decides_en)}, {' '}, say('materials_bars'));
    R(end + 1, :) = {p.id, '', '', note{:}, ''}; %#ok<AGROW>
    R(end + 1, :) = {p.id, 'auto', [p.id '/auto'], a{:}, ''}; %#ok<AGROW>
    for k = 1:numel(p.grades)
        u = U(U.component == p.part & U.grade == p.grades{k}, :);
        s = strcat(gbd.mat.proof(u), {' '}, cellstr([u.why_tr, u.why_en]), {' '}, ...
            cellstr([u.against_tr, u.against_en]));
        R(end + 1, :) = {p.id, p.values{k + 1}, [p.id '/' p.grades{k}], s{:}, ''}; %#ok<AGROW>
    end
end
R = reshape(cell2struct(R, names, 2), 1, []);
end
