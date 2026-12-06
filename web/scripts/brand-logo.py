"""AstroGaze brand generator. Run from anywhere: python3 web/scripts/brand-logo.py
Writes web/public/brand/*.svg, web/src/components/Brand.tsx and mirrors the SVGs to mobile/assets/brand/."""
import os, shutil
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..'))
OUT=os.path.join(ROOT,'web','public','brand')
MOBILE=os.path.join(ROOT,'mobile','assets','brand')
W=3.2  # shared stroke
# ---- mark geometry (48 x 40 box) ----
def eye(dx=0,dy=0,w=W):
    return (f'<path d="M{3+dx} {24+dy} C{11+dx} {10.6+dy} {37+dx} {10.6+dy} {45+dx} {24+dy} C{37+dx} {37.4+dy} {11+dx} {37.4+dy} {3+dx} {24+dy} Z" '
            f'fill="none" stroke="currentColor" stroke-width="{w}" stroke-linejoin="round"/>'
            f'<circle cx="{24+dx}" cy="{24+dy}" r="6.6" fill="none" stroke="currentColor" stroke-width="{w}"/>'
            f'<path d="M{24+dx} {19.4+dy} Q{24.8+dx} {23.2+dy} {28.6+dx} {24+dy} Q{24.8+dx} {24.8+dy} {24+dx} {28.6+dy} Q{23.2+dx} {24.8+dy} {19.4+dx} {24+dy} Q{23.2+dx} {23.2+dy} {24+dx} {19.4+dy} Z" fill="currentColor"/>')
def eye_small(dx=0,dy=0,w=3.8):
    return (f'<path d="M{3+dx} {24+dy} C{11+dx} {10.6+dy} {37+dx} {10.6+dy} {45+dx} {24+dy} C{37+dx} {37.4+dy} {11+dx} {37.4+dy} {3+dx} {24+dy} Z" '
            f'fill="none" stroke="currentColor" stroke-width="{w}" stroke-linejoin="round"/>'
            +sparkle(24+dx,24+dy,6.4))
def sparkle(cx,cy,r):
    k=r*0.18
    return f'<path d="M{cx} {cy-r} Q{cx+k} {cy-k} {cx+r} {cy} Q{cx+k} {cy+k} {cx} {cy+r} Q{cx-k} {cy+k} {cx-r} {cy} Q{cx-k} {cy-k} {cx} {cy-r} Z" fill="currentColor"/>'
def sparkles(dx=0,dy=0):
    return sparkle(34+dx,6.2+dy,4.2)+f'<circle cx="{11+dx}" cy="{9+dy}" r="1.5" fill="currentColor"/>'
# ---- wordmark letters: cap height 20, monoline ----
L={
'A':(16,'M0 20 L8 0 L16 20 M3.4 13.2 H12.6'),
'S':(13,'M12.6 3.6 C11.4 1.3 9.4 0 6.6 0 C3.1 0 0.6 2.1 0.6 5.2 C0.6 8.4 3.2 9.3 6.6 10.1 C10.1 10.9 12.8 12 12.8 15 C12.8 18.1 10.2 20 6.6 20 C3.6 20 1.3 18.6 0.2 16.2'),
'T':(14,'M0 0 H14 M7 0 V20'),
'R':(13.5,'M0 20 V0 H7 C10.4 0 12.6 2.4 12.6 6 C12.6 9.6 10.4 12 7 12 H0 M7.4 12 L13.5 20'),
'O':(20,'M10 0 C15.5 0 20 4.5 20 10 C20 15.5 15.5 20 10 20 C4.5 20 0 15.5 0 10 C0 4.5 4.5 0 10 0 Z'),
'G':(19.5,'M18.4 4.6 C16.6 1.8 13.6 0 10 0 C4.5 0 0 4.5 0 10 C0 15.5 4.5 20 10 20 C15.4 20 19.5 16.1 19.5 10.8 H11'),
'Z':(14,'M0.4 0 H14 L0 20 H13.6'),
'E':(12,'M12 0 H0 V20 H12 M0 10 H10.2'),
}
TRACK=6.4
def wordmark(x0,y0,w=W,text='ASTROGAZE'):
    parts=[];x=x0
    for ch in text:
        lw,d=L[ch]
        parts.append(f'<path transform="translate({x:.2f} {y0})" d="{d}"/>'); x+=lw+TRACK
    g=f'<g fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round">'+''.join(parts)+'</g>'
    return g, x-TRACK-x0
