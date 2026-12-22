function R = rules(folder)
%RULES The rule files of the drawings, checked.
%   R = gbd.cad.drw.rules()         the files of data/drawing
%   R = gbd.cad.drw.rules(folder)   those of another folder (fixtures of the tests)
%
%   A tolerance, a datum or a roughness is proposed only by a row of these files; a surface
%   without a row gets none. Tables of strings; an empty cell is "". Every row has an id
%   (the ruleId of a proposal), version, source_tr, source_en, source_url and read_date; a
%   source is a document with its subject, "önceki çalışmanın seçimi: ..." / "choice of the
%   earlier study: ..." or "uygulamanın varsayımı: ..." / "app assumption: ...".
%
%   R.fits     tolerance classes to ISO 286
%     role          "proposal", or "option": a class the user may choose instead
%     part_kind     see R.gdt
%     surface_type  a type of part.surfaces
%     bearing       "ball", "roller" or "qj", a four-point contact ball bearing (where no row
%                   has it, those of "ball" hold); "" for all or no bearing
%     load          "light" (P/C <= 0.05), "normal" (<= 0.10), "heavy", "" for all, as in
%                   gbd.calc.fits.seat, which takes the normal load where it is not known
%                   and where a heavy one has no row
%     d_over, d_upto  the diameter range [mm] (numbers), d_over < d <= d_upto
%     condition     "rotating_inner", "stationary_inner", "stationary_outer",
%                   "rotating_outer" (the load as the ring sees it), "press", "centering", "any"
%     class         the class. A row of the file with bearing_seats here stands for the rows
%                   of data/bearing_seats.csv of its bearing and condition: R.fits has these,
%                   with the ids <id>_<load>_<d_upto>
%     explain_tr, explain_en   where the class is used and why
%   R.gdt      datums, frames and classes
%     part_kind     the kind of gbd.cad.drw.ruleKind, "" for every part with the surface
%     pick          which surfaces of the type: "all"; "first" of the part's list; "ends",
%                   the first and the last along z; "on_axis" and "off_axis", with their
%                   center on the axis of the part or beside it; "id:<id>" that surface.
%                   A datum on_axis is the first one. A surface takes no frame that refers to
%                   the datum it is itself.
%     value_rule    "datum": the feature is the datum value_arg ("A", or "A-B" for the common
%                     axis of the two ends)
%                   "fixed": value_arg [mm]
%                   "it_fraction": value_arg such as "IT5/2" (gbd.std.iso286.it) at the
%                     size value_at: "surface" its own diameter, "seat" that of the bearing
%                     seat beside it, "gear" the reference diameter of the gear, "face" the
%                     largest size of a flange, plate or joint face, "distance" that of its
%                     axis from the axis of the part, "length" its length along z
%                   "gear_runout": gbd.cad.drw.gearRunout for the class of the row value_arg
%                   "gear_class": ISO 1328-1 class value_arg, for the gear data table
%                   "spline_class": ISO 4156-1 class value_arg, for a note; the rows of a gear
%                     or a carrier are for its bore on a splined shaft
%     characteristic, zone ("dia" or "width"), modifier ("", "mmc" or "lmc")   of a frame,
%                   "" in the rows that are none (datum, gear_class, spline_class)
%     datums        the datums of the frame in order, "A-B" a common one, "A|B" two; the
%                   letters are those of the datum rows of the same part_kind
%     condition     "rolling": only where rolling elements run on the surface
%   R.surface  roughness: Ra_um [µm] (number) by part_kind, surface_type, d_over, d_upto,
%              grade of the class of the surface ("IT6", "" for any) and condition;
%              process_tr, process_en
%   R.frame    one row per characteristic (gbd.calc.gdt.rules describes it): datum says
%              whether it needs one; measure_tr, measure_en how it is measured
%   R.sheet    constants of the sheet: id, value (number), unit; R.mm.<id> is the value,
%              R.scales the scale series from the largest
%   R.versions change record of the files; R.version, that of its last row, goes on the sheet
%   R.standard "ISO" or "ASME", the frame standard, one for all of R.frame
%
%   Error gbd:drw:rules names the file, the line and the field of a bad row.

