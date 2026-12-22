function img = figureImage(D, k, lang)
%FIGUREIMAGE The figure of FEA (T700) item k as an image for its card.
%   img = gbd.fea.figureImage(D, k, lang)    D of gbd.fea.load, lang 'tr' or 'en'
%
%   img is struct('src', 'data:image/png;base64,...', 'width', pixels of the PNG), as
%   the image of gbd.report.entryHtml, or [] when the item has no figure ('none'). A PNG
%   of the set is that of the language (D.items.png_tr or png_en); an 'app-drawn' figure
%   is drawn by gbd.fea.drawFigure into a temporary file, read and deleted.

gbd.ui.str(lang);                                       % gbd:ui:lang for another language
item = D.items(k, :);
switch item.figure
    case "none"
        img = [];
        return
    case "app-drawn"
        file = [tempname '.png'];
        cleaner = onCleanup(@() deleteIfThere(file)); %#ok<NASGU> the file goes when done
        gbd.fea.drawFigure(char(item.id), D, lang, file);
    otherwise
        file = char(item.(['png_' char(lang)]));
end
fid = fopen(file, 'r');
if fid < 0
    error('gbd:fea:data', 'items.csv, %s, figure: %s cannot be read.', item.id, file);
end
bytes = fread(fid, Inf, '*uint8');
fclose(fid);
info = imfinfo(file);
img = struct('src', ['data:image/png;base64,' matlab.net.base64encode(bytes)], 'width', info.Width);
end

function deleteIfThere(file)
if isfile(file)
    delete(file);
end
end
