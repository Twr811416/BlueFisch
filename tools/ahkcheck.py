#!/usr/bin/env python3
# AutoHotkey v1 load-time sanity checker: strings, illegal characters, brackets, joined continuation lines.
import re,sys
src=open(sys.argv[1],encoding='utf-8-sig').read().split('\n')
CONT=re.compile(r'^\s*(,|\.(?!\w*\s*:=)|\?|:(?!=)|\|\||&&|and\b|or\b|\+(?!\+)|-(?!-)|\*|/)',re.I)
EXPR_START=re.compile(r'^\s*(}\s*)?(else\s+)?(if|while)\s*\(|^\s*return\b|^\s*(global|local|static)\b|^\s*for\s+\w+(\s*,\s*\w+)?\s+in\b|^\s*until\b|^\s*[\w\[\]\.%]+\s*(:=|\+=|-=|\.=|\*=|/=|//=|\|=|&=|\^=|>>=|<<=)|^\s*[A-Za-z_][\w.\[\]]*\(|^\s*\w+(\+\+|--)\s*$|^\s*(\+\+|--)\w+|^\s*\(',re.I)
def strip_comment(l):
    out=[];q=False;i=0
    while i<len(l):
        c=l[i]
        if c=='"':
            q=not q
        if not q and c==';' and (i==0 or l[i-1] in ' \t'): break
        out.append(c);i+=1
    return ''.join(out)
def scan(expr):
    errs=[];i=0;st=[];n=len(expr);last=-1
    pairs={')':'(',']':'[','}':'{'}
    while i<n:
        c=expr[i]
        if c=='"':
            gap=expr[last:i] if last>=0 else ''
            # a quote inside a string that was not doubled: the text after it reads as bare words
            if re.match(r'^\s*(?:[A-Za-z]+\s+){2,}[A-Za-z]+\s*$',gap) and not re.search(r'\b(and|or|not|in|is|contains|between)\b',gap,re.I):
                errs.append('words between two strings (an undoubled quote?)')
            j=i+1
            while True:
                if j>=n: errs.append('unterminated string');return errs
                if expr[j]=='"':
                    if j+1<n and expr[j+1]=='"': j+=2;continue
                    break
                j+=1
            i=j+1;last=i;continue
        if c=='\\': errs.append('backslash outside a string')
        if c=="'": errs.append("' outside a string")
        if c in '([{': st.append(c)
        elif c in ')]}':
            if not st or st[-1]!=pairs[c]: errs.append('unbalanced '+c); 
            else: st.pop()
        i+=1
    if st: errs.append('unclosed '+''.join(st))
    return errs
# build logical lines
logical=[];incs=False
for idx,raw in enumerate(src,1):
    l=raw.rstrip('\r')
    s=l.strip()
    if incs:
        if s.startswith(')'): incs=False
        continue
    if s.startswith('(') and not EXPR_START.match(l) and re.match(r'^\(\s*(\w+\s*)*$',s):
        incs=True; continue
    if s.startswith('/*'):
        continue
    c=strip_comment(l)
    if not c.strip(): continue
    if CONT.match(c) and logical:
        logical[-1][1]+=' '+c.strip(); continue
    logical.append([idx,c])
bad=0
for idx,c in logical:
    s=c.strip()
    if re.match(r'^[\w$#@]+:\s*$',s) or s.startswith('#') or re.match(r'^[^,\s]*::',s): continue
    if s in ('{','}') or re.match(r'^}?\s*else\s*{?$',s) or re.match(r'^(Loop|loop)\b',s): 
        if not re.match(r'^(Loop|loop)\b',s): continue
    expr=None
    if EXPR_START.match(c):
        expr=s
        # strip trailing { of blocks
        expr=re.sub(r'\{\s*$','',expr)
        expr=re.sub(r'^\}\s*','',expr)
    else:
        m=re.search(r'(^|,)\s*%\s',c)
        if m:
            # the forced expression ends at the next comma outside strings and brackets
            rest=c[m.end():];d=0;q=False;cut=len(rest)
            for k,ch in enumerate(rest):
                if ch=='"': q=not q
                elif not q and ch in '([{': d+=1
                elif not q and ch in ')]}': d-=1
                elif not q and ch==',' and d==0: cut=k;break
            expr=rest[:cut]
            # later % args on the same command
            more=rest[cut+1:]
            while True:
                mm=re.search(r'(^|,)\s*%\s',more)
                if not mm: break
                r2=more[mm.end():];d=0;q=False;c2=len(r2)
                for k,ch in enumerate(r2):
                    if ch=='"': q=not q
                    elif not q and ch in '([{': d+=1
                    elif not q and ch in ')]}': d-=1
                    elif not q and ch==',' and d==0: c2=k;break
                expr+=' , '+r2[:c2]; more=r2[c2+1:]
        elif re.match(r'^\s*(if|while)\s+\w',c): expr=None
    if expr is None: continue
    if re.match(r'^\s*(global|local|static)\b',s): expr=s[len(s.split()[0]):]
    e=scan(expr)
    if e:
        bad+=1; print('%d: %s  |  %s'%(idx,'; '.join(sorted(set(e))),s[:150]))
