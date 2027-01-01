"""The cards: checking one card file (cards/*.yaml) against the rules and working out what the rules set on it (its answers
as lines, their costs, its key answers, its corrections). No page is made here: feed.py makes the data feed from the result,
and render.py the pages from the feed. Also the data beside the cards: the registry (registry/*.json) and the VirusTotal
lookups (vt/results.json).
"""
import datetime, importlib.util, json, jsonschema, os, re, subprocess, urllib.parse
from rules import (
    ANS, AREAN, DNA, GAMEONLY, HEADER, HELD, KEYS, KMODE, KNAMES, NOPARTLY, ONREQ, QIDS, QMARK, QTXT, RANK, ROOT, SECOND,
    QADDED, RUBRICN, RULESTAG, SCHEMA, SECTIONS, SYM, WITHHELD_EV, WITHHELD_LIM, ans_md, charges, concern_span, heldq, money, verdict, withheld_error)
def glance(A,G,held=()):
    # What each area shows: a scored area's score (rules/scores.md), and the Money label from M1 and M2. A tool that isn't
    # scored, or shows signs of malware, gets no numbers at all, its areas included.
    return {ar:(('–' if G['kind'] in ('notscored','malware') else G['areas'][ar][0]) if ar in G['areas'] else money(A,held)) for ar in AREAN}
def key_answers(f,d,rows,A,SETS,held):
    # The ten key answers: (mark, short answer, whole answer, how a Concern shows). The card writes the answer; its mark comes
    # from the answers it is built from (rules/questions.md), never from the card.
    out={}
    for k,_q,_s,src in KEYS:
        ans=d['key'][k]
        assert not ans.startswith('{'), f+': '+k+': leave out the mark, the build sets it from '+', '.join(src)
        marks=[rows[i][1] for i in src if rows[i].startswith('{')]
        # Rule 9: a key question with a held-back source that is unanswered, or that would come out Good, shows "Held back" and nothing more, with no mark,
        # so the other sources can't make it look Good. A held source that is already a Concern keeps the key answer's mark.
        best=(max if KMODE[k]=='Strongest' else min)(marks,key=RANK.get) if marks else None
        if held & set(src) and (best in (None,'+') or any(not rows[i].startswith('{') for i in held & set(src))):
            assert ans=='Held back (rule 9)', f+': '+k+': a source is held back, so it reads only "Held back (rule 9)"'
            mk=None
        elif marks: mk=best
        else:
            dna=all(rows[i].startswith("Doesn't apply") for i in src)
            assert re.match(r"Doesn't apply\. " if dna else r'Not (checked|allowed)\. ',ans), f+': '+k+': its sources carry no mark, so it starts '+('"Doesn\'t apply."' if dna else '"Not checked." or "Not allowed."')
            mk=None
        # A source the key question must name (scoring.yaml, names): while it is a Concern by default, the answer says so in those words.
        for q,w in KNAMES[k].items():
            assert not (A[q][0]=='!' and A[q][1] in ('Yes','No','Partly')) or w in ans.lower(), f+': '+k+': '+q+' is a Concern, so the answer must say "'+w+'"'
        head=re.match(r'[^.;]+',ans).group(0)
        assert len(head)<=24, f+': '+k+': the first part, before "." or ";", is the short answer and must fit 24 characters'
        # A Concern key answer shows the costliest of its Concern sources, like the answers, lines and rows do.
        out[k]=(mk,head,ans,concern_span([i for i in src if A[i][0]=='!'],A,SETS,None)[1] if mk=='!' else None)
    return out
