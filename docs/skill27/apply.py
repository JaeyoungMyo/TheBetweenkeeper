from pathlib import Path
import json,re,sys
D=Path(__file__).resolve().parent
L=json.loads((D/'layout.json').read_text());A=json.loads(Path('data/skills/skills.json').read_text(encoding='utf8'))['skills'];P=Path('scripts/ui/skill_panel.gd');s=P.read_text(encoding='utf8')
if {a['id']:[len(a['costs']),a['requires']] for a in A}!={k:v[3:] for k,v in L.items()}:raise ValueError('Skill graph changed')
if 'const NEW_BOOK' in s:sys.exit('Already applied')
def sub(pattern,out,count=1):
 global s
 s,n=re.subn(pattern,lambda _:out,s,flags=re.M)
 if n!=count:raise ValueError(pattern)
sub(r'^const POS := \{[^}]*\}', 'const NEW_BOOK := "res://art/ui/skill_book27/"\nconst POS := {\n'+''.join(f'\t"{k}": Vector2({v[0]}, {v[1]}),\n' for k,v in L.items())+'}')
sub(r'^const ICON_NUMBERS := \{[^}]*\}', 'const ICON_NUMBERS := '+json.dumps({k:v[2] for k,v in L.items()}))
sub(r'^\s*\t_plaque\("category".*246.*$', '',3)
sub('^func _build_headings.*$', 'func _build_headings() -> void:\n'+ '\n'.join(f'\t_plaque("category", Vector2({208+i*200}, 262), Vector2(180, 36), "{z}", 18)' for i,z in enumerate(['이동 · 탐색','긴급 · 생존','보관 · 정리','자동화 · 경영'])))
for z in ['"node%02d.png"','"selected.png"','"empty.png"','"filled.png"','state + ".png"']:s=s.replace('BOOK + '+z,'NEW_BOOK + '+z)
sub(r'^\tvar file := NEW_BOOK.*$', '\tvar file := NEW_BOOK + "node%02d.png" % ICON_NUMBERS[id]')
sub(r'^\treturn 60.0 if ICON_NUMBERS.*$', '\treturn 64.0');s=s.replace('return 98.0','return 88.0').replace('mid_y = 198.0','mid_y = 226.0').replace('0.6 + 13.0','0.6 + 9.0')
sub(r'^\t\t_links.draw_polyline.*$', '''\t\tif id in ["sell_auto", "reroll_free"]:
			var lane := 705.0 if id == "sell_auto" else 911.0
			points = PackedVector2Array([a, Vector2(a.x, mid_y), Vector2(lane, mid_y), Vector2(lane, b.y), b])
		_links.draw_polyline(points, LINE_ON if MetaService.requirement_met(id) else LINE_OFF, 2.75, true)''')
sub(r'^\t\tvar state := "learned".*$', '''\t\tvar state := "learned" if lv > 0 else ("available" if unlocked else "locked")
		if lv >= _skill(id)["costs"].size():
			state = "max"''');sub(r'^\t_d_icon.texture = .*$', '\t_d_icon.texture = _icon(id)')
B=D/'skill_panel.gd.bak'
if '--write' in sys.argv:
 if B.exists():raise ValueError('Backup exists')
 B.write_bytes(P.read_bytes());P.write_text(s,encoding='utf8')
else:print('Dry run OK. Add --write to apply.')
