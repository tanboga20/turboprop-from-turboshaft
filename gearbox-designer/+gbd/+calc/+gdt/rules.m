function R = rules()
%RULES The frame rules of the fourteen geometric characteristics.
%   R = gbd.calc.gdt.rules() reads data/drawing/frame_rules.csv, one row (all strings)
%   per characteristic, in the order of the page:
%     characteristic  "straightness" ... "total_runout" (its name in the dictionary)
%     category        "form", "profile", "orientation", "location" or "runout"
%     symbol          its symbol as a character
%     datum           "forbidden", "required" or "optional"
%     size_modifier   "allowed" (M or L, on a feature of size only) or "forbidden"
%     standard        "ISO", the system the rules follow
%     source_tr, source_en, source_url, read_date   the public pages the rule was read
%                     from (several addresses separated by " | ") and the date read
%     zone            "dia" (a diameter always), "width" or "both"
%   The file is read once and kept for the MATLAB session ('clear functions' reads it
%   again).

persistent cached
if isempty(cached)
    root = fileparts(fileparts(fileparts(fileparts(mfilename('fullpath')))));
    cached = gbd.lib.readLibrary(fullfile(root, 'data', 'drawing', 'frame_rules.csv'), {});
end
R = cached;
end
