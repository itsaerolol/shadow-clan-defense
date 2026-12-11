"""Builds the Shadow Clan Defense HUD (HTML/CSS, own icons as inline SVG) and screenshots it with headless Chrome.
usage: python hud.py match <clean_render.png> <labels.json> <out.png>
       python hud.py lobby <lobby_bg.png> <out.png>"""
import sys, os, json, glob, subprocess, html
HERE = os.path.dirname(os.path.abspath(__file__))
CHROME = (glob.glob(os.path.expanduser('~/AppData/Local/ms-playwright/chromium_headless_shell-*/*/chrome-headless-shell.exe')) or
          glob.glob(os.path.expanduser('~/AppData/Local/ms-playwright/chromium-*/*/chrome.exe')))[-1]
FONT = lambda f: 'file:///' + (HERE + '/fonts/' + f).replace('\\', '/')
IMG = lambda f: 'file:///' + os.path.join(HERE, f).replace('\\', '/')

ELEM = dict(fire='#ff8a2b', wind='#27d3c1', earth='#e8a83a', water='#3b9bff', shade='#a05bff')
UNITS = [('fire', 'Kaen', 300, 'COMMON'), ('wind', 'Kaze', 450, 'RARE'), ('earth', 'Iwa', 550, 'COMMON'), ('water', 'Mizu', 400, 'RARE'), ('shade', 'Kage', 650, 'EPIC')]
RAR = dict(COMMON='#c9ced8', RARE='#5db4ff', EPIC='#c28bff')

CSS = """
@font-face{font-family:'Luckiest Guy';src:url('@@F1@@');}
@font-face{font-family:'Fredoka';font-weight:600;src:url('@@F2@@');}
@font-face{font-family:'Fredoka';font-weight:700;src:url('@@F3@@');}
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:1920px;height:1080px;overflow:hidden;background:#000;font-family:'Fredoka',sans-serif;font-weight:600;color:#fff}
.bg{position:absolute;inset:0;width:1920px;height:1080px;object-fit:cover}
.abs{position:absolute}
.d{font-family:'Luckiest Guy',sans-serif;font-weight:400;letter-spacing:.5px}
.st{-webkit-text-stroke:var(--sw,4px) rgba(20,16,28,.85);paint-order:stroke fill;text-shadow:0 2px 0 rgba(10,6,16,.35)}
svg{display:block}
.ic{fill:none;stroke:currentColor;stroke-width:2.2;stroke-linecap:round;stroke-linejoin:round}
.panel{background:linear-gradient(180deg,rgba(40,46,70,.62),rgba(20,24,40,.7));border:2px solid rgba(255,255,255,.16);border-radius:16px;box-shadow:0 8px 24px rgba(0,0,0,.45)}
"""