def answer_rows(f,d,held):
    # Every answer as one line: its mark, verdict and text ({question: line}), in the order the areas show them, checked
    # against the rules.
    rows={}
    # The card answers the questions of the rubric version it was asked (rules/questions.md, "When a question is added"): one
    # added since is "Not asked yet" until the tool's next re-check, and costs nothing; every other question is answered.
    asked=int(d['asked'][1:])
    # A tool for another game, or for none (Game row Other): the questions about MX Bikes or GP Bikes themselves don't apply.
    other=games(d['header'])==['Other']; dna=DNA|GAMEONLY if other else DNA
    assert asked<=RUBRICN, f+': asked '+d['asked']+', a rubric version after the current one'
    later=[q for q in QIDS if QADDED.get(q,0)>asked]
    missing=[q for q in QIDS if q not in d['answers'] and q not in later]; extra=[q for q in d['answers'] if q not in QTXT]
    assert not missing, f+': unanswered '+', '.join(missing)
    assert not extra, f+': unknown question '+', '.join(extra)
    early=[q for q in later if q in d['answers']]
    assert not early, f+': answers '+', '.join(early)+', added after the questions it was asked ('+d['asked']+'); once every question is answered, raise asked'
    for q in later:
        d['answers'][q]={'verdict':'Not asked yet','text':f'Added to the questions in rubric v{QADDED[q]}, after this analysis; the tool\'s next re-check answers it.','evidence':'-'}
    for i in [q for k in SECTIONS.values() if k for q in QIDS if q[0]==k]:
        x=d['answers'][i]; ev=x['evidence']
        e=withheld_error(i,x); assert not e, f+': '+e
        # Rule 9: an answer the "Held back" row names says so on its own line too, so its verdict isn't read as the whole story.
        ans=ans_md(x)+('' if i not in held or x['text'].startswith('Held back') else ' An item on this question is held back (rule 9); it counts at its highest cost until it is published.')
        assert ANS.match(ans), f+': '+i+' answer must start with a mark and Yes, "Yes, not by default.", "Yes, on request.", No or Partly, or with "Not checked.", "Not allowed." or "Doesn\'t apply." and the reason'
        assert not (i in NOPARTLY and ans[4:].startswith('Partly')), f+': '+i+' has no Partly (see questions.md)'
        assert not (ans.startswith("Doesn't apply") and i not in dna), f+': '+i+' can\'t be answered "Doesn\'t apply"'+(' (only on a card whose Game row is Other)' if i in GAMEONLY else '')
        assert not (other and i in GAMEONLY) or ans.startswith("Doesn't apply"), f+': '+i+' asks about MX Bikes or GP Bikes themselves, so on a card whose Game row is Other it is "Doesn\'t apply."'
        assert ev.strip() and (ev.strip()!='-' or ans.startswith('Not ')), f+': '+i+' has no evidence'
        mv=re.match(r'\{(.)\} (Yes|No|Partly)\b',ans)
        if mv: assert mv.group(1) in QMARK[i][mv.group(2)], f+': '+i+' '+mv.group(2)+' can\'t be marked {'+mv.group(1)+'} (see the Yes and No columns in questions.md)'
        if i in ONREQ and ans[4:].startswith('Yes'): assert (ans[1]=='~')==ans[4:].startswith('Yes, on request'), f+': '+i+' is a Note when the answer is "Yes, on request", and a Concern for any other Yes'
        assert not re.fullmatch(r'`?(strings|objdump|file|source|readme|manual|changelog)`?\.?',ev.strip(),re.I), f+': '+i+' evidence names only a tool or a file kind; say which file and what it finds, so anyone can repeat it'
        # Rule 1: every answer links its evidence (a pinned link, or a file in this repository: a run's evidence, or the
        # output of the commands it names, from lab/evidence/<card>/run.sh), and a line that names a command links its output.
        if not ans.startswith(('Not ',"Doesn't")) and ev.strip()!=WITHHELD_EV:
            assert re.search(r'https://|lab/',ev), f+': '+i+' links no evidence; link the code, or the output of the command it names (lab/evidence/)'
            assert not re.search(CMDS,ev) or 'lab/' in ev, f+': '+i+' names a command; link its output (lab/evidence/<card>/run.sh)'
        rows[i]=ans
    return rows
# A line that names one of these commands links the command's output.
CMDS=r'objdump|`strings|strings -el|`file`|git log|git grep|[Ss]earch|`diff`|7-Zip'
# The verdicts an answer can have: the schema's list, each of which verdict() and the checks below know.
assert SCHEMA['$defs']['answer']['properties']['verdict']['enum']==['Yes','Yes, not by default','Yes, on request','No','Partly','Not checked','Not allowed',"Doesn't apply"] and SCHEMA['$defs']['answer']['properties']['mark']['enum']==list(SYM), 'card.schema.json: the verdicts or marks changed; teach site/build.py (verdict(), ANS) the new ones'
def check_files(d):
    top=[x for x in d['files'] if 'inside' not in x]
    assert all(any(k.get('inside')==x['name'] for x in top) for k in d['files'] if 'inside' in k), 'files: "inside" must name a file listed without "inside"'
def files_table(f,d):
    # Files checked as table rows (File, Inside, SHA-256, VirusTotal, Note; each cell card Markdown): one row per file, files inside a download right after it, with the latest VirusTotal lookup (vt/results.json).
    vt=VT.get(f,{})
    def cell(h):
        r=vt.get(h)
        if not r: return 'Not looked up'
        if r.get('error'): return 'Lookup failed'
        if not r.get('found'): return 'Not on VirusTotal'+(f' (uploaded {r["uploaded"]}, scan pending)' if r.get('uploaded') else '')
        return f'[{r["flagged"]} of {r["engines"]}]({r["permalink"]})'
    rows=[]
    for x in [x for x in d['files'] if 'inside' not in x]:
        for y in [x]+[k for k in d['files'] if k.get('inside')==x['name']]:
            name=f'`{y["name"]}`' if y['name']!='Zip' else 'Zip'
            rows.append((name,f'`{y["inside"]}`' if y.get('inside') else '-',f'`{y["sha256"]}`',cell(y["sha256"]),y.get("note","")))
    return rows
# The name a table in an area section is folded under, by its columns.
FOLDNAME={('What','Where to','When','Switch'):'Connections found',('What','Where in the game','When'):'Changes to the game found'}
LIMS={}
REPO='https://github.com/thomas4f/mxb-facts/'
try: COMMIT=subprocess.run(['git','-C',ROOT,'rev-parse','HEAD'],capture_output=True,text=True,check=True).stdout.strip()
except (OSError,subprocess.CalledProcessError): COMMIT=''
assert re.fullmatch(r'[0-9a-f]{40}',COMMIT), 'site/build.py needs the repository\'s git history, for the commit that test-host evidence and the For authors check point at'
# The commit the rules release tags (rules.RULESTAG), or this commit until the release exists: the build that makes it runs at the
# commit it tags (tools/rules_release.py), and a pull request's build shows what that commit will be called.
_rc=subprocess.run(['git','-C',ROOT,'rev-parse','-q','--verify',RULESTAG+'^{commit}'],capture_output=True,text=True)
RULESCOMMIT=_rc.stdout.strip() if _rc.returncode==0 else COMMIT
assert _rc.returncode==0 or not os.environ.get('NEED_RULES_TAG'), 'the published site (NEED_RULES_TAG, set only by the Pages build) needs the tag '+RULESTAG+', which the Publish workflow\'s rules release job makes before the build (tools/rules_release.py): without it, the authors\' check would pin this commit under that tag'
CORRFORM=REPO+'issues/new?template=correction.yml'
REQFORM=REPO+'issues/new?template=analyse-tool.yml'  # a request to analyse a tool, or to re-check a new release
SITEURL='https://thomas4f.github.io/mxb-facts/'
VERSION_RE=r'[A-Za-z0-9][A-Za-z0-9._+-]{0,40}'  # a version as it may appear in a badge or page address

