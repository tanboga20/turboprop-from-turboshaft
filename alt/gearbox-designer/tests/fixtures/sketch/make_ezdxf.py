"""Writes ezdxf.dxf, the drawing of another program that SketchOutputTest reads.
   python make_ezdxf.py ezdxf.dxf          (pip install ezdxf)
Units are inches, so every size has to come back 25.4 times as large in mm."""
import sys
import ezdxf
from ezdxf import units

doc = ezdxf.new('R2010', setup=True)
doc.units = units.IN
doc.header['$LTSCALE'] = 0.37
doc.layers.add('GOVDE', color=5)
doc.layers.add('EKSEN', color=1, linetype='CENTER', lineweight=18).lock()
doc.layers.add('GIZLI', color=3).off()
m = doc.modelspace()
on = {'layer': 'GOVDE'}
m.add_line((0, 0), (4, 0), dxfattribs=on)
m.add_circle((2, 1), 0.5, dxfattribs=on)
m.add_circle((6, 1), 0.25, dxfattribs={'layer': 'GOVDE', 'extrusion': (0, 0, -1)})
m.add_arc((2, 1), 1, 350, 10, dxfattribs={'layer': 'EKSEN'})
m.add_lwpolyline([(0, 2, 0), (2, 2, 1), (2, 3, 0), (0, 3, 1)], format='xyb', close=True, dxfattribs=on)
m.add_ellipse((6, 2), major_axis=(2, 0), ratio=0.5, dxfattribs=on)
m.add_open_spline([(0, 5), (1, 6), (2, 4), (3, 5)], degree=3, dxfattribs=on)
b = doc.blocks.new('Delik', base_point=(1, 1))
b.add_circle((1, 1), 0.1)
m.add_blockref('Delik', (8, 1), dxfattribs={'xscale': 2, 'yscale': 2, 'rotation': 30, 'layer': 'GOVDE'})
m.add_blockref('Delik', (9, 1), dxfattribs={'xscale': -1, 'yscale': 1, 'layer': 'GOVDE'})
m.add_blockref('Delik', (10, 1), dxfattribs={'xscale': 3, 'yscale': 1, 'layer': 'GOVDE'})
m.add_text('Göbek %%c40', height=0.2, dxfattribs=on).set_placement((0, 8))
m.add_text('dik yazı', height=0.2, rotation=90, dxfattribs=on).set_placement((3, 8))
m.add_mtext(r'{\fArial|b0|i0;birinci satır}\Pikinci %%p0,1', dxfattribs={'layer': 'GOVDE', 'char_height': 0.2, 'insert': (5, 8)})
h = m.add_hatch(color=8, dxfattribs={'layer': 'GIZLI'})
h.set_pattern_fill('ANSI31', scale=0.1)
h.paths.add_polyline_path([(4, 4), (5, 4), (5, 5), (4, 5)], is_closed=True)
h.paths.add_edge_path().add_arc((4.5, 4.5), 0.2, 0, 360)
m.add_linear_dim(base=(2, -1), p1=(0, 0), p2=(4, 0), dxfattribs=on).render()
m.add_3dface([(0, 0, 0), (1, 0, 0), (1, 1, 1), (0, 1, 1)])
doc.saveas(sys.argv[1])
