import re,sys
src=open(sys.argv[1],encoding='utf8').read()
intro={};foes={}
order=[]
for l in src.splitlines():
    c=[x.strip() for x in l.strip().strip('|').split('|')]
    if len(c)==3 and c[0] in ('first','graveyard','anthill','wolf','mushroom','plains','harbor','clocktower','mountain','abyss','dawn'):
        intro[c[0]]=(c[1],c[2]);order.append(c[0])
    if len(c)==4 and c[0] in intro and c[1]!='방':
        foes.setdefault(c[0],[]).append((c[1],c[2],c[3]))
BOSS={"skeleton_captain","ant_queen","wolf_alpha","mushroom_lord","orc_chief","nol_captain","clock_keeper","dragon_king","abyss_being","dawn_guardian"}
def q(s): return '"'+s.replace('"','\\"')+'"'
out=['// Generated from docs/game/10 section 4 (tools/gen_rooms.py). Room order = the book pages.','import Foundation','','extension CodexBook {','    static let rooms: [CodexRoom] = [']
for r in order:
    name,desc=intro[r]
    out.append(f'        CodexRoom(id: {q(r)}, name: {q(name)}, intro: {q(desc)}, foes: [')
    for fid,fname,note in foes[r]:
        if note=='기존 일지 사용': out.append(f'            CodexBook.legacyFoe({q(fid)}),')
        else: out.append(f'            CodexEntry(id: {q(fid)}, name: {q(fname)}, role: {q("보스" if fid in BOSS else "")}, note: {q(note)}, wish: "", farewell: "", tip: "", partner: ""),')
    out.append('        ]),')
out+=['    ]','}']
print('\n'.join(out))