def bare_version(v):
    # A version as cards write it: without the leading v of a tag (v1.2.0 is 1.2.0).
    return v[1:] if v[:1] in 'vV' and v[1:2].isdigit() else v

def pending_versions(card_versions, newest_card_iso, sources):
    # The releases the daily inventory has seen (registry/releases.json, one entry per place the tool publishes) that are newer
    # than the tool's newest card and have no card yet, under the version as published and without its leading v. A source
    # without a date, or dated on or before the newest card's analysis, is not "newer": an old or lagging entry gets nothing.
    out=set()
    for src in sources.values():
        if not isinstance(src,dict): continue
        v,d=src.get('version'),src.get('date') or ''
        if not v or not re.fullmatch(VERSION_RE,v) or not re.fullmatch(r'\d{4}-\d{2}-\d{2}',d) or d<=newest_card_iso: continue
        if v in card_versions or bare_version(v) in card_versions: continue
        out|={v,bare_version(v)}
    return sorted(out)
def version_order(a, b):
    # -1, 0 or 1 when two version numbers compare by their numbers (1.10 after 1.9), else None (no digits in one of them).
    x,y=[int(n) for n in re.findall(r'\d+',bare_version(a))],[int(n) for n in re.findall(r'\d+',bare_version(b))]
    if not x or not y: return None
    return (x>y)-(x<y)
def place_state(hashes, ours, card_version, analysed_iso, date, v=None):
    # A place's status on a tool page ("Where it's published"): one question, how its release compares with the one this
    # card analysed. Hashes decide first: every hashed file one the card lists (or some, under the card's version, beside a
    # file the card doesn't list such as a checksum) is the same; other files are newer when dated after the analysis (as
    # newer_releases), else older. Without hashes the version decides: the card's own version is the release it names, and
    # another compares by its numbers. Nothing to compare is "can't tell". Returns (state, version shown or None).
    vb=bare_version(v) if v else None
    if hashes:
        if hashes<=ours or (hashes&ours and vb==bare_version(card_version)): return ('same',None)
        return ('newer' if (date or '')>analysed_iso else 'older', vb)
    if v is None: return ('unknown',None)
    o=version_order(v,card_version)
    if vb==bare_version(card_version) or o==0: return ('same',None)
    if o is None: return ('newer',vb) if (date or '')>analysed_iso else ('unknown',None)
    return ('newer' if o>0 else 'older', vb)
def link_state(urls, repo, card_version):
    # A mods page with no file of its own whose download buttons link GitHub (releases_fetch.py, points_to), compared as
    # place_state does by the release each button names: a release tag compares by its version; GitHub's newest release, or
    # the repository or its release list (whose newest release GitHub shows first), takes the GitHub tile's status
    # ("follows"); another repository names no release of this tool. The page says the most any one button shows.
    def one(url):
        if '/'.join(url.split('/')[3:5]).lower()!=(repo or '').lower(): return ('unknown',None)
        m=re.search(r'/releases/(?:tag|download)/([^/]+)',url)
        if not m: return ('follows',None)
        o=version_order(m[1],card_version)
        if o is None: return ('unknown',None)
        return ('same',None) if o==0 else ('newer' if o>0 else 'older',bare_version(m[1]))
    order=['same','follows','newer','older','unknown']
    return min((one(u) for u in urls), key=lambda st: order.index(st[0]))
def button_links(urls, repo):
    # What a mods page's download buttons point at (points_to), in words, for its tile: each GitHub release by its number,
    # GitHub's newest release, the repository, or another repository; never the link itself (the site links no downloads).
    out=[]
    for url in urls:
        m=re.search(r'/releases/(?:tag|download)/([^/]+)',url)
        if '/'.join(url.split('/')[3:5]).lower()!=(repo or '').lower(): w='another GitHub repository'
        elif '/releases/latest' in url: w="GitHub's newest release"
        elif m: w='GitHub release '+bare_version(m[1])
        else: w='the GitHub repository'
        if w not in out: out.append(w)
    return ', '.join(out)