SYMBOLS = """
<svg width="0" height="0" style="position:absolute"><defs>
<symbol id="i-coin" viewBox="0 0 32 32"><circle cx="16" cy="16" r="14" fill="#f4b928" stroke="#7a4a0c" stroke-width="2.4"/><circle cx="16" cy="16" r="10" fill="none" stroke="#ffe27a" stroke-width="1.6"/><rect x="12.5" y="12.5" width="7" height="7" rx="1" fill="#7a4a0c"/><path d="M8 10 A10 10 0 0 1 14 6" stroke="#fff7c8" stroke-width="2" fill="none" stroke-linecap="round"/></symbol>
<symbol id="i-sword" viewBox="0 0 24 24"><path class="ic" d="M5 19 L16 8 M14 5 L19 5 L19 10 L8 21 L3 21 L3 16 Z M7 14 L10 17"/></symbol>
<symbol id="i-range" viewBox="0 0 24 24"><circle class="ic" cx="12" cy="12" r="8.5"/><path class="ic" d="M12 1.5 V7 M12 17 V22.5 M1.5 12 H7 M17 12 H22.5"/><circle cx="12" cy="12" r="1.6" fill="currentColor"/></symbol>
<symbol id="i-clock" viewBox="0 0 24 24"><circle class="ic" cx="12" cy="13" r="8"/><path class="ic" d="M12 8.5 V13 L15 15 M9.5 2.5 H14.5"/></symbol>
<symbol id="i-gate" viewBox="0 0 32 32"><path d="M2 8 Q16 4 30 8 L28 11 H4 Z" fill="#c9302c" stroke="#14101c" stroke-width="1.8" stroke-linejoin="round"/><rect x="6" y="13" width="20" height="3" fill="#e9504a" stroke="#14101c" stroke-width="1.6"/><rect x="8" y="11" width="3.6" height="18" fill="#c9302c" stroke="#14101c" stroke-width="1.6"/><rect x="20.4" y="11" width="3.6" height="18" fill="#c9302c" stroke="#14101c" stroke-width="1.6"/></symbol>
<symbol id="i-star" viewBox="0 0 32 32"><path d="M16 2 L19.5 12.5 L30 16 L19.5 19.5 L16 30 L12.5 19.5 L2 16 L12.5 12.5 Z" fill="currentColor" stroke="#14101c" stroke-width="1.8" stroke-linejoin="round"/><circle cx="16" cy="16" r="3" fill="#14101c"/></symbol>
<symbol id="i-emblem" viewBox="0 0 40 40"><circle cx="20" cy="20" r="18" fill="#1a1530" stroke="#e8a83a" stroke-width="2.4"/><path d="M26 8 A13 13 0 1 0 26 32 A10 10 0 1 1 26 8 Z" fill="#e8d9a8"/><path d="M27 16 L28.6 20 L33 20.4 L29.6 23.2 L30.8 27.6 L27 25 L23.2 27.6 L24.4 23.2 L21 20.4 L25.4 20 Z" fill="#ff8a2b"/></symbol>
<symbol id="i-x" viewBox="0 0 24 24"><path d="M5 5 L19 19 M19 5 L5 19" stroke="#fff" stroke-width="4.4" stroke-linecap="round"/></symbol>
<symbol id="i-menu" viewBox="0 0 24 24"><path class="ic" d="M4 7 H20 M4 12 H20 M4 17 H20"/></symbol>
<symbol id="i-gear" viewBox="0 0 24 24"><circle class="ic" cx="12" cy="12" r="3.2"/><path class="ic" d="M12 2.5 V5 M12 19 V21.5 M2.5 12 H5 M19 12 H21.5 M5.3 5.3 L7 7 M17 17 L18.7 18.7 M5.3 18.7 L7 17 M17 7 L18.7 5.3"/></symbol>
<symbol id="i-sound" viewBox="0 0 24 24"><path class="ic" d="M4 9 H8 L13 5 V19 L8 15 H4 Z M16.5 9 Q19 12 16.5 15"/></symbol>
<symbol id="i-run" viewBox="0 0 24 24"><circle class="ic" cx="14" cy="4.5" r="2"/><path class="ic" d="M9 21 L12 14 L8 11 L11 7 L15 9 L18 7 M12 14 L16 16 L17 21"/></symbol>
<symbol id="i-search" viewBox="0 0 24 24"><circle class="ic" cx="10.5" cy="10.5" r="6.5"/><path class="ic" d="M15.5 15.5 L21 21"/></symbol>
<symbol id="i-lock" viewBox="0 0 24 24"><rect class="ic" x="5" y="11" width="14" height="9.5" rx="2"/><path class="ic" d="M8 11 V8 A4 4 0 0 1 16 8 V11"/></symbol>
<symbol id="i-sort" viewBox="0 0 24 24"><path class="ic" d="M4 6 H20 M4 12 H15 M4 18 H10"/></symbol>
<symbol id="i-broom" viewBox="0 0 24 24"><path class="ic" d="M15 3 L12 11 M8 11 H16 L19 21 H5 Z M9 21 L10 14 M14 21 L13 14"/></symbol>
<symbol id="i-coins" viewBox="0 0 24 24"><ellipse class="ic" cx="12" cy="7" rx="7" ry="3"/><path class="ic" d="M5 7 V12 C5 13.7 8 15 12 15 C16 15 19 13.7 19 12 V7 M5 12 V17 C5 18.7 8 20 12 20 C16 20 19 18.7 19 17 V12"/></symbol>
<symbol id="i-people" viewBox="0 0 24 24"><circle class="ic" cx="12" cy="8" r="3.5"/><path class="ic" d="M5 20 C5 15 8 13 12 13 C16 13 19 15 19 20 Z"/></symbol>
<symbol id="i-bag" viewBox="0 0 24 24"><path class="ic" d="M5 8 H19 L18 21 H6 Z M9 8 V6 A3 3 0 0 1 15 6 V8"/></symbol>
<symbol id="i-cart" viewBox="0 0 24 24"><path class="ic" d="M3 4 H6 L8 15 H18 L20 8 H7 M9 20 H10 M17 20 H18"/></symbol>
<symbol id="i-scroll" viewBox="0 0 24 24"><path class="ic" d="M6 4 H18 A2 2 0 0 1 20 6 V8 H16 V18 A2 2 0 0 1 14 20 H6 A2 2 0 0 1 4 18 V6 A2 2 0 0 1 6 4 M16 18 A2 2 0 0 0 18 20 A2 2 0 0 0 20 18 V8"/></symbol>
<symbol id="i-swap" viewBox="0 0 24 24"><path class="ic" d="M4 8 H18 M14 4 L18 8 L14 12 M20 16 H6 M10 12 L6 16 L10 20"/></symbol>
<symbol id="i-anvil" viewBox="0 0 24 24"><path class="ic" d="M3 7 H17 C17 10 15 11 13 11 V14 H17 V18 H7 V14 H10 V11 C7 11 3 10 3 7 Z M17 7 H21 C21 9 19 10 17 10"/></symbol>
<symbol id="i-book" viewBox="0 0 24 24"><path class="ic" d="M4 5 C8 4 10 5 12 7 C14 5 16 4 20 5 V19 C16 18 14 19 12 21 C10 19 8 18 4 19 Z M12 7 V21"/></symbol>
<symbol id="i-pass" viewBox="0 0 24 24"><path class="ic" d="M12 3 L20 6 V12 C20 16.5 16.5 19.5 12 21 C7.5 19.5 4 16.5 4 12 V6 Z M12 8 L13.2 11 L16.4 11.2 L14 13.2 L14.8 16.2 L12 14.5 L9.2 16.2 L10 13.2 L7.6 11.2 L10.8 11 Z"/></symbol>
<symbol id="i-flame" viewBox="0 0 24 24"><path d="M12 2 C13 6 18 8 18 14 A6 6 0 0 1 6 14 C6 11 8 10 8.5 7.5 C10 8.5 10.5 9.5 10.5 9.5 C11.5 7 11.5 4.5 12 2 Z" fill="currentColor" stroke="#14101c" stroke-width="1.6" stroke-linejoin="round"/></symbol>
<symbol id="i-gale" viewBox="0 0 24 24"><path class="ic" style="stroke-width:2.8" d="M3 9 H14 A3 3 0 1 0 11 6 M3 14 H18 A3 3 0 1 1 15 17 M3 19 H10"/></symbol>
<symbol id="i-rock" viewBox="0 0 24 24"><path d="M3 18 L7 8 L12 4 L18 7 L21 18 Z" fill="currentColor" stroke="#14101c" stroke-width="1.6" stroke-linejoin="round"/><path d="M7 8 L12 12 L18 7 M12 12 L11 18" fill="none" stroke="#14101c" stroke-width="1.2"/></symbol>
<symbol id="i-drop" viewBox="0 0 24 24"><path d="M12 2.5 C16 8 19 11 19 15 A7 7 0 0 1 5 15 C5 11 8 8 12 2.5 Z" fill="currentColor" stroke="#14101c" stroke-width="1.6" stroke-linejoin="round"/></symbol>
<symbol id="i-moon" viewBox="0 0 24 24"><path d="M16 3 A9.5 9.5 0 1 0 21 16 A8 8 0 0 1 16 3 Z" fill="currentColor" stroke="#14101c" stroke-width="1.6" stroke-linejoin="round"/></symbol>
</defs></svg>
"""
ELEM_ICON = dict(fire='i-flame', wind='i-gale', earth='i-rock', water='i-drop', shade='i-moon')

