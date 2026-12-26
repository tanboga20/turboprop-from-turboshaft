function T = commands()
%COMMANDS The commands of the drawing workspace and the words that call them.
%   T = gbd.sketch.commands() is a Kx2 cell array: the name of the command and its words, a
%   cellstr, the shortest first: Turkish and English ones and those a CATIA user knows
%   (Profile, Corner, Quick Trim, Mirror, ...). gbd.sketch.parseCommand takes them in small
%   or capital letters, with or without the marks of ç, ğ, ı, ö, ş and ü. The names of the
%   operations are those of gbd.sketch.apply.

T = {
    'line', {'l', 'çizgi', 'line'}
    'polyline', {'pl', 'çoklu çizgi', 'çokluçizgi', 'polyline', 'profil', 'profile'}
    'rectangle', {'rec', 'dikdörtgen', 'rectangle'}
    'polygon', {'pol', 'çokgen', 'polygon'}
    'circle', {'c', 'daire', 'çember', 'circle'}
    'arc', {'a', 'yay', 'arc'}
    'curve', {'spl', 'eğri', 'curve', 'spline'}
    'point', {'po', 'nokta', 'point'}
    'hatch', {'h', 'tara', 'tarama', 'hatch'}
    'trim', {'tr', 'kırp', 'trim', 'quick trim'}
    'extend', {'ex', 'uzat', 'extend'}
    'offset', {'o', 'ötele', 'offset'}
    'fillet', {'f', 'yuvarlat', 'radyüs', 'fillet', 'köşe', 'corner'}
    'chamfer', {'ch', 'pah', 'chamfer'}
    'split', {'br', 'böl', 'split', 'break'}
    'join', {'j', 'birleştir', 'join'}
    'explode', {'x', 'patlat', 'explode'}
    'move', {'m', 'taşı', 'move', 'translate'}
    'copy', {'co', 'kopyala', 'copy'}
    'rotate', {'ro', 'döndür', 'rotate'}
    'mirror', {'mi', 'aynala', 'mirror', 'symmetry'}
    'scale', {'sc', 'ölçekle', 'scale'}
    'array_rect', {'ar', 'dizi', 'dikdörtgen dizi', 'array', 'rectangular pattern'}
    'array_polar', {'ap', 'dairesel dizi', 'polar array', 'circular pattern'}
    'erase', {'e', 'sil', 'erase', 'delete'}
    'dim', {'d', 'ölçü', 'dimension', 'constraint'}
    'dim_linear', {'dli', 'doğrusal', 'linear'}
    'dim_aligned', {'dal', 'hizalı', 'aligned'}
    'dim_radius', {'dra', 'yarıçap', 'radius'}
    'dim_diameter', {'ddi', 'çap', 'diameter'}
    'dim_angle', {'dan', 'açı', 'angle'}
    'text', {'t', 'yazı', 'text'}
    'leader', {'le', 'kılavuz', 'leader'}
    'gdt', {'tol', 'gdt', 'çerçeve', 'frame'}
    'datum', {'dat', 'datum', 'referans'}
    'surface', {'su', 'yüzey', 'pürüzlülük', 'surface', 'roughness'}
    'block', {'b', 'blok', 'block'}
    'insert', {'i', 'yerleştir', 'insert'}
    'constrain', {'con', 'kısıt', 'constrain'}
    'layer', {'la', 'katman', 'layer'}
    'select', {'se', 'seç', 'select'}
    'info', {'li', 'bilgi', 'info', 'measure'}
    'fit', {'z', 'sığdır', 'fit', 'fit all in'}
    'ortho', {'or', 'ortho', 'dik mod'}
    'snap', {'os', 'yakala', 'snap'}
    'undo', {'u', 'geri', 'geri al', 'undo'}
    'redo', {'re', 'yinele', 'redo'}
    'close', {'cl', 'kapat', 'close'}
    'cancel', {'esc', 'iptal', 'cancel'}
    };
end