def newer_releases(card_versions, card_hashes, newest_card_iso, sources, shared=frozenset()):
    # The releases the daily inventory has seen that are newer than the tool's newest card, for the "newer release" notice on
    # its pages: one per place it publishes, newest first. Newer by the daily run's own rule (tools/releases_fetch.py): none
    # of its files is one a card lists, and its version is none a card has; and, as for the badges, dated after the newest
    # card's analysis, so an old or lagging entry gets nothing. A mods-site post names no version: its file's SHA-256 decides,
    # and a place with neither a version nor a hash (Mega, Drive) can't show anything.
    out=[]
    for place,src in sources.items():
        if not isinstance(src,dict): continue
        v,d=src.get('version'),src.get('date') or ''
        if not re.fullmatch(r'\d{4}-\d{2}-\d{2}',d) or d<=newest_card_iso: continue
        if v is not None and (not re.fullmatch(VERSION_RE,v) or v in card_versions or bare_version(v) in card_versions): continue
        hashes={(f.get('sha256') or '').lower() for f in src.get('files',[])}-{''}
        # A mods-site post's buttons are each a file players get: one no card lists is enough (shared: the files on the cards
        # of other tools tied to the same post, a page offering two editions). A release elsewhere also
        # carries files no card needs (a checksum), so there one file a card lists is enough to count it as analysed.
        if (hashes<=card_hashes|shared if place in {k for k,_ in SITES.values()} else hashes & card_hashes) or (v is None and not hashes): continue
        where={'github':'GitHub'}.get(place) or next((n for k,n in SITES.values() if k==place),None) or urllib.parse.urlsplit(src.get('url') or '').hostname or place
        out.append({'version':bare_version(v) if v else None,'where':where,'url':src.get('via') or src.get('url') or '','date_iso':d,
                    'date':datetime.date.fromisoformat(d).strftime('%d %b %Y').lstrip('0')})
    return sorted(out,key=lambda x:x['date_iso'],reverse=True)
# Open corrections per card: question -> issue numbers. While one is open, each answer it names shows a neutral marker; nothing else moves.
CORR={}
def correction_link(card,q,ans=''):
    # The correction form (.github/ISSUE_TEMPLATE/correction.yml) filled in from the link: its "card" field, the title, and the
    # "answer" field with the question and the answer as the card gives it now (mark in words, links as "text (url)"),
    # cut at 1500 characters so the link stays well inside what GitHub accepts.
    a=re.sub(r'^\{([+~!])\} ',lambda m:{'+':'Good','~':'Note','!':'Concern'}[m.group(1)]+': ',ans)
    a=re.sub(r'\[([^\]]+)\]\(([^)]+)\)',r'\1 (\2)',a).replace('`','')
    if len(a)>1500: a=a[:1497].rsplit(' ',1)[0]+'…'
    return CORRFORM+'&'+urllib.parse.urlencode({'title':f'Correction: {card} {q}','card':card,'line':f'{q}: {QTXT[q]}'+(f'\n\nThe answer now: {a}' if a else '')})
CORRTIP='A correction about this answer is under review. Nothing on the card changes until it is decided.'
CKIND={'correction':'Correction','missing':'Something missing','context':'Author\'s context'}
def corrections_md(f,d):
    # The card's Corrections section (rules/template.md, "Sections"): every correction sent about it, and how to send one.
    cs=d.get('corrections',[]); CORR[f]={}
    day=lambda x: datetime.datetime.strptime(x,'%d %b %Y').date()
    assert len({c['issue'] for c in cs})==len(cs), f+': a correction is listed twice'
    out=[]
    for c in cs:
        n=c['issue']; qs=', '.join('{q:'+q+'}' for q in c['questions']) or 'the card as a whole'
        assert all(q in QIDS for q in c['questions']), f+': correction #'+str(n)+' names an unknown question'
        # Only the questions the comment itself names are listed. A correction or something missing names at least one; the
        # author's context may name none, and marks no answer: it adds to the card, it doesn't dispute it.
        ctx=c.get('kind')=='context'
        assert ctx or c['questions'], f+': correction #'+str(n)+' is a '+c.get('kind','correction')+', so it names the questions it is about'
        link=f'{CKIND[c.get("kind","correction")]} [#{n}]({REPO}issues/{n})'
        if c['status']=='open':
            assert 'closed' not in c and 'reason' not in c, f+': correction #'+str(n)+' is open, so it has no "closed" date or "reason" yet'
            if not ctx:
                for q in c['questions']: CORR[f].setdefault(q,[]).append(n)
            out.append('- '+('' if ctx else '<span class="mark corr">Under review</span> ')+f'{link}, sent {c["opened"]}, about {qs}. '+('It adds context and marks no answer.' if ctx else 'Nothing on the card changes until it is decided.'))
        else:
            assert c.get('closed') and c.get('reason'), f+': correction #'+str(n)+' is '+c['status']+', so it needs the "closed" date and a "reason"'
            assert day(c['closed'])>=day(c['opened']), f+': correction #'+str(n)+' is closed before it was sent'
            # A comment that changes the card ("fixed") has its history row, linking the issue; "noted" changes nothing.
            if c['status']=='fixed': assert any(f'issues/{n})' in r['change'] for r in d['history']), f+': correction #'+str(n)+' is fixed, so a Card history row links its issue'
            out.append(f'- {link}, about {qs}: {c["status"]} on {c["closed"]}. {c["reason"]}')
    out.append(('' if out else 'No correction has been sent about this card. ')+f'Something wrong, missing, or context to add? [Suggest a correction]({CORRFORM}), with its evidence; it shows here, and on the answer it names, until it is decided. If you made this tool, see [For authors](#authors).')
    return '\n'.join(out[:-1])+('\n\n' if len(out)>1 else '')+out[-1]