def ico(name, size, color='#fff', extra=''):
    return f'<svg width="{size}" height="{size}" style="color:{color};{extra}"><use href="#{name}"/></svg>'

def page(body, extra_css=''):
    css = CSS.replace('@@F1@@', FONT('LuckiestGuy.ttf')).replace('@@F2@@', FONT('Fredoka-600.ttf')).replace('@@F3@@', FONT('Fredoka-700.ttf'))
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{css}{extra_css}</style></head><body>{SYMBOLS}{body}</body></html>'

def shot(htmlstr, out, name):
    p = os.path.join(HERE, name)
    open(p, 'w', encoding='utf-8').write(htmlstr)
    subprocess.run([CHROME, '--headless', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1', '--window-size=1920,1080',
                    '--virtual-time-budget=3000', '--allow-file-access-from-files', f'--screenshot={os.path.abspath(out)}', 'file:///' + p.replace('\\', '/')],
                   check=True, capture_output=True)

# ------------------------------------------------------------------ MATCH HUD
MATCH_CSS = """
.hpbar{left:595px;top:14px;width:730px;height:36px;border-radius:18px;background:#10151d;border:3px solid #14101c;box-shadow:0 3px 0 rgba(0,0,0,.4),0 0 0 2px rgba(255,255,255,.18);overflow:hidden}
.hpfill{height:100%;border-radius:15px;background:repeating-linear-gradient(115deg,rgba(255,255,255,.0) 0 9px,rgba(255,255,255,.16) 9px 16px),linear-gradient(180deg,#8cf58a 0%,#2fcf4e 45%,#15913a 100%)}
.hptext{left:595px;top:13px;width:730px;text-align:center;font-size:26px;line-height:38px}
.gatebadge{left:560px;top:5px;width:56px;height:56px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#3a2f56,#17122a);border:3px solid #e8a83a;display:flex;align-items:center;justify-content:center;box-shadow:0 3px 0 rgba(0,0,0,.45)}
.wave{left:600px;top:58px;font-size:32px}
.timer{right:600px;top:58px;font-size:32px}
.vote{left:735px;top:100px;width:450px;height:60px;display:flex;align-items:center;justify-content:space-between;padding:0 14px 0 24px;border-radius:16px}
.vote .t{font-size:28px;color:#ffd24d}
.vote .n{font-size:28px}
.btn-green{height:44px;padding:0 20px;border-radius:12px;background:linear-gradient(180deg,#a3ff5a,#35c926);border:3px solid #14101c;box-shadow:0 4px 0 #1b7a1b;display:flex;align-items:center;gap:8px;font-size:24px}
.toast{left:790px;top:56px;width:340px;height:38px;border-radius:12px;background:linear-gradient(180deg,rgba(224,52,64,.62),rgba(150,20,36,.62));border:2px solid rgba(255,140,150,.35);text-align:center;font-size:22px;line-height:34px}
.cash{left:760px;top:874px;width:400px;height:54px;display:flex;align-items:center;justify-content:center;gap:12px;border-radius:27px;background:rgba(40,46,70,.45);font-size:44px;color:#ffd24d}
.card{width:140px;height:127px;border-radius:14px;position:absolute;top:940px;background:linear-gradient(180deg,rgba(60,68,96,.85),rgba(30,34,54,.85));border:3px solid var(--c);box-shadow:0 3px 0 rgba(0,0,0,.35);overflow:hidden}
.card.sel{box-shadow:0 0 0 3px #fff,0 0 22px var(--c),0 4px 0 rgba(0,0,0,.5);transform:translateY(-6px)}
.card img{filter:blur(.7px);position:absolute;left:-6px;top:-4px;width:150px;height:150px;object-fit:cover}
.card .lv{position:absolute;left:8px;top:4px;font-size:15px;-webkit-text-stroke:3px #14101c;paint-order:stroke fill}
.card .key{position:absolute;right:8px;top:4px;font-size:15px;-webkit-text-stroke:3px #14101c;paint-order:stroke fill}
.card .rar{position:absolute;left:8px;bottom:42px;font-size:11px;letter-spacing:.8px;-webkit-text-stroke:2.5px #14101c;paint-order:stroke fill}
.card .nm{position:absolute;left:8px;bottom:22px;font-size:20px;-webkit-text-stroke:3.5px #14101c;paint-order:stroke fill}
.card .cost{position:absolute;left:8px;bottom:2px;font-size:19px;display:flex;align-items:center;gap:4px;-webkit-text-stroke:3.5px #14101c;paint-order:stroke fill}
.card.empty{background:rgba(20,22,34,.7);border-color:rgba(255,255,255,.16);display:flex;align-items:center;justify-content:center}
.up{left:19px;top:367px;width:596px;height:346px;padding:12px}
.up .por{position:absolute;left:12px;top:12px;width:210px;height:322px;border-radius:12px;background:linear-gradient(180deg,#59608a,#30345a);overflow:hidden;border:2px solid rgba(255,255,255,.12)}
.up .por img{filter:blur(.6px);position:absolute;left:-30px;top:12px;height:300px}
.up .rw{position:absolute;left:238px;width:346px;height:46px;border-radius:10px;display:flex;align-items:center;padding:0 12px;gap:10px;font-size:22px;border:2px solid #14101c}
.chipred{background:linear-gradient(180deg,#9b1b2a,#5a0c18)}
.chipyel{background:linear-gradient(180deg,#b9a21a,#6c5c0a)}
.chipblu{background:linear-gradient(180deg,#1f7ad2,#0d3f7a)}
.up .arrow{margin:0 6px;opacity:.85}
.btn-up{position:absolute;left:238px;top:228px;width:346px;height:52px;border-radius:12px;background:linear-gradient(180deg,#8a8f9a,#4d515c);border:3px solid #14101c;box-shadow:0 4px 0 #2a2c33;text-align:center;font-size:26px;line-height:46px}
.btn-up.ok{background:linear-gradient(180deg,#a3ff5a,#35c926);box-shadow:0 4px 0 #1b7a1b}
.btn-tf{position:absolute;left:238px;top:290px;width:170px;height:46px;border-radius:12px;background:linear-gradient(90deg,#2b64ff,#a23bff);border:3px solid #14101c;font-size:19px;text-align:center;line-height:20px;padding-top:4px}
.btn-sell{position:absolute;left:418px;top:290px;width:166px;height:46px;border-radius:12px;background:linear-gradient(90deg,#ff3d6e,#c4125a);border:3px solid #14101c;font-size:26px;text-align:center;line-height:40px}
.pill{background:rgba(14,16,26,.7);border:2px solid rgba(255,255,255,.14);border-radius:22px}
.round{width:46px;height:46px;border-radius:50%;background:rgba(14,16,26,.72);border:2px solid rgba(255,255,255,.2);display:flex;align-items:center;justify-content:center}
.fill{position:absolute;left:0;top:0;bottom:0;border-radius:6px;background:linear-gradient(180deg,#ff5c5c,#c4101e 60%,#8a0a14)}
.bar{height:15px;border-radius:8px;background:#2b1015;overflow:hidden;border:2px solid #14101c;position:relative;box-shadow:0 2px 0 rgba(0,0,0,.4)}
.bar span{position:absolute;inset:0;text-align:center;font-size:12px;line-height:11px;-webkit-text-stroke:3px #14101c;paint-order:stroke fill}
.plate{position:absolute;transform:translate(-50%,-100%);text-align:center}
.plate .name{font-size:15px;-webkit-text-stroke:3.5px #14101c;paint-order:stroke fill;margin-bottom:1px;white-space:nowrap}
.hero .lvl{font-size:22px;color:#ff9a2e;-webkit-text-stroke:4px #14101c;paint-order:stroke fill}
.hero .nm{font-size:26px;-webkit-text-stroke:4.5px #14101c;paint-order:stroke fill}
"""

