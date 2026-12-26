function N = libraryNames(files)
%LIBRARYNAMES The places in files that name an engine of the library: T700, CT7, PT6 or T56.
%   N = libraryNames(files) reads the files of the cellstr files, a workbook sheet by sheet, and
%   looks at their names too. N is a 1xK struct array: text, the place with the words around
%   it, and file, the first file that has it. Tags, their attributes, pictures and binary files
%   are left out.
%
%   Shared helper of the tests (not a test itself).

seen = containers.Map();
for f = reshape(cellstr(files), 1, [])
    [~, name, ext] = fileparts(f{1});
    text = '';
    if any(strcmpi(ext, {'.html', '.m', '.csv', '.json', '.txt', '.CATScript', '.vbs', '.wsf', '.bat', '.svg', '.md', '.xml', '.dxf'}))
        text = fileread(f{1}, 'Encoding', 'UTF-8');
    elseif strcmpi(ext, '.xlsx')
        at = tempname;
        for x = reshape(unzip(f{1}, at), 1, [])
            if endsWith(x{1}, '.xml')
                text = [text fileread(x{1}, 'Encoding', 'UTF-8')]; %#ok<AGROW>
            end
        end
        rmdir(at, 's');
    end
    text = regexprep(text, {'base64,[A-Za-z0-9+/=\s]+', '<[^>]*>', '\s+'}, {'', ' ', ' '});
    for h = regexp(['(' name ext ')' text], '.{0,60}(?<![A-Za-z0-9+/=])(?:T700|CT7|PT6|T56)(?![0-9+/=]).{0,40}', 'match')
        t = strtrim(h{1});
        if ~isKey(seen, t)
            seen(t) = [name ext];
        end
    end
end
N = struct('text', seen.keys, 'file', seen.values);
end