def no_html(f,d,p='card'):
    # Card text is Markdown without HTML, and its links go to https addresses: it comes partly from releases and authors'
    # pages, and a tag or a javascript: link in it would reach the page as it stands. Inside `code`, < is shown as text.
    if isinstance(d,dict): [no_html(f,v,p+'.'+str(k)) for k,v in d.items()]
    elif isinstance(d,list): [no_html(f,v,f'{p}[{i}]') for i,v in enumerate(d)]
    elif isinstance(d,str):
        t=re.sub(r'`[^`]*`','',d); m=re.search(r'<[A-Za-z/!?]',t)
        # An image would load from another site on every visit; card text has none.
        assert '![' not in t, f+': '+p+' holds a Markdown image ("'+t[t.index('!['):t.index('![')+30]+'"); cards link, they don\'t embed'
        assert not m, f+': '+p+' holds HTML ("'+t[m.start():m.start()+30]+'"); put it in `code`, or write &lt;'
        bad=[u for u in re.findall(r'\]\(([^)\s]*)',t) if not u.startswith('https://')]
        # A reference-style link ([text][ref] with "[ref]: address" on its own line) would slip past the check above.
        bad+=re.findall(r'(?m)^[\s>*+\-\d.]*\[[^\]]+\]:\s*\S+',t)
        assert not bad, f+': '+p+' links somewhere other than an https address: '+', '.join(bad)
def linked(f,d):
    # The card with every path into lab/ turned into a link (lablinks), for everything that is shown.
    if isinstance(d,dict): return {k:linked(f,v) for k,v in d.items()}
    if isinstance(d,list): return [linked(f,v) for v in d]
    return lablinks(f,d) if isinstance(d,str) else d
def strings(d):
    # Every piece of text a card holds.
    if isinstance(d,dict): return [s for v in d.values() for s in strings(v)]
    if isinstance(d,list): return [s for v in d for s in strings(v)]
    return [d] if isinstance(d,str) else []
def validator(schema):
    # jsonschema.validate(), with the schema checked once instead of on every call: the same check and the same error.
    cls=jsonschema.validators.validator_for(schema); cls.check_schema(schema); v=cls(schema)
    def validate(obj):
        e=jsonschema.exceptions.best_match(v.iter_errors(obj))
        if e is not None: raise e
    return validate