def svg(vb,body,title,color='#FFFFFF'):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb}" role="img" aria-label="{title}" style="color:{color}">'
            f'<title>{title}</title>{body}</svg>\n')
files={}
files['astrogaze-mark.svg']=svg('0 0 48 40',eye()+sparkles(),'AstroGaze')
files['astrogaze-mark-small.svg']=svg('0 4 48 40',eye_small(),'AstroGaze')
wm,wlen=wordmark(1.6,1.6)
files['astrogaze-wordmark.svg']=svg(f'0 0 {wlen+3.2:.1f} 23.2',wm,'AstroGaze')
# lockup: mark 48x40 scaled so letters cap height ~ iris+ ; place wordmark centered on eye line (y=24)
wm2,wlen2=wordmark(62,14)
files['astrogaze-lockup.svg']=svg(f'0 0 {62+wlen2+2:.1f} 40',eye()+sparkles()+wm2,'AstroGaze')
# app icons. square: full bleed for iOS/Android (OS applies mask). Mark centred in 62% (inside maskable safe zone).
def icon(size_frac,rounded):
    sc=64*size_frac/48; tx=(64-48*sc)/2; ty=(64-40*sc)/2
    bg=f'<rect width="64" height="64" rx="{14 if rounded else 0}" fill="#0A0B10"/>'
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><title>AstroGaze</title>'+bg+
            f'<g transform="translate({tx:.2f} {ty:.2f}) scale({sc:.4f})" style="color:#FFFFFF">'+eye(0,0,3.4)+sparkles()+'</g></svg>\n')
files['astrogaze-app-icon.svg']=icon(0.72,True)
files['astrogaze-app-icon-square.svg']=icon(0.66,False)
files['astrogaze-app-icon-maskable.svg']=icon(0.56,False)
# favicon: small mark (no ring, no sparkles) on rounded night square for tab contrast on light browser chrome
files['favicon.svg']=('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><title>AstroGaze</title>'
  '<rect width="64" height="64" rx="14" fill="#0A0B10"/><g transform="translate(4 7) scale(1.1667)" style="color:#FFFFFF">'+eye_small(0,-4,4.4)+'</g></svg>\n')
os.makedirs(OUT,exist_ok=True)
for n,c in files.items():
    open(os.path.join(OUT,n),'w').write(c)

# ---- emit React component from the same geometry ----
mark_body = eye()+sparkles()
small_body = eye_small()
wm_lock,_ = wordmark(62,14)
lock_w = 62+wlen2+2
def jsx(s):
    return (s.replace('stroke-width','strokeWidth').replace('stroke-linejoin','strokeLinejoin')
             .replace('stroke-linecap','strokeLinecap'))
tsx = f'''// Generated from the AstroGaze brand geometry (see DESIGN.md, "Brand mark").
// Source SVGs: web/public/brand/. Edit the generator, not this file.
type BrandProps = {{ height?: number; className?: string; title?: string }};

export function BrandLockup({{ height = 22, className, title }}: BrandProps) {{
  const width = (height * {lock_w:.1f}) / 40;
  return (
    <svg className={{["brand", "brand--lockup", className].filter(Boolean).join(" ")}} width={{width}} height={{height}}
      viewBox="0 0 {lock_w:.1f} 40" role={{title ? "img" : undefined}} aria-label={{title}} aria-hidden={{title ? undefined : true}} focusable="false">
      {jsx(mark_body)}{jsx(wm_lock)}
    </svg>
  );
}}

export function BrandMark({{ height = 24, className, title }}: BrandProps) {{
  const small = height < 24;
  return (
    <svg className={{["brand", "brand--mark", className].filter(Boolean).join(" ")}} width={{(height * 48) / 40}} height={{height}}
      viewBox={{small ? "0 4 48 40" : "0 0 48 40"}} role={{title ? "img" : undefined}} aria-label={{title}} aria-hidden={{title ? undefined : true}} focusable="false">
      {{small ? (<>{jsx(small_body)}</>) : (<>{jsx(mark_body)}</>)}}
    </svg>
  );
}}
'''
open(os.path.join(ROOT,'web','src','components','Brand.tsx'),'w').write(tsx)
os.makedirs(MOBILE,exist_ok=True)
for n in ('astrogaze-mark.svg','astrogaze-mark-small.svg','astrogaze-wordmark.svg','astrogaze-lockup.svg'):
    shutil.copy(os.path.join(OUT,n),os.path.join(MOBILE,n))
print('brand assets written')
