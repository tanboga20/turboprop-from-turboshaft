function c = gdt()
%GDT The cases of the geometric tolerance calculator for CalcSuiteTest (see its header).

form = struct('gdt_characteristic', 'flatness', 'gdt_zone', 'width', 'gdt_modifier', 'none', ...
    'gdt_datum1', 'none', 'gdt_datum2', 'none', 'gdt_feature', 'surface', 'gdt_dev_mm', 0.2);
c.findings = {
    struct('gdt_d_mm', 10.2), {'size'}, 'finding', {'gdt_size'}
    struct('gdt_dx_mm', 0.2), {'deviation'}, 'finding', {'gdt_deviation'}
    form, {'deviation'}, 'finding', {'gdt_deviation'}
    struct('gdt_datum1', 'none', 'gdt_datum2', 'none'), {'deviation'}, 'not_evaluated', {'gdt_datum_needed'}
    };
c.modes = {'gdt_characteristic', 'gdt_zone', 'gdt_modifier', 'gdt_feature'};
end