persistent kept
data = fullfile(fileparts(fileparts(fileparts(fileparts(mfilename('fullpath'))))), 'data');
if nargin == 0
    folder = fullfile(data, 'drawing');
end
names = {'fits', 'gdt', 'surface', 'frame_rules', 'sheet', 'rules_version'};
files = [fullfile(char(folder), strcat(names, '.csv')), {fullfile(data, 'bearing_seats.csv')}];
key = strjoin(cellfun(@stamp, files, 'UniformOutput', false), '|');
if isempty(kept)
    kept = containers.Map();
end
if isKey(kept, key)
    R = kept(key);
    return
end

R.frame = frameRules(folder);
R.standard = char(R.frame.standard(1));
R.fits = fitRules(folder, files{end});
R.gdt = gdtRules(folder, R.frame);
R.surface = surfaceRules(folder);
[R.sheet, R.mm, R.scales] = sheetRules(folder);
R.versions = readRules(folder, 'rules_version', {'file', 'version', 'date', 'change_tr', 'change_en'});
R.version = char(R.versions.version(end));
kept(key) = R;
end

% ---- the files

function T = frameRules(folder)
name = 'frame_rules';
T = readRules(folder, name, {'characteristic', 'category', 'symbol', 'datum', 'size_modifier', ...
    'standard', 'source_tr', 'source_en', 'zone'});
noRepeat(T, name, 'characteristic');
oneOf(T, name, 'category', ["form", "profile", "orientation", "location", "runout"]);
oneOf(T, name, 'datum', ["forbidden", "required", "optional"]);
oneOf(T, name, 'size_modifier', ["allowed", "forbidden"]);
oneOf(T, name, 'zone', ["dia", "width", "both"]);
oneOf(T, name, 'standard', ["ISO", "ASME"]);
check(T.standard == T.standard(1), name, 'standard', 'is not the one of the first row');
for lang = {'tr', 'en'}
    T.(['measure_' lang{1}]) = arrayfun(@(c) string(gbd.ui.str("gdt_measure_" + c, lang{1})), T.characteristic);
end
end

function T = fitRules(folder, seats)
name = 'fits';
T = readRules(folder, name, {'id', 'version', 'role', 'part_kind', 'surface_type', 'bearing', 'load', ...
    'd_over', 'd_upto', 'condition', 'class', 'explain_tr', 'explain_en', 'source_tr', 'source_en', ...
    'source_url', 'read_date'});
noRepeat(T, name, 'id');
place(T, name);
oneOf(T, name, 'role', ["proposal", "option"]);
oneOf(T, name, 'bearing', ["", "ball", "roller", "qj"]);
oneOf(T, name, 'load', ["", "light", "normal", "heavy"]);
oneOf(T, name, 'condition', ["rotating_inner", "stationary_inner", "stationary_outer", ...
    "rotating_outer", "press", "centering", "any"]);
T = diameters(T, name);
link = T.class == "bearing_seats";
check(~link | (ismember(T.bearing, ["ball", "roller"]) & T.load == "" & contains(T.condition, "_")), name, 'class', ...
    'bearing_seats needs a bearing, no load and the condition of a ring');
check(link | arrayfun(@isClass, T.class), name, 'class', 'is no ISO 286 tolerance class');
T = expandSeats(T, seats);
end

function T = expandSeats(T, file)
% The rows with bearing_seats as class replaced by those of data/bearing_seats.csv.
B = gbd.lib.readLibrary(file, {'d_lo', 'd_hi'});
parts = cell(1, height(T));
for k = 1:height(T)
    parts{k} = T(k, :);
    if T.class(k) ~= "bearing_seats"
        continue
    end
    c = split(T.condition(k), "_");
    sides = struct('inner', "bore", 'outer', "outside");
    b = B(B.side == sides.(c(2)) & B.load == c(1) & B.type == T.bearing(k), :);
    b = b(b.d_lo < T.d_upto(k) & T.d_over(k) < b.d_hi, :);
    p = repmat(T(k, :), height(b), 1);
    p.load = b.level;
    p.d_over = max(b.d_lo, T.d_over(k));
    p.d_upto = min(b.d_hi, T.d_upto(k));
    p.class = b.class;
    p.source_url = b.source_url;
    p.read_date = b.read_date;
    p.id = p.id + "_" + b.level + "_" + string(b.d_hi);
    parts{k} = p;