CARDV=validator(SCHEMA)
def check_card(f,raw):
    # One card, checked against the schema and the rules, with what the rules work out from it: its answers as lines
    # ("rows"), their verdicts ("A") and costs ("SETS"), the held-back questions and the key answers. Nothing here is HTML:
    # feed.py makes the feed from this.
    CARDV(raw); no_html(f,raw)
    check_files(raw)
    # T2 is Yes only when a "What it says vs what it does" claim reads "Doesn't match" (rules/template.md, section 9): a Partly
    # claim leaves it No, the same on every card.
    says=[r['Verdict'] for s in raw['sections'] if s['title']=='What it says vs what it does' for b in s['blocks'] for r in b.get('rows',[])]
    assert raw['answers']['T2']['verdict']!='Yes' or any(v.startswith("Doesn't match") for v in says), f+': T2 is Yes, so a claim under "What it says vs what it does" reads "Doesn\'t match"'
    # Rule 9: a published card whose release has a problem that isn't public yet says so in one row, whose one text the schema
    # fixes. Nothing else on the card may hint at it, in the words the private card used for it. ("Details withheld (rule 9)."
    # is about protected content and stays.)
    if 'Security problem' in raw['header']:
        assert 'Held back' not in raw['header'], f+': a card has a "Security problem" row or a "Held back" row, never both (rule 9)'
        hint=re.search(r'held[ -]back|on hold|security (?:problem|issue|flaw|hole)|vulnerab|exploit',json.dumps({k:v for k,v in raw.items() if k!='header'}|{'header':{k:v for k,v in raw['header'].items() if k!='Security problem'}}),re.I)
        assert not hint, f+': "'+hint.group(0)+'" hints at the problem; only the "Security problem" row mentions it (rule 9)'
    # Rule 9: a card that waits as a whole stays private, since its "Held back" row names the questions a held item touches. With PUBLISH=1, as in Check cards on every pull request and in the Pages build, it is refused, so it
    # never reaches main; a local build still checks it.
    assert not (raw['header'].get('Held back') and os.environ.get('PUBLISH')=='1'), f+': it has a "Held back" row, so it isn\'t published until the hold ends (rule 9)'
    assert not set(raw['header'])-set(HEADER), f+': unknown header rows '+', '.join(set(raw['header'])-set(HEADER))
    # A Yes on a question with second_check (rules/scoring.yaml) is confirmed by a second check with another method, named
    # with its evidence; only such an answer has one.
    for q,x in raw['answers'].items():
        assert ('second_check' in x)==(q in SECOND and x['verdict'].startswith('Yes')), f+': '+q+(' has a second check, which only a Yes on '+', '.join(sorted(SECOND))+' takes' if 'second_check' in x else ' Yes needs its second check (another method, with its evidence)')
        if 'second_check' in x:
            # The second check links its own evidence, like any answer, and not only what the first one linked.
            sc=x['second_check']; links=set(re.findall(r'https://\S+|lab/[^\s`;,)]+',sc))
            assert links, f+': '+q+' second check links no evidence; link the code, the run or the command output (lab/evidence/) it rests on'
            assert links-set(re.findall(r'https://\S+|lab/[^\s`;,)]+',x.get('evidence',''))), f+': '+q+' second check links only the first check\'s evidence; a second check uses another method, with its own evidence'
            assert not re.search(CMDS,sc) or 'lab/' in sc, f+': '+q+' second check names a command; link its output (lab/evidence/<card>/run.sh)'
    d=linked(f,raw); h=d['header']
    # Rule 9: an item held back from the card names its questions. Its dates (author told, 30 days at most) are kept
    # privately by the maintainer, not in the repository, so the build doesn't read them.
    assert not h.get('Held back') or re.match(HELD,h['Held back']), f+': "Held back" must read "<n> item(s) (rule 9): <question IDs>"'
    held=heldq(h.get('Held back'))
    # The game demos the card's real-game runs used (each run's host.log in lab/results/<card>/), named in its "Tested in" row.
    demos=tested_in(f)
    want='; '.join(f"{x['name']}, installer SHA-256 `{x['sha256']}`" for x in demos)
    assert h.get('Tested in','')==want, f+(': its real-game runs used '+want+', so its "Tested in" row reads exactly that' if want else ': no real-game run in lab/results/ names a demo, so it has no "Tested in" row')
    assert all(DEMO_GAME[x['game']] in games(h) for x in demos), f+': a real-game run used a demo of a game its Game row doesn\'t name'
    rows=answer_rows(f,d,held)
    for q in held: assert q in rows and not rows[q].startswith('{+}'), f+': '+q+' is touched by a held-back item, so it can\'t be Good'
    A={q:verdict(rows[q]) for q in rows}; SETS=charges(A,held)
    sec={s['title']:s['blocks'] for s in d['sections']}
    assert not set(sec)-set(SECTIONS), f+': unknown sections '+', '.join(set(sec)-set(SECTIONS))
    # Limits of this analysis: only "limits" blocks there, and only there; each names real questions, and each answer it names links back to it.
    assert all(('limits' in b)==(s['title']=='Limits of this analysis') for s in d['sections'] for b in s['blocks']), f+': "Limits of this analysis" holds only limits blocks, and limits blocks go only there'
    LIMS[f]={}
    assert len(sec.get('Limits of this analysis',[]))<=1, f+': "Limits of this analysis" is one limits block'
    for b in sec.get('Limits of this analysis',[]):
        for n,x in enumerate(b['limits']):
            assert len(set(x['questions']))==len(x['questions']), f+': limit '+str(n+1)+' names a question twice'
            for q in x['questions']:
                assert q in QIDS, f+': a limit names the unknown question '+q
                # Rule 9: a limit doesn't point at a held-back question; the "Held back" row says all there is to say.
                assert q not in held, f+': limit '+str(n+1)+' names '+q+', which is held back (rule 9)'
                LIMS[f].setdefault(q,[]).append(n)
    # Rule 9, protected content: a card that withholds how a tool gets at it says so once under Limits, naming no question.
    wq=[q for q,x in d['answers'].items() if x['evidence'].strip()==WITHHELD_EV]
    wl=[x for b in sec.get('Limits of this analysis',[]) for x in b['limits'] if x['text'].rstrip().endswith(WITHHELD_LIM)]
    assert bool(wq)==bool(wl), f+(': '+', '.join(wq)+' withholds the how, so one limit ends "'+WITHHELD_LIM+'"' if wq else ': a limit says something is withheld, but no answer withholds it')
    assert len(wl)<=1 and not any(x['questions'] for x in wl), f+': the "withheld" limit is one line and names no question'
    for title,k in SECTIONS.items():
        for b in sec.get(title,[]):
            if 'table' in b:
                assert all(set(r)-{'mark','questions','answers'}==set(b['table']) for r in b['rows']), f+': a table row has other columns than '+', '.join(b['table'])
                assert not k or tuple(b['table']) in FOLDNAME, f+': no fold name for a table with columns '+', '.join(b['table'])+' (add one to FOLDNAME)'
            # A claim from the tool's own docs that Matches what it does may name the Concern answers whose behaviour it names
            # (answers): each of them then says so beside its mark, so a Concern that is what the tool says it does doesn't read as
            # a hidden one. It changes no mark or cost.
            for x in b.get('rows',[]):
                if 'answers' not in x: continue
                assert title=='What it says vs what it does' and x.get('Verdict','').startswith('Matches'), f+': only a claim that Matches names answers ('+x.get('Claim','')[:50]+')'
                qs=x['answers']
                assert all(q in QIDS for q in qs) and len(set(qs))==len(qs), f+': a claim names an unknown answer, or one twice: '+', '.join(qs)
                assert all(d['answers'].get(q,{}).get('mark')=='concern' for q in qs), f+': a claim names answers that aren\'t Concerns: '+', '.join(q for q in qs if d['answers'].get(q,{}).get('mark')!='concern')
            # A Concern line or table row sits in an area section and names the answers it backs; it shows the costliest of them.
            for x in b.get('rows',[b]):
                if x.get('mark')!='concern':
                    assert 'questions' not in x, f+': only a Concern line names questions'
                    continue
                assert k, f+': a Concern line goes in an area section'
                qs=x.get('questions',[])
                assert qs, f+': a Concern line or row names the questions it backs ('+(x.get('text') or x.get('What',''))[:50]+')'
                assert all(q in QIDS for q in qs) and len(set(qs))==len(qs), f+': a Concern line names an unknown question, or one twice: '+', '.join(qs)
                assert concern_span(qs,A,SETS,k), f+': a Concern line backs only answers that aren\'t Concerns: '+', '.join(qs)
    return {'f':f,'raw':raw,'d':d,'h':h,'name':d['tool'],'ver':d['version'],'rows':rows,'A':A,'SETS':SETS,'held':held,'sections':sec,'demos':demos,
            'key':key_answers(f,d,rows,A,SETS,held),'corrections':corrections_md(f,d)}