def stat_row(top, cls, icon, label, a, b):
    col = {'chipred': '#ffd0d4', 'chipyel': '#fff3a0', 'chipblu': '#cfe6ff'}[cls]
    return (f'<div class="rw {cls}" style="top:{top}px">{ico(icon, 24, col)}<span style="width:124px">{label}</span>'
            f'<span>{a}</span><span class="arrow">&#9656;</span><span style="color:#b6ff7a">{b}</span></div>')

def match_html(render, labels):
    L = json.load(open(labels))
    B = [f'<img class="bg" src="{IMG(render)}">']
    # top bar
    B.append('<div class="abs hpbar"><div class="hpfill" style="width:100%"></div></div>')
    B.append('<div class="abs hptext d st" style="--sw:5px">300/300</div>')
    B.append(f'<div class="abs gatebadge">{ico("i-gate", 36)}</div>')
    B.append('<div class="abs wave d st">Wave: 5/20</div><div class="abs timer d st">00:52</div>')
    # vote card
    B.append(f'<div class="abs vote panel"><span class="d t st" style="--sw:4px">Skip Wave?</span><span class="d n st" style="--sw:4px">0/1</span><span class="btn-green d st" style="--sw:4px">{ico("i-star", 24, "#fff")}Skip?</span></div>')
    B.append('<div class="abs toast d st" style="--sw:4px">Not enough cash!</div>')
    # top-left emblem + menu, top-right buttons
    B.append(f'<div class="abs round" style="left:14px;top:12px;width:50px;height:50px;border-color:#e8a83a">{ico("i-emblem", 40)}</div><div class="abs round" style="left:72px;top:14px">{ico("i-menu", 26)}</div><div class="abs round" style="left:126px;top:14px">{ico("i-sound", 26)}</div>')
    B.append(f'<div class="abs pill" style="right:14px;top:14px;height:46px;width:176px;display:flex;align-items:center;justify-content:space-around">{ico("i-run", 28)}{ico("i-people", 28)}{ico("i-gear", 28)}</div>')
    # enemies
    for lb in L['labels']:
        if lb['kind'] != 'enemy': continue
        x, y = lb['px']
        if x < 90 or x > 1830: continue
        w = max(84, min(210, 3000 / lb['depth'] * 0.9)); pct = max(0.04, lb['hp'] / lb['max'])
        B.append(f'<div class="plate" style="left:{x:.0f}px;top:{y - 4:.0f}px;width:{w:.0f}px"><div class="name d">{lb["name"]}</div>'
                 f'<div class="bar" style="height:{max(13, w * 0.1):.0f}px"><div class="fill" style="width:{pct * 100:.0f}%"></div>'
                 f'<span class="d" style="line-height:{max(9, w * 0.07):.0f}px;font-size:{max(11, w * 0.075):.0f}px">{lb["hp"]}/{lb["max"]}</span></div></div>')
    hx, hy = L['hero']
    B.append(f'<div class="plate hero" style="left:{hx:.0f}px;top:{hy + 8:.0f}px"><div class="lvl d">Level 1</div><div class="nm d">Hayate</div></div>')
    # cash
    B.append(f'<div class="abs cash d st" style="--sw:6px">{ico("i-coin", 38)}<span>358</span></div>')
    # hotbar
    cash = 358; x0 = 960 - (5 * 140 + 4 * 12) / 2
    for i, (k, nm, cost, rar) in enumerate(UNITS):
        sel = (k == 'earth')
        cc = ELEM[k]; red = cost > cash
        B.append(f'<div class="card{" sel" if sel else ""}" style="left:{x0 + i * 152:.0f}px;--c:{cc}"><img src="{IMG("portrait_" + k + "_bust.png")}">'
                 f'<span class="lv d">Level 0</span><span class="key d">[{i + 1}]</span><span class="rar d" style="color:{RAR[rar]}">{rar}</span>'
                 f'<span class="nm d">{nm}</span><span class="cost d" style="color:{"#ff5560" if red else "#ffd24d"}">{ico("i-coin", 18)}{cost}</span></div>')
    # upgrade panel (left anchored)
    B.append('<div class="abs up panel">')
    B.append(f'<div class="por"><img src="{IMG("portrait_earth_full.png")}"><div class="abs d st" style="left:10px;top:6px;font-size:30px;--sw:5px">Iwa</div>'
             f'<div class="abs d st" style="left:12px;top:40px;font-size:15px;color:#e8a83a;--sw:3px">EARTH  &#183;  COMMON</div>'
             f'<div class="abs pill" style="left:10px;bottom:10px;padding:2px 10px;font-size:17px;display:flex;gap:6px;align-items:center">{ico("i-people", 18)}<span class="d">1/6</span></div></div>')
    B.append('<div class="abs d st" style="left:238px;top:12px;font-size:24px;--sw:4px">LEVEL <span style="color:#9aa3b8;font-size:18px;margin-left:8px">Lv.0</span> <span style="color:#7aff7a;font-size:18px">&#9656; Lv.1</span></div>')
    B.append(stat_row(58, 'chipred', 'i-sword', 'Damage', 5, 8) + stat_row(112, 'chipyel', 'i-range', 'Range', 13, 13) + stat_row(166, 'chipblu', 'i-clock', 'Cooldown', '1.8', '1.75'))
    B.append('<div class="btn-up d st" style="--sw:4px;background:linear-gradient(180deg,#8a8f9a,#4d515c)">UPGRADE &nbsp;$ 300</div>')
    B.append('<div class="btn-tf d st" style="--sw:3px">TARGET<br>FIRST</div><div class="btn-sell d st" style="--sw:4px">SELL</div>')
    B.append('</div>')
    return page(''.join(B), MATCH_CSS)

