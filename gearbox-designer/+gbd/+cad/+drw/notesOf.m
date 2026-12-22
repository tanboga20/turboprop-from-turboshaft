function N = notesOf(part, T, lang)
%NOTESOF The general notes of the sheet of a part, a cellstr in lang ('tr' or 'en').
%   N = gbd.cad.drw.notesOf(part, T, lang): part with the fields of gbd.cad.drw.seatBearings, T
%   its proposals. They carry what the views do not: the unit, the chamfers and fillets, the wall of a housing, the
%   place of its bolt holes, the division of the pin holes, a surface the user gave other
%   tolerances than those like it, the splines, and that a size without a class has no tolerance.

val = @(name) part.params(strcmp({part.params.name}, name)).value;
has = @(name) any(strcmp({part.params.name}, name));
num = @(x) gbd.cad.drw.fmtValue(round(x, 3), lang);
N = {say('unit')};
if has('end_chamfer') || has('chamfer')
    name = 'end_chamfer';
    if has('chamfer')
        name = 'chamfer';
    end
    N{end + 1} = say('chamfer', num(val(name)));
end
if has('fillet')
    N{end + 1} = say('fillet', num(val('fillet')));
end
switch part.kind
    case 'carrier'
        N{end + 1} = say('pins', num(val('n_pins')));
        if has('post_w')
            N{end + 1} = say('posts', num(val('n_pins')));
        end
    case 'housing'
        N{end + 1} = say('wall', num(val('wall')));
        N{end + 1} = say('boss', num(2 * val('wall')));
        N{end + 1} = say('bolts', num(val('n_bolts')));
end
for s1 = part.surfaces(alikeSurfaces(part.surfaces, T) == 0)
    name = gbd.cad.drw.surfaceName(part, s1);
    N{end + 1} = say('other', name{1 + strcmp(lang, 'en')}, toleranceOf(s1.id)); %#ok<AGROW>
end
if ~isempty(part.gear)
    N{end + 1} = say('teeth');
end
if any(strcmp({part.surfaces.type}, 'spline_seat')) || any(strcmp({part.surfaces.on}, 'spline'))
    N{end + 1} = say('spline');
end
N{end + 1} = say('no_class');

    function s = toleranceOf(id)
        % the class, the frames and the roughness of a surface in words
        s = {T.fits(strcmp({T.fits.surfaceId}, id)).class};
        for f = T.frames(strcmp({T.frames.surfaceId}, id))
            c = cellsOf(f, lang);
            s{end + 1} = strjoin([{lower(gbd.ui.str(['choice_gdt_characteristic_' f.characteristic], lang))}, c(2:end)], ' '); %#ok<AGROW>
        end
        for f = T.surfaces(strcmp({T.surfaces.surfaceId}, id))
            s{end + 1} = ['Ra ' num(f.Ra)]; %#ok<AGROW>
        end
        s = strjoin(s, ', ');
    end

    function s = say(key, varargin)
        s = sprintf(gbd.ui.str(['drwsheet_note_' key], lang), varargin{:});
    end
end