# The game demos (lab/real-game/games.json, read through its games.py) and the game each one is: its key there, as the Game row names it.
_gs=importlib.util.spec_from_file_location('games',ROOT+'lab/real-game/games.py'); GAMESPY=importlib.util.module_from_spec(_gs); _gs.loader.exec_module(GAMESPY)
DEMO_GAME={'mxbikes':'MX Bikes','gpbikes':'GP Bikes'}
assert set(GAMESPY.GAMES)==set(DEMO_GAME), 'lab/real-game/games.json: name each game in DEMO_GAME (site/cards.py)'
def tested_in(f):
    # Each demo a card's real-game runs used, once, in the order of games.json: the "game:" line of every host.log under
    # lab/results/<card>/ (lab/real-game/run.sh and windows/run.ps1 write it). Every demo a card used stays in games.json.
    base=ROOT+'lab/results/'+f[:-len('.yaml')]+'/'; shas=set()
    for run in sorted(os.listdir(base)) if os.path.isdir(base) else ():
        p=base+run+'/host.log'
        m=os.path.isfile(p) and re.match(r'game: .*installer SHA-256 ([0-9a-f]{64})\s*$',open(p,errors='replace').readline())
        if m:
            assert GAMESPY.by_sha(m.group(1)), p+': names a demo lab/real-game/games.json doesn\'t list; keep every demo a card used there'
            shas.add(m.group(1))
    return [GAMESPY.pick(k,v['version']) for k,g in GAMESPY.GAMES.items() for v in g['versions'] if v['sha256'] in shas]
# Every file git tracks and every folder above one: Publish and the site checks check out only the host.log files of
# lab/results/, so evidence there is found in git when it isn't on the disk.
_ls=subprocess.run(['git','-C',ROOT,'ls-files','-z'],capture_output=True,text=True)
TRACKED=set(_ls.stdout.split('\0'))-{''} if _ls.returncode==0 else set()
TRACKED_DIRS={x.rsplit('/',i)[0] for x in TRACKED for i in range(1,x.count('/')+1)}
# When each card's file came into the repository (seconds since 1970): which of the cards analysed on one day was published last. By card
# id, from git. A file moved or renamed counts as new, and a card not committed yet as the newest of all.
def cards_added(log,ids):
    when={}; at=0
    for x in log.splitlines():  # newest commit first, so the last time a card is named is its first commit
        if x.startswith('@'): at=int(x[1:])
        elif x.startswith('cards/') and x.endswith('.yaml'): when[x[len('cards/'):-len('.yaml')]]=at
    return {i:when.get(i,max(when.values(),default=0)+1) for i in ids}
_al=subprocess.run(['git','-C',ROOT,'log','--no-renames','--diff-filter=A','--format=@%ct','--name-only','--','cards/'],capture_output=True,text=True)
ADDED=cards_added(_al.stdout if _al.returncode==0 else '',[x[:-len('.yaml')] for x in os.listdir(ROOT+'cards') if x.endswith('.yaml')])
def lablinks(f,t):
    # Evidence from the test host is named by its path in this repository; the build checks it exists and links it at
    # the commit the site is built from, so the link keeps showing that file as it was.
    def one(m):
        p=m.group(1); isdir=os.path.isdir(ROOT+p) or p.rstrip('/') in TRACKED_DIRS
        assert isdir or os.path.exists(ROOT+p) or p in TRACKED, f+': evidence '+p+' is not in the repository'
        return f'[`{p}`]({REPO}{"tree" if isdir else "blob"}/{COMMIT}/{p.rstrip("/")})'
    return re.sub(r'(?<!\[)`(lab/[^`\s]+)`',one,t)
REG=json.load(open(ROOT+'registry/tools.json'))
VT=json.load(open(ROOT+'vt/results.json'))['cards']
JUDGE=r'\b(safe|unsafe|spyware|malicious|shady|sketchy|trustworthy|untrustworthy|dangerous|harmful|scam|scammy|legit|sneaky|dodgy|creepy|invasive)\b'
# Each game's mods site: the registry key, its snapshot and the card's header row.
SITES={'MX Bikes':('mxb-mods','mxb-mods.com'),'GP Bikes':('gpb-mods','gpb-mods.com')}
MM={k:json.load(open(ROOT+'registry/'+k+'.json')) for k,_ in SITES.values()}
def games(h): return ['Other'] if h['Game'].startswith('Other') else h['Game'].split('; ')  # the games a card's Game row names, MX Bikes first, or ['Other']
def sites(h):
    # The mods sites a card names a row for: each game's own, or for a tool for another game (Other), the ones its header names.
    return [g for g in SITES if g in games(h)] if games(h)!=['Other'] else [g for g,(_k,ms) in SITES.items() if h.get(ms)]
SLUG={c:s for s,e in REG.items() for c in e['cards']}
def card_list(reg,files):
    # Every card with its tool, from registry/tools.json, the one list of them: [(card file, tool)], tools by slug, each tool's
    # cards in its own order, oldest first. files is what cards/ holds: every .yaml there must be listed, once, under its own tool,
    # the one with the longest slug its name starts with (mx-dirt-mod-21g-1.9.0.yaml is not mx-dirt-mod's).
    F='registry/tools.json: '
    out=[(f,s) for s in sorted(reg) for f in reg[s]['cards']]; listed=[f for f,_s in out]; have={f for f in files if f.endswith('.yaml')}
    twice=sorted({f for f in listed if listed.count(f)>1}); assert not twice, F+'listed twice: '+', '.join(twice)
    bad=[f'{f} is in cards/ but not listed' for f in sorted(have-set(listed))]+[f'{f} is listed but not in cards/' for f in sorted(set(listed)-have)]
    assert not bad, F+'; '.join(bad)
    for f,s in out:
        own=max((t for t in reg if f.startswith(t+'-')),key=len,default=None)
        assert own==s, F+f'{f} is listed under {s}, but its name is '+(f'a card of {own}' if own else 'no tool\'s')
    return out