# ------------------------------------------------------------------ LOBBY PANEL
LOBBY_CSS = """
.veil{position:absolute;inset:0;background:radial-gradient(ellipse at 50% 40%,rgba(8,10,20,.25),rgba(4,5,12,.7))}
.nav{position:absolute;left:20px;top:150px;display:grid;grid-template-columns:130px 130px;gap:14px}
.tile{width:130px;height:136px;border-radius:16px;background:linear-gradient(180deg,#241a3c,#120d22);border:4px solid var(--c);box-shadow:0 0 18px var(--c),inset 0 0 16px rgba(0,0,0,.6);display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;position:relative}
.tile .l{font-size:22px;-webkit-text-stroke:4px #14101c;paint-order:stroke fill}
.tile .bd{position:absolute;right:-8px;top:-10px;width:30px;height:30px;border-radius:50%;background:#ff2d3d;border:3px solid #fff;font-size:20px;text-align:center;line-height:24px}
.lp{left:250px;top:160px;width:1420px;height:780px;background:#06060b;border:4px solid #b81d44;border-radius:6px;box-shadow:0 0 0 2px #14101c,0 24px 60px rgba(0,0,0,.7)}
.banner{position:absolute;left:-76px;top:-92px;width:760px;height:124px;transform:skewX(-22deg);background:linear-gradient(95deg,#7a0f2e 0%,#e8365d 45%,#ff6b86 100%);border:4px solid #14101c;overflow:hidden;box-shadow:0 8px 0 rgba(0,0,0,.4)}
.banner::before{content:'';position:absolute;inset:0;background:radial-gradient(circle,rgba(255,255,255,.28) 2.2px,transparent 2.8px) 0 0/16px 16px;-webkit-mask-image:linear-gradient(100deg,transparent 30%,#000 90%)}
.slash{position:absolute;left:236px;top:-30px;width:20px;height:200px;background:#fff;transform:skewX(-8deg);box-shadow:0 0 14px rgba(255,255,255,.8)}
.btitle{position:absolute;left:96px;top:-76px;font-size:78px;--sw:9px;transform:skewX(0deg)}
.bicon{position:absolute;left:12px;top:-82px;width:96px;height:96px;display:flex;align-items:center;justify-content:center}
.close{position:absolute;right:-26px;top:-34px;width:74px;height:74px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#ff6a6a,#d3131f);border:5px solid #fff;box-shadow:0 6px 0 rgba(0,0,0,.5);display:flex;align-items:center;justify-content:center}
.search{position:absolute;left:560px;top:20px;width:560px;height:54px;border-radius:10px;background:linear-gradient(180deg,#3b1426,#2a0e1b);border:2px solid #b81d44;display:flex;align-items:center;gap:12px;padding:0 16px;font-size:24px;color:#d9a3b1}
.sq{position:absolute;width:56px;height:56px;border-radius:12px;display:flex;align-items:center;justify-content:center;border:3px solid #14101c}
.cap{position:absolute;left:1140px;top:20px;width:150px;height:54px;border-radius:10px;background:#3a3d48;border:2px solid #8a8f9a;font-size:28px;text-align:center;line-height:50px}
.gcard{position:absolute;width:150px;height:176px;border-radius:12px;background:linear-gradient(180deg,#2c3146,#141622);border:4px solid var(--c);overflow:hidden;box-shadow:inset 0 0 20px rgba(0,0,0,.55)}
.gcard img{position:absolute;left:-8px;top:-2px;width:166px;height:166px;object-fit:cover}
.gcard .lv{position:absolute;left:8px;top:4px;font-size:14px;-webkit-text-stroke:3px #14101c;paint-order:stroke fill}
.gcard .nm{position:absolute;left:8px;bottom:28px;font-size:22px;-webkit-text-stroke:4px #14101c;paint-order:stroke fill}
.gcard .cost{position:absolute;left:8px;bottom:5px;font-size:20px;color:#ffd24d;display:flex;gap:5px;align-items:center;-webkit-text-stroke:4px #14101c;paint-order:stroke fill}
.gcard.eq{border-color:#8cff4a;box-shadow:0 0 16px rgba(140,255,74,.55),inset 0 0 20px rgba(0,0,0,.55)}
.gcard.ghost{background:rgba(255,255,255,.035);border:3px dashed rgba(255,255,255,.14);box-shadow:none}
.detail{position:absolute;left:830px;top:100px;width:520px;height:540px;border-radius:12px;background:radial-gradient(circle at 60% 30%,#3c4262,#0e1019 75%);border:3px solid #2b2f44;overflow:hidden}
.detail::before{content:'';position:absolute;inset:0;background:radial-gradient(circle,rgba(255,255,255,.1) 1.6px,transparent 2px) 0 0/12px 12px}
.detail img{position:absolute;right:-10px;top:30px;height:520px}
.chip{position:absolute;top:650px;height:62px;width:164px;border-radius:10px;border:3px solid #14101c;display:flex;align-items:center;justify-content:center;gap:12px;font-size:32px}
.equip{position:absolute;left:830px;top:722px;width:520px;height:58px;border-radius:8px;background:linear-gradient(180deg,#b6ff4a,#3fcb17);border:3px solid #14101c;box-shadow:0 5px 0 #1d7a10;text-align:center;font-size:34px;line-height:52px}
.quest{right:24px;top:230px;width:250px;padding:10px 14px}
"""

