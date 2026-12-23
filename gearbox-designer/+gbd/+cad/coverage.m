function K = coverage()
%COVERAGE What the CATIA models of a design hold and what they leave out.
%   K = gbd.cad.coverage() is a struct array for gbd.tools.CoverageTable: item_tr, item_en,
%   state ('supported', 'partial' or 'unsupported'), reason_tr, reason_en, and id. The texts
%   are the rows cadpages_cover_<id>_item and _reason of the dictionary.
%   An item that a page of its own brings is 'partial' until the class of that page is there,
%   with the text _later in the place of _reason.

rows = {
    'teeth',     'supported',   ''
    'root',      'partial',     ''
    'bodies',    'supported',   ''
    'edit',      'supported',   ''
    'bearings',  'partial',     ''
    'spline',    'partial',     ''
    'small',     'partial',     ''
    'material',  'supported',   'gbd.cad.writeMaterials'
    'lube',      'partial',     ''
    'assembly',  'supported',   'gbd.tools.cad.AssemblyPage'
    'motion',    'supported',   ''
    'clash',     'supported',   ''
    'export',    'supported',   'gbd.tools.cad.ExportPage'
    'drawings',  'supported',   'gbd.tools.cad.DrawingsPage'
    'notes3d',   'unsupported', ''
    'propholes', 'partial',     ''
    };
K = struct('id', {}, 'item_tr', {}, 'item_en', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {});
for k = 1:size(rows, 1)
    [id, state, needs] = rows{k, :};
    text = '_reason';
    if ~isempty(needs) && isempty(which(needs))
        [state, text] = deal('partial', '_later');
    end
    item = gbd.calc.shared.say(['cadpages_cover_' id '_item']);
    reason = gbd.calc.shared.say(['cadpages_cover_' id text]);
    K(k) = struct('id', id, 'item_tr', item{1}, 'item_en', item{2}, 'state', state, ...
        'reason_tr', reason{1}, 'reason_en', reason{2});
end
end