def load_features(raw,newest,changed=None):
    # registry/features.yaml, checked (its header says what it holds): the groups as [{name, features: [{id, name, what, tools:
    # [{id, games}]}]}], games None where the feature holds for every game of the tool; and the day each listed tool's page was
    # read. newest gives each tool's newest card, as (file, may it be analysed). A tool with a card must be in a feature, and its
    # features gone through for that card (checked), so a new card can't leave the page behind. changed gives the day each tool's
    # mods-site page last changed: a later one is printed.
    F='registry/features.yaml: '
    assert set(raw)=={'read','versions_of','groups','checked'}, F+'it holds read, versions_of, groups and checked'
    carded=set(newest); names={}
    same=raw['versions_of'] or {}; bad=(set(same)|set(same.values()))-carded
    assert not bad, F+'versions_of names tools with no card: '+', '.join(sorted(bad))
    ids=set(); listed=set(); out=[]
    for g in raw['groups']:
        fs=[]
        for x in g['features']:
            assert set(x)=={'name','what','tools'} and x['tools'], F+f'{x.get("name")}: a feature has a name, what, and at least one tool'
            i=re.sub(r'[^a-z0-9]+','-',x['name'].lower()).strip('-'); assert i not in ids, F+'two features are named '+x['name']; ids.add(i)
            ts=[]
            for t in x['tools']:
                s,gs=next(iter(t.items())) if isinstance(t,dict) else (t,None)
                assert s in carded, F+f'{x["name"]}: {s} is not a tool with a card in registry/tools.json'
                assert s not in same, F+f'{x["name"]}: {s} is a version of {same[s]}; list that one'
                assert s not in [y['id'] for y in ts], F+f'{x["name"]}: {s} is listed twice'
                ts.append({'id':s,'games':gs}); listed.add(s); names.setdefault(s,set()).add(x['name'])
            fs.append({'id':i,'name':x['name'],'what':x['what'],'tools':ts})
        out.append({'name':g['name'],'features':fs})
    own={k:str(v) for k,v in raw['read'].items()}; base=own.pop('all',None)
    assert base and set(own)<=listed, F+'read holds "all" and listed tools only: '+', '.join(sorted(set(own)-listed))
    assert all(re.fullmatch(r'\d{4}-\d\d-\d\d',d) for d in (base,*own.values())), F+'a read date is written 2026-12-31'
    read={s:own.get(s,base) for s in sorted(listed)}; late=[s for s in read if (changed or {}).get(s,'')>read[s]]
    if late: print('the page changed after it was read for registry/features.yaml: '+', '.join(late))
    # A tool whose newest card shows it does none of these jobs stands under checked alone, with none: why.
    seen=raw['checked']; empty={s for s in seen if 'none' in seen[s]}; bad=sorted(s for s in empty if s in listed or s in same or s not in carded or set(seen[s])!={'card','none'} or not str(seen[s]['none'] or '').strip())
    assert not bad, F+'checked: none says why a tool with a card offers no feature here, for one listed in none: '+', '.join(bad)
    left=sorted(carded-listed-set(same)-empty); assert not left, F+'list each tool with a card under each feature it offers: '+', '.join(left)
    odd=set(seen)^(listed|empty)
    assert not odd, F+'checked holds every listed tool, and one with none, and no other: '+', '.join(sorted(odd))
    stale=[s for s in sorted(seen) if seen[s].get('card')!=newest[s][0]]
    assert not stale, F+'go through every feature for the newest card (prompts/analyse-tool.md, step 9), then name it under checked: '+', '.join(f'{s} ({newest[s][0]})' for s in stale)
    for s,c in seen.items():
        assert set(c)<={'card','confirmed','none'} and c.get('confirmed',True), F+f'checked, {s}: it holds card and, where we saw a feature, confirmed'
        ok=c.get('confirmed',{}); odd=set(ok)-names.get(s,set())
        assert not odd, F+f'checked, {s}: confirmed under a feature it is not listed in: '+', '.join(sorted(odd))
        assert newest[s][1] or not ok, F+f'checked, {s}: its licence forbids analysis, so nothing is confirmed (CLAUDE.md, rule 6)'
        text=open(ROOT+'cards/'+c['card']).read() if ok else ''
        for n,w in ok.items():
            # Its card's own evidence, or the source at a commit the card names (tools/check_links.py checks that the lines are there).
            own=re.match(r'lab/(evidence|results)/([^/]+)/.',str(w)); src=re.match(r'https://(github\.com/[^/]+/[^/]+)/blob/([0-9a-f]{40})/.',str(w))
            assert (own and own[2]+'.yaml'==c['card'] and '..' not in w and (os.path.isfile(ROOT+w) or w in TRACKED)) or (src and src[1] in text and src[2] in text), \
                F+f"checked, {s}: {n}: name a file of that card's evidence in lab/, or a source link by a commit hash the card names: {w}"
    return out, same, read
def esc(s): return s.replace('&','&amp;').replace('"','&quot;').replace('<','&lt;')