end
T = vertcat(parts{:});
end

function T = gdtRules(folder, F)
name = 'gdt';
T = readRules(folder, name, {'id', 'version', 'part_kind', 'surface_type', 'pick', 'characteristic', ...
    'zone', 'value_rule', 'value_arg', 'value_at', 'datums', 'modifier', 'condition', 'explain_tr', ...
    'explain_en', 'source_tr', 'source_en', 'source_url', 'read_date'});
noRepeat(T, name, 'id');
place(T, name);
check(ismember(T.pick, ["all", "first", "ends", "on_axis", "off_axis"]) | ...
    ~cellfun(@isempty, regexp(cellstr(T.pick), '^id:\w+$', 'once')), name, 'pick', 'is no way to pick surfaces');
oneOf(T, name, 'value_rule', ["datum", "fixed", "it_fraction", "gear_runout", "gear_class", "spline_class"]);
oneOf(T, name, 'modifier', ["", "mmc", "lmc"]);
oneOf(T, name, 'condition', ["", "rolling"]);

isFrame = ismember(T.value_rule, ["fixed", "it_fraction", "gear_runout"]);
for f = {'characteristic', 'zone', 'datums', 'modifier'}
    check(isFrame | T.(f{1}) == "", name, f{1}, 'belongs to a frame only');
end
[known, row] = ismember(T.characteristic, F.characteristic);
check(~isFrame | known, name, 'characteristic', 'is not in frame_rules.csv');
row(~isFrame) = 1;
check(~isFrame | ismember(T.zone, ["dia", "width"]) & (F.zone(row) == "both" | F.zone(row) == T.zone), ...
    name, 'zone', 'does not fit the characteristic');
check(~isFrame | F.datum(row) ~= "forbidden" | T.datums == "", name, 'datums', 'are not allowed for the characteristic');
check(~isFrame | F.datum(row) ~= "required" | T.datums ~= "", name, 'datums', 'are needed for the characteristic');
check(~isFrame | F.size_modifier(row) == "allowed" | T.modifier == "", name, 'modifier', ...
    'is not allowed for the characteristic');
letter = '[A-HJ-NPR-Z]';
one = [letter '(-' letter ')?'];
is = @(pattern) ~cellfun(@isempty, regexp(cellstr(T.value_arg), ['^' pattern '$'], 'once'));
check(T.datums == "" | ~cellfun(@isempty, regexp(cellstr(T.datums), ['^' one '(\|' one '){0,2}$'], 'once')), ...
    name, 'datums', 'are no datum letters in order');

rule = T.value_rule;
check(rule ~= "datum" | is(one), name, 'value_arg', 'is no datum letter');
check(rule ~= "fixed" | str2double(T.value_arg) > 0, name, 'value_arg', 'is no tolerance above zero');
check(rule ~= "it_fraction" | is('IT([1-9]|1[0-8])(/[1-9])?'), name, 'value_arg', 'is no ISO 286 grade or part of one');
check(rule ~= "gear_class" | is('([1-9]|1[01])'), name, 'value_arg', 'is no ISO 1328-1 class (1 to 11)');
check(rule ~= "gear_runout" | ismember(T.value_arg, T.id(rule == "gear_class")), name, 'value_arg', ...
    'is not the id of a gear_class row');
check(rule ~= "spline_class" | is('\d{1,2}[a-zA-Z]{1,2}'), name, 'value_arg', 'is no ISO 4156-1 class');
places = ["surface", "seat", "gear", "face", "distance", "length"];
check((rule == "it_fraction") == ismember(T.value_at, places) & (rule == "it_fraction" | T.value_at == ""), ...
    name, 'value_at', ['goes with it_fraction: ' char(strjoin(places, ', '))]);
end

function T = surfaceRules(folder)
name = 'surface';
T = readRules(folder, name, {'id', 'version', 'part_kind', 'surface_type', 'd_over', 'd_upto', 'grade', ...
    'condition', 'Ra_um', 'process_tr', 'process_en', 'source_tr', 'source_en', 'source_url', 'read_date'});