def lobby_html(bg):
    B = [f'<img class="bg" src="{IMG(bg)}" style="filter:blur(14px) saturate(1.1);transform:scale(1.08)"><div class="veil"></div>']
    nav = [('Ninjas', '#e8365d', 'i-people', True), ('Inven', '#ff9a2e', 'i-bag', False), ('Shop', '#ff3da8', 'i-cart', False), ('Quests', '#ffd24d', 'i-scroll', True),
           ('Trading', '#32d46a', 'i-swap', False), ('Craft', '#f0a030', 'i-anvil', False), ('Index', '#32c8ff', 'i-book', False), ('Pass', '#a05bff', 'i-pass', False)]
    B.append('<div class="nav">' + ''.join(f'<div class="tile" style="--c:{c}">{"<div class=bd><b class=d>!</b></div>" if bd else ""}{ico(ic, 56, c)}<span class="l d">{n}</span></div>' for n, c, ic, bd in nav) + '</div>')
    B.append(f'<div class="abs panel quest"><div class="d" style="font-size:20px;color:#ffd24d">CLAN ORDERS</div><div style="font-size:17px;margin-top:2px">Hold the gate for 5 waves</div><div class="bar" style="height:10px;margin-top:8px;background:#242a3a"></div><div style="font-size:14px;margin-top:4px;opacity:.8;text-align:right">0/5</div></div>')
    B.append(f'<div class="abs round" style="right:24px;top:24px;width:50px;height:50px">{ico("i-gear", 28)}</div>')
    P = ['<div class="abs lp">']
    P.append(f'<div class="banner"></div><div class="slash" style="left:240px;top:-92px;height:124px"></div>')
    P.append(f'<div class="bicon">{ico("i-star", 74, "#fff")}</div><div class="btitle d st">NINJAS</div>')
    P.append(f'<div class="close">{ico("i-x", 38)}</div>')
    P.append(f'<div class="search">{ico("i-search", 28, "#d9a3b1")}<span>Search ninjas</span></div><div class="cap d st" style="--sw:4px">5/100</div><div class="sq" style="left:1308px;top:19px;background:#3a3d48;border-color:#8a8f9a">{ico("i-people", 30)}</div>')
    # card grid
    cards = [(k, nm, cost, k == 'earth') for k, nm, cost, rar in UNITS]
    for i, (k, nm, cost, eq) in enumerate(cards):
        cx = 36 + (i % 4) * 164; cy = 110 + (i // 4) * 192
        P.append(f'<div class="gcard{" eq" if eq else ""}" style="left:{cx}px;top:{cy}px;--c:{ELEM[k]}"><img src="{IMG("portrait_" + k + "_bust.png")}"><span class="lv d">Lv. 0</span><span class="nm d">{nm}</span><span class="cost d">{ico("i-coin", 20)}{cost}</span></div>')
    for i in range(5, 12):
        cx = 36 + (i % 4) * 164; cy = 110 + (i // 4) * 192
        P.append(f'<div class="gcard ghost" style="left:{cx}px;top:{cy}px"></div>')
    # side tool column
    for i, (ic, bg_, col) in enumerate([('i-sort', '#3a3d48', '#fff'), ('i-lock', '#2b3550', '#9fc6ff'), ('i-coins', '#e8365d', '#fff'), ('i-broom', '#c4125a', '#fff')]):
        P.append(f'<div class="sq" style="left:700px;top:{104 + i * 70}px;background:{bg_};color:{col}">{ico(ic, 32, col)}</div>')
    # detail card
    P.append('<div class="detail">')
    P.append(f'<img src="{IMG("portrait_earth_full.png")}">')
    P.append('<div class="abs d st" style="left:20px;top:16px;font-size:40px;--sw:6px">Iwa</div><div class="abs d st" style="left:22px;top:62px;font-size:22px;color:#5db4ff;--sw:4px">Rare</div>')
    P.append(f'<div class="abs pill" style="left:22px;bottom:18px;padding:6px 16px;display:flex;gap:8px;align-items:center;font-size:26px">{ico("i-people", 26)}<span class="d st" style="--sw:4px">8</span></div>')
    P.append(f'<div class="abs d st" style="right:24px;bottom:56px;font-size:22px;--sw:4px;display:flex;flex-direction:column;align-items:center">{ico("i-rock", 40, "#e8a83a")}skin</div>')
    P.append('</div>')
    P.append(f'<div class="chip chipred" style="left:830px">{ico("i-sword", 32, "#ffd0d4")}<span class="d st" style="--sw:4px">2</span></div>')
    P.append(f'<div class="chip chipyel" style="left:1008px">{ico("i-range", 32, "#fff3a0")}<span class="d st" style="--sw:4px">7.5</span></div>')
    P.append(f'<div class="chip chipblu" style="left:1186px">{ico("i-clock", 32, "#cfe6ff")}<span class="d st" style="--sw:4px">1</span></div>')
    P.append('<div class="equip d st" style="--sw:5px">UNEQUIP</div>')
    P.append('</div>')
    B.append(''.join(P))
    return page(''.join(B), MATCH_CSS + LOBBY_CSS)

if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'match':
        shot(match_html(sys.argv[2], sys.argv[3]), sys.argv[4], 'hud_match.html')
    else:
        shot(lobby_html(sys.argv[2]), sys.argv[3], 'hud_lobby.html')