# calls to functions that do not exist stop AutoHotkey v1 at load time
whole='\n'.join(src)
# functions defined in the other files of the same program count too (BlueFisch.Main.ahk
#   #Includes its module files, and each module is part of BlueFisch.Main.ahk)
import os, glob
here=os.path.dirname(os.path.abspath(sys.argv[1]))
if os.path.basename(sys.argv[1]).startswith('BlueFisch.') and os.path.basename(sys.argv[1]) != 'BlueFisch.ahk':
    for f in glob.glob(os.path.join(here,'BlueFisch.*.ahk')):
        if os.path.abspath(f)!=os.path.abspath(sys.argv[1]):
            whole+='\n'+open(f,encoding='utf-8-sig').read()
defs=set(m.group(1).lower() for m in re.finditer(r'^\s*([A-Za-z_]\w*)\([^)]*\)\s*\{?\s*$',whole,re.M))
BUILTIN=set('''abs acos asc asin atan ceil chr cos dllcall exp fileexist fileopen floor format func getkeyname getkeysc getkeystate getkeyvk il_add il_create il_destroy instr isbyref isfunc islabel isobject isset ln log ltrim lv_add lv_delete lv_deletecol lv_getcount lv_getnext lv_gettext lv_insert lv_insertcol lv_modify lv_modifycol lv_setimagelist max min mod numget numput objaddref objclone objcount objdelete objgetaddress objgetcapacity objhaskey objinsert objinsertat objlength objmaxindex objminindex objnewenum objpop objpush objrawget objrawset objrelease objremove objremoveat objsetcapacity onclipboardchange onerror onexit onmessage ord registercallback regexmatch regexreplace round rtrim sb_seticon sb_setparts sb_settext sin sqrt strget strlen strput strreplace strsplit substr tan trim tv_add tv_delete tv_get tv_getchild tv_getcount tv_getnext tv_getparent tv_getprev tv_getselection tv_gettext tv_modify tv_setimagelist varsetcapacity winactive winexist comobjactive comobjarray comobjconnect comobjcreate comobject comobjenwrap comobjerror comobjflags comobjget comobjmissing comobjparameter comobjquery comobjtype comobjunwrap comobjvalue array object exception loadpicture menugethandle menugetname hotstring inputhook'''.split())
for i,raw in enumerate(src,1):
    l=re.sub(r'"(?:[^"]|"")*"','""',raw); l=re.sub(r'(^|\s);.*','',l)
    for m in re.finditer(r'(?<![\w.%])([A-Za-z_]\w*)\(',l):
        n=m.group(1).lower()
        if n in ('if','while','for','return','and','or','not','until','catch','loop'): continue
        if n not in defs and n not in BUILTIN:
            bad+=1; print('%d: call to a function that does not exist: %s' % (i,m.group(1)))

# an "else" must follow an if: right after the if's { } block, or after its one-line body
#   (AutoHotkey refuses to load with "ELSE with no matching IF")
IFRE=re.compile(r'^(\}\s*)?(else\s+)?(if\b|ifmsgbox|ifwin|ifexist|ifinstring|ifequal|ifnotequal|ifgreater|ifless)',re.I)
code=[l.split(' ;')[0].rstrip('\r').strip() for l in src]
code=[('' if x.startswith(';') else x) for x in code]
def prevcode(j):
    j-=1
    while j>=0 and code[j]=='': j-=1
    return j
def headof(j):
    # j is a line '}' : the line before its matching '{'
    d=0
    while j>=0:
        t=code[j]
        d+=t.count('}')-t.count('{') if t in ('{','}') else 0
        if t=='{' and d==0: return prevcode(j)
        j-=1
    return -1
def iflike(h):
    # a condition continued on lines starting with or / and / , / . belongs to the line above
    while h>=0 and re.match(r'^(or|and)\b|^(,|\.|\|\||&&)',code[h],re.I): h=prevcode(h)
    return h>=0 and bool(IFRE.match(code[h]))
for k,s in enumerate(code):
    if not re.match(r'^(\}\s*)?else\b',s,re.I): continue
    j=prevcode(k)
    ok=False
    if j>=0 and code[j]=='}':
        h=headof(j); ok=iflike(h)
    elif j>=0:
        while j>=0 and re.match(r'^(or|and)\b|^(,|\.|\|\||&&|\?|:)',code[j],re.I): j=prevcode(j)
        h=prevcode(j); ok=iflike(h) or bool(re.match(r'^(else\s+)?if\b.*\)\s*\S',code[j],re.I))
    if not ok:
        bad+=1; print('%d: else with no matching if  |  %s'%(k+1,s[:80]))
print('logical lines:',len(logical),'flagged:',bad)
sys.exit(1 if bad else 0)