noRepeat(T, name, 'id');
place(T, name);
oneOf(T, name, 'grade', ["", "IT" + (1:18)]);
oneOf(T, name, 'condition', ["", "rolling"]);
T = diameters(T, name);
T.Ra_um = number(T, name, 'Ra_um', NaN);
check(T.Ra_um > 0, name, 'Ra_um', 'is no roughness above zero');
end

function [T, mm, scales] = sheetRules(folder)
name = 'sheet';
T = readRules(folder, name, {'id', 'value', 'unit', 'source_tr', 'source_en', 'source_url', 'read_date'});
noRepeat(T, name, 'id');
check(arrayfun(@(s) isvarname(char(s)), T.id), name, 'id', 'is no name');
T.value = number(T, name, 'value', NaN);
check(T.value > 0, name, 'value', 'is no number above zero');
mm = cell2struct(num2cell(T.value), cellstr(T.id), 1);
scales = sort(T.value(startsWith(T.id, "scale_")), 'descend').';
end

% ---- the checks

function T = readRules(folder, name, columns)
% The table of a file, all text without missing cells; its columns and its sources are there.
file = fullfile(char(folder), [name '.csv']);
if ~isfile(file)
    error('gbd:drw:rules', 'The rule file %s.csv is not in %s.', name, char(folder));
end
T = gbd.lib.readLibrary(file, {});
lost = setdiff(columns, T.Properties.VariableNames, 'stable');
if ~isempty(lost)
    error('gbd:drw:rules', '%s.csv, line 1: the column %s is not there.', name, lost{1});
elseif height(T) == 0
    error('gbd:drw:rules', '%s.csv, line 2: the file has no row.', name);
end
for v = T.Properties.VariableNames
    T.(v{1})(ismissing(T.(v{1}))) = "";
end
needed = {'id', 'version', 'file', 'date', 'source_tr', 'source_en', 'explain_tr', 'explain_en'};
for f = intersect(columns, needed, 'stable')
    check(strlength(strtrim(T.(f{1}))) > 0, name, f{1}, 'is empty');
end
end

function check(ok, name, field, why)
% Error gbd:drw:rules for the first row that is not ok; the header is line 1 of the file.
bad = find(~ok, 1);
if ~isempty(bad)
    error('gbd:drw:rules', '%s.csv, line %d, %s: %s.', name, bad + 1, field, why);
end
end

function oneOf(T, name, field, allowed)
check(ismember(T.(field), allowed), name, field, "is none of " + strjoin(allowed(allowed ~= ""), ', '));
end

function noRepeat(T, name, field)
[~, first] = unique(T.(field), 'stable');
check(ismember((1:height(T)).', first), name, field, 'is there already');
end

function place(T, name)
% The part kind and the surface type of a row.
oneOf(T, name, 'part_kind', ["", "gear", "gear_shaft", "ring", "shaft", "pin", "carrier", "housing"]);
oneOf(T, name, 'surface_type', ["bearing_seat_shaft", "bearing_seat_housing", "gear_bore", "gear_teeth", ...
    "gear_face", "shoulder", "seat", "pin_seat", "pin_bore", "raceway", "spline_seat", "flange_face", ...
    "joint_face", "outer_seat", "ring_seat"]);
end

function T = diameters(T, name)
% The diameter range of a row in mm; an empty end is open.
T.d_over = number(T, name, 'd_over', 0);
T.d_upto = number(T, name, 'd_upto', Inf);
check(T.d_over >= 0 & T.d_over < T.d_upto, name, 'd_upto', 'is not above d_over');
end

function x = number(T, name, field, blank)
% The numbers of a column, blank for an empty cell.
x = str2double(T.(field));
check(~isnan(x) | T.(field) == "", name, field, 'is no number');
x(T.(field) == "") = blank;
end

function ok = isClass(cls)
try
    gbd.std.iso286.parseClass(cls);
    ok = true;
catch
    ok = false;
end
end

function s = stamp(file)
% The file with its time of last change and size, so that a changed file is read again.
f = java.io.File(file);
s = sprintf('%s %d %d', file, f.lastModified(), f.length());
end
