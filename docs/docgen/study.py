# -*- coding: utf-8 -*-
"""Build the study-guide version of the code documentation.

Plain language, colour, diagrams and screenshots. Same coverage as before:
every file and every block, but written for a classmate.
"""
import html
import pathlib
import re
import subprocess

import blocks as B
import build as BLD
import content as C

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT_HTML = ROOT / 'docs' / 'Smart_Habit_Tracker_Study_Guide.html'
OUT_PDF = ROOT / 'docs' / 'Smart_Habit_Tracker_Study_Guide.pdf'
SHOTS = ROOT / 'docs' / 'screenshots' / 'study'


def esc(t):
    return html.escape(str(t))


def p(text):
    return ''.join(f'<p>{esc(x)}</p>' for x in text.strip().split('\n\n'))


WHY = {
 'lib/main.dart': "If the providers were created inside a screen, every screen would get its own copy of the data. Creating them once at the top is what makes the whole app share one list of habits.",
 'lib/models/habit.dart': "Almost every bug in a habit app is a date bug. Keeping the date rule in one small class means the list, the details page and the chart can never disagree about what 'done' means.",
 'lib/models/user_profile.dart': "The BMI is calculated, never stored. Storing it would go stale the moment the weight changes, so it is a getter on the model instead.",
 'lib/models/quote.dart': "The API returns JSON as text. This class is the one place that turns that text into something typed the rest of the app can use.",
 'lib/data/habit_database.dart': "All SQL lives here. When a screen needs data it asks the provider, the provider asks this file, and nothing else ever writes a query, so a schema change touches one file.",
 'lib/providers/habit_provider.dart': "The habit list is needed by three different screens. Putting it in a ChangeNotifier above all of them is what lets a tick on the list update the streak, the chart and the details page at the same time.",
 'lib/providers/settings_provider.dart': "The profile decides which screen opens on launch. Keeping it in a provider means the app can show a spinner while it loads instead of flashing the wrong screen.",
 'lib/providers/quote_provider.dart': "A network call can be slow or fail. This provider turns that into three simple states the card can draw: loading, quote, or error with a retry button.",
 'lib/services/settings_service.dart': "Every preference key is written in one place. A typo in a key string is a classic silent bug, and this file makes it impossible to typo it in two places.",
 'lib/services/daily_log_service.dart': "The category counters are per day, and a key like water:2026-12-05 is enough to do that with no database at all.",
 'lib/services/quote_service.dart': "The app only talks to the internet in this one file. If the API changes, you fix it here and no screen changes.",
 'lib/services/photo_service.dart': "A picked photo can be huge, the wrong type, or not an image at all. Checking before saving keeps the app fast and stops a bad file from breaking the avatar.",
 'lib/services/sound.dart': "Feedback makes the app feel alive, but it must never crash. Wrapping the plugin calls in try/catch means a device without a speaker still works.",
 'lib/screens/onboarding_screen.dart': "This is the first thing anyone sees. Two short steps (account, then habits) get the user to a working dashboard without a long form.",
 'lib/screens/home_screen.dart': "This is the screen the app lives on. It reads the provider, filters and sorts, and passes small values down to the widgets so each one stays simple.",
 'lib/screens/habit_form_screen.dart': "One form does both add and edit. Passing a Habit or null is what decides which, so there is no duplicated validation code.",
 'lib/screens/habit_details_screen.dart': "The list shows one line per habit. The details page is where the extra information (description, history, actions) goes without crowding the list.",
 'lib/screens/category_screen.dart': "Each category has its own small tool, and one screen with a switch keeps that from becoming six nearly identical files.",
 'lib/screens/settings_screen.dart': "Settings is where the account can be removed. Keeping sign out here, behind a confirmation, means no one deletes their data by accident.",
 'lib/widgets/glass_card.dart': "The glass look is used everywhere. Making it one widget means the blur, border and radius are defined once and every card matches.",
 'lib/widgets/glass_app_bar.dart': "Scrolling content used to show through the app bar. A shared frosted bar fixes that on every screen at once.",
 'lib/widgets/habit_tile.dart': "The row is the most tapped thing in the app, so it gets its own widget: one place for the tick, the streak chip, the swipe and the tap target.",
 'lib/widgets/progress_card.dart': "Progress is the first thing the user looks at, so it gets its own card with the greeting, the count and the bar together.",
 'lib/widgets/stats_card.dart': "The chart is plain containers, no chart package. That keeps the app small and makes the drawing easy to explain: each bar is a Column with a height.",
 'lib/widgets/stats_row.dart': "Three small numbers under the greeting. One widget keeps them aligned and lets the caller choose the icons and labels.",
 'lib/widgets/quote_card.dart': "The quote can be loading, loaded or failed, so the card has to handle three looks. Keeping that here keeps the home screen readable.",
 'lib/widgets/profile_avatar.dart': "The avatar appears on the dashboard and in settings. One widget means the photo, the initial letter and the size stay the same in both.",
}

SCREENS = [
    ('09_signup.png', 'First launch: create the account. Everything is validated here.'),
    ('01_today.png', 'The dashboard: greeting, progress, BMI / steps / activity, and the weekly chart.'),
    ('02_habit_list.png', 'The habit list with search, sort and the streak chip on each row.'),
    ('03_categories.png', 'The categories tab: a grid of the life areas and how many habits each has.'),
    ('04_category_religion.png', 'A category screen: the five daily prayers, then the habits in that category.'),
    ('05_habit_details.png', 'Habit details: the description, the last seven days and the edit / delete actions.'),
    ('06_new_habit.png', 'The add / edit form with validation and the daily or weekly choice.'),
    ('07_settings.png', 'Settings: name, dark mode, the quote switch and sign out.'),
    ('08_today_dark.png', 'The same dashboard in dark mode. The glass cards adapt to the theme.'),
]

GROUP_LEAD = {
    'Models and data': 'Start here. The models are just the shape of the data, and the database '
                       'is the only file that speaks SQL.',
    'State (providers)': 'The middle layer. Each provider holds one part of the app state and '
                         'tells the screens when it changes.',
    'Services': 'One job per file: preferences, daily counters, the internet, photos, sound.',
    'Screens': 'One page each. Read main.dart first: it decides which screen opens.',
    'Widgets': 'Small reusable pieces of UI. Read habit_tile.dart first, it is the one the user '
               'taps all day.',
}


def css():
    return """
    body { font-family: "DejaVu Sans", Verdana, sans-serif; font-size: 10pt; color: #23303a;
           line-height: 1.45; }
    h1, h2, h3 { color: #0f4c46; }
    .newpage { page-break-before: always; }

    .cover { text-align: center; padding-top: 40mm; }
    .cover .kicker { font-size: 10pt; letter-spacing: 3pt; color: #1d8a7a;
                     text-transform: uppercase; }
    .cover h1 { font-size: 34pt; margin: 10pt 0 2pt 0; }
    .cover .sub { font-size: 15pt; color: #4a5a63; margin-bottom: 24pt; }
    .cover .badge { display: inline-block; background: #d9f4ef; color: #0f4c46;
                    border-radius: 12pt; padding: 6pt 14pt; font-size: 10pt; }
    table.team { margin: 26pt auto 0 auto; border-collapse: collapse; font-size: 9.5pt; }
    table.team td, table.team th { border: 1px solid #cfe3df; padding: 4pt 10pt; }
    table.team th { background: #eaf7f4; color: #0f4c46; }

    h2.chapter { font-size: 20pt; margin: 0 0 8pt 0; padding-bottom: 4pt;
                 border-bottom: 3px solid #1d8a7a; }
    .lead { font-size: 11pt; color: #3c4d57; margin: 0 0 12pt 0; }

    .box { border-radius: 6pt; padding: 8pt 10pt; margin: 8pt 0; }
    .plain { background: #fff8e1; border-left: 5px solid #f2b705; }
    .whybox { background: #e8f4fb; border-left: 5px solid #2b8cc4; }
    .tip { background: #eefaf1; border-left: 5px solid #2fa360; }
    .warn { background: #fdeeee; border-left: 5px solid #d9534f; }
    .tag { display: inline-block; font-weight: bold; font-size: 8.5pt; letter-spacing: 0.6pt;
           text-transform: uppercase; color: #8a6a00; margin-right: 4pt; }
    .whybox .tag { color: #1a6d9c; }
    .tip .tag { color: #1e7a45; }
    .warn .tag { color: #a33; }

    .filehead { background: #0f4c46; color: #ffffff; border-radius: 8pt; padding: 9pt 12pt;
                margin: 0 0 8pt 0; }
    .filehead .num { float: right; font-size: 22pt; color: #7fd6c6; font-weight: bold; }
    .filehead .path { font-family: "DejaVu Sans Mono", monospace; font-size: 13pt; }
    .filehead .role { font-size: 9pt; color: #b8e7dd; margin-top: 2pt; }

    .block { margin: 10pt 0 12pt 0; page-break-inside: avoid; }
    .pill { display: inline-block; background: #d9f4ef; color: #0f4c46; border-radius: 10pt;
            padding: 2pt 8pt; font-family: "DejaVu Sans Mono", monospace; font-size: 9pt;
            font-weight: bold; }
    .what { margin: 3pt 0 2pt 0; }
    .whyline { font-size: 9.3pt; color: #4a5a63; margin: 0 0 4pt 0; }
    .whyline b { color: #2b8cc4; }
    pre.code { font-family: "DejaVu Sans Mono", monospace; font-size: 7.8pt; line-height: 1.3;
               background: #f6f8f9; border: 1px solid #dde5e8; border-left: 4px solid #1d8a7a;
               border-radius: 4pt; padding: 6pt 8pt; margin: 0; white-space: pre-wrap;
               word-wrap: break-word; }

    table.grid { border-collapse: collapse; width: 100%; font-size: 9.3pt; }
    table.grid th { background: #0f4c46; color: #fff; text-align: left; padding: 5pt 7pt; }
    table.grid td { border: 1px solid #dbe6e4; padding: 5pt 7pt; vertical-align: top; }
    table.grid tr:nth-child(even) td { background: #f6fbfa; }
    .mono { font-family: "DejaVu Sans Mono", monospace; font-size: 8.6pt; }
    .dim { color: #6b7c85; font-size: 8.4pt; }

    table.arch { border-collapse: separate; border-spacing: 5pt; margin: 6pt 0; }
    table.arch td { text-align: center; vertical-align: middle; }
    .layer { border-radius: 6pt; padding: 7pt 6pt; font-size: 9pt; }
    .l1 { background: #d9f4ef; border: 2px solid #1d8a7a; color: #0f4c46; }
    .l2 { background: #e8f4fb; border: 2px solid #2b8cc4; color: #124a6b; }
    .l3 { background: #fff3e0; border: 2px solid #e08b1e; color: #6d4200; }
    .arrow { font-size: 15pt; color: #7b8b93; text-align: center; }
    .caption { font-size: 8.6pt; color: #6b7c85; text-align: center; margin-top: 2pt; }

    table.flow { border-collapse: collapse; width: 100%; }
    table.flow td.step { background: #ffffff; border: 2px solid #1d8a7a; border-radius: 6pt;
                         padding: 7pt 9pt; font-size: 9.6pt; vertical-align: middle; }
    table.flow td.arrowdown { text-align: center; color: #1d8a7a; font-size: 13pt;
                              padding: 1pt 0; }
    .stepnum { display: inline-block; background: #1d8a7a; color: #fff; border-radius: 8pt;
               width: 16pt; height: 16pt; text-align: center; font-weight: bold;
               font-size: 9pt; line-height: 16pt; }

    .treebox { border: 2px solid #1d8a7a; border-radius: 6pt; padding: 7pt; margin: 5pt 0;
               background: #f7fdfc; }
    .treebox .foldername { font-family: "DejaVu Sans Mono", monospace; font-size: 9.4pt;
                           font-weight: bold; color: #0f4c46; }
    .chip { display: inline-block; background: #ffffff; border: 1px solid #bfe0da;
            border-radius: 8pt; padding: 1pt 6pt; margin: 2pt 2pt 0 0; font-size: 8.4pt;
            font-family: "DejaVu Sans Mono", monospace; color: #23303a; }

    table.shots { width: 100%; border-collapse: collapse; }
    table.shots td { width: 50%; padding: 6pt; vertical-align: top; }
    table.shots img { width: 78mm; border: 1px solid #cfd9dd; border-radius: 4pt; }
    .shotcap { font-size: 8.6pt; color: #4a5a63; margin-top: 3pt; }

    .toc li { margin: 3pt 0; font-size: 10.5pt; }
    .groupband { background: #1d8a7a; color: #ffffff; border-radius: 8pt; padding: 10pt 12pt;
                 margin: 0 0 10pt 0; }
    .groupband .grouptitle { font-size: 17pt; font-weight: bold; }
    .groupband .grouplead { font-size: 9.6pt; color: #d8f4ee; margin-top: 2pt; }
    .q { font-weight: bold; color: #0f4c46; }
    """


def split_why(note):
    """Separate the 'Why ...' sentence from the explanation, when there is one."""
    m = re.search(r'\s+Why:?\s', note)
    if not m:
        return note, ''
    return note[:m.start()].rstrip(), note[m.end():].strip()


def diagram_architecture():
    return """
    <table class="arch" width="100%">
      <tr><td colspan="3" class="layer l1"><b>UI layer</b><br/>
        <span class="mono">screens/</span> home, onboarding, habit form, habit details,
        category, settings &nbsp;+&nbsp; <span class="mono">widgets/</span> habit row,
        glass card, stats card, quote card, avatar</td></tr>
      <tr><td class="arrow">&#9660;</td><td class="arrow">watch / read</td><td class="arrow">&#9660;</td></tr>
      <tr><td colspan="3" class="layer l2"><b>State layer</b><br/>
        <span class="mono">providers/</span> HabitProvider &nbsp;|&nbsp; SettingsProvider
        &nbsp;|&nbsp; QuoteProvider &nbsp;&nbsp;(ChangeNotifier + notifyListeners)</td></tr>
      <tr><td class="arrow">&#9660;</td><td class="arrow">calls</td><td class="arrow">&#9660;</td></tr>
      <tr><td colspan="3" class="layer l3"><b>Data layer</b><br/>
        <span class="mono">data/habit_database.dart</span> (SQLite) &nbsp;|&nbsp;
        <span class="mono">services/</span> settings + daily counters (SharedPreferences),
        quote (REST) &nbsp;|&nbsp; <span class="mono">models/</span> Habit, UserProfile, Quote</td></tr>
    </table>
    <div class="caption">Every file in the app belongs to exactly one of these three layers.</div>
    """


def diagram_flow():
    steps = [
        ('Tap the tick', 'The user taps the checkbox in <span class="mono">HabitTile</span>.'),
        ('Ask the provider', 'The tile calls <span class="mono">setDone(habit, true)</span> on '
                             '<span class="mono">HabitProvider</span>.'),
        ('Write two rows', 'The provider updates <span class="mono">habits.done_on</span> and '
                           'inserts today into <span class="mono">habit_logs</span>.'),
        ('SQL runs', '<span class="mono">HabitDatabase</span> sends the UPDATE and the INSERT.'),
        ('Tell the UI', 'The provider calls <span class="mono">notifyListeners()</span>.'),
        ('Redraw', 'Every widget that watches it rebuilds: the tick, the streak chip, the chart '
                   'and the progress bar.'),
    ]
    rows = []
    for i, (title, text) in enumerate(steps):
        rows.append(f'<tr><td class="step"><span class="stepnum">{i+1}</span> '
                    f'<b>{title}</b> &nbsp;{text}</td></tr>')
        if i < len(steps) - 1:
            rows.append('<tr><td class="arrowdown">&#9660;</td></tr>')
    return f'<table class="flow">{"".join(rows)}</table>'


def diagram_tree():
    groups = [
        ('models/', ['habit.dart', 'user_profile.dart', 'quote.dart'], 'plain Dart classes, no UI'),
        ('data/', ['habit_database.dart'], 'the only file with SQL'),
        ('providers/', ['habit_provider.dart', 'settings_provider.dart',
                        'quote_provider.dart'], 'the state the screens share'),
        ('services/', ['settings_service.dart', 'daily_log_service.dart', 'quote_service.dart',
                       'photo_service.dart', 'sound.dart'], 'one job each: prefs, REST, photos'),
        ('screens/', ['onboarding_screen.dart', 'home_screen.dart', 'habit_form_screen.dart',
                      'habit_details_screen.dart', 'category_screen.dart',
                      'settings_screen.dart'], 'one page each'),
        ('widgets/', ['glass_card.dart', 'glass_app_bar.dart', 'habit_tile.dart',
                      'progress_card.dart', 'stats_card.dart', 'stats_row.dart',
                      'quote_card.dart', 'profile_avatar.dart'], 'reusable pieces'),
    ]
    inner = []
    for name, files, note in groups:
        chips = ''.join(f'<span class="chip">{esc(f)}</span>' for f in files)
        inner.append(f'<div class="treebox"><span class="foldername">lib/{esc(name)}</span>'
                     f'<span class="dim"> &nbsp;{esc(note)}</span><br/>{chips}</div>')
    return f"""
    <div class="treebox" style="border-width:3px">
      <span class="foldername" style="font-size:11pt">lib/</span>
      <span class="dim"> the whole app</span>
      {''.join(inner)}
    </div>
    <div class="caption">Open the folder, then the file named after the thing you are looking for.
    The entry point is <span class="mono">lib/main.dart</span>, which sits directly in
    <span class="mono">lib/</span>.</div>
    """


def role_of(path):
    if '/models/' in path:
        return 'Model: the shape of the data'
    if '/data/' in path:
        return 'Data: the SQLite layer'
    if '/providers/' in path:
        return 'State: the object the screens share'
    if '/services/' in path:
        return 'Service: one storage or network job'
    if '/screens/' in path:
        return 'Screen: one page the user sees'
    if '/widgets/' in path:
        return 'Widget: a reusable piece of UI'
    return 'Entry point'


def file_page(path, number, newpage=True):
    source = (ROOT / path).read_text()
    parsed = B.parse(path, source)
    purpose, notes = C.FILES.get(path, ('', {}))
    why = WHY.get(path, '')
    out = ['<div class="newpage"></div>'] if newpage else ['']
    out.append(f'<div class="filehead"><span class="num">{number:02d}</span>'
               f'<div class="path">{esc(path)}</div>'
               f'<div class="role">{esc(role_of(path))}</div></div>')
    if purpose:
        out.append(f'<div class="box plain"><span class="tag">In plain English</span> '
                   f'{esc(purpose)}</div>')
    if why:
        out.append(f'<div class="box whybox"><span class="tag">Why it matters</span> {esc(why)}</div>')
    expanded = []
    for blk in parsed.blocks:
        head = blk.code.split('\n')[0]
        if 'class ' in blk.code[:200] or 'enum ' in head or 'mixin ' in head:
            expanded.extend(B.split_members(blk))
        else:
            expanded.append(blk)
    for blk in expanded:
        note = notes.get(blk.name)
        if not note and blk.name.endswith('.header'):
            note = notes.get(blk.name.rsplit('.', 1)[0])
        note = note or blk.doc or 'Read it top to bottom: it follows the same steps the app takes.'
        what, whyline = split_why(note)
        out.append('<div class="block">'
                   f'<div class="pill">{esc(blk.name)}</div>'
                   f'<div class="what">{esc(what)}</div>')
        if whyline:
            out.append(f'<div class="whyline"><b>Why:</b> {esc(whyline)}</div>')
        out.append(f'<pre class="code">{esc(blk.code)}</pre></div>')
    return ''.join(out)


def build():
    parts = []
    parts.append(f"""
<div class="cover">
  <div class="kicker">{esc(C.COURSE)}</div>
  <h1>Smart Habit Tracker</h1>
  <div class="sub">A study guide to our code</div>
  <div class="badge">Read it before the tutor discussion &middot; every file, every block, in plain words</div>
  <table class="team">
    <tr><th>ID</th><th>Name</th></tr>
    {''.join(f'<tr><td>{i}</td><td>{esc(n)}</td></tr>' for i, n in C.TEAM)}
  </table>
</div>""")

    parts.append('<div class="newpage"></div><h2 class="chapter">What is in here</h2>')
    parts.append("""<ol class="toc">
      <li>The app in one picture (architecture)</li>
      <li>What happens when you tick a habit (the flow)</li>
      <li>Where everything lives (the code tree)</li>
      <li>The screens, in pictures</li>
      <li>The brief, requirement by requirement</li>
      <li>Every file, explained</li>
      <li>Testing: what we actually ran</li>
      <li>Honest limits</li>
      <li>Questions a tutor asks</li>
      <li>Glossary</li>
    </ol>""")
    parts.append("""<div class="box tip"><span class="tag">How to use this</span>
      Do not read it cover to cover the night before. Read the first three pages once, so you
      know the shape of the app. Then, when the tutor names a file, jump to that file's page:
      the yellow box says what the file is for in one line, the blue box says why it exists,
      and every block below has a short note and the code itself.</div>""")
    parts.append("""<div class="box plain"><span class="tag">If you only have ten minutes</span>
      Learn these four sentences. The screens show things. The providers hold the data and tell
      the screens when it changes. The services and the database save it. The models describe
      it. Almost every question the tutor asks is one of those four.</div>""")

    parts.append('<div class="newpage"></div><h2 class="chapter">1. The app in one picture</h2>')
    parts.append('<p class="lead">Three layers, and each file belongs to exactly one of them.</p>')
    parts.append(diagram_architecture())
    parts.append(p(C.ARCHITECTURE))
    parts.append("""<div class="box tip"><span class="tag">Say it like this</span>
      "Screens never touch the database. They talk to a provider, the provider talks to the
      database. That is why changing how we store habits never breaks a screen."</div>""")

    parts.append('<div class="newpage"></div><h2 class="chapter">2. What happens when you tick a habit</h2>')
    parts.append('<p class="lead">One tap, six steps, three layers. This is the answer to '
                 '"walk me through what happens when the user taps".</p>')
    parts.append(diagram_flow())
    parts.append("""<div class="box whybox"><span class="tag">The important bit</span>
      Step 5 is the magic. The provider does not know which widgets are on screen. It just says
      "something changed" and every widget that was watching rebuilds itself. That is the whole
      idea behind Provider, and it is the answer to "why not setState?".</div>""")
    parts.append("""<div class="box plain"><span class="tag">Watch out</span>
      The same flow runs backwards when you untick: the log row for today is deleted and
      <span class="mono">done_on</span> is cleared, so the streak is recalculated from history
      and not from a counter that could drift.</div>""")

    parts.append('<div class="newpage"></div><h2 class="chapter">3. Where everything lives</h2>')
    parts.append('<p class="lead">The <span class="mono">lib/</span> folder, drawn as boxes. '
                 'Find the box, then the file.</p>')
    parts.append(diagram_tree())
    parts.append("""<div class="box plain"><span class="tag">Outside lib/</span>
      <span class="mono">test/</span> the unit tests &middot;
      <span class="mono">integration_test/</span> the UI test &middot;
      <span class="mono">docs/</span> this guide and the screenshots &middot;
      <span class="mono">android/</span>, <span class="mono">ios/</span>, <span class="mono">web/</span>
      the platform folders Flutter generates. The platform folders are configuration, not our code.</div>""")

    parts.append('<div class="newpage"></div><h2 class="chapter">4. The screens, in pictures</h2>')
    parts.append('<p class="lead">These are real screenshots of the running app, taken from the '
                 'web build with a demo account.</p>')
    rows = []
    for i in range(0, len(SCREENS), 2):
        cells = []
        for fname, cap in SCREENS[i:i + 2]:
            img = SHOTS / fname
            cells.append(f'<td><img src="file://{img}"/>'
                         f'<div class="shotcap">{esc(cap)}</div></td>')
        while len(cells) < 2:
            cells.append('<td></td>')
        rows.append(f'<tr>{"".join(cells)}</tr>')
    parts.append(f'<table class="shots">{"".join(rows)}</table>')

    parts.append('<div class="newpage"></div><h2 class="chapter">5. The brief, requirement by requirement</h2>')
    parts.append('<p class="lead">If the tutor asks "where did you do X", open this table, then '
                 'the file it names.</p>')
    parts.append('<table class="grid"><tr><th>What the brief asks for</th><th>Where it is</th>'
                 '<th>One line answer</th></tr>')
    for name, path, block, how in BLD.BRIEF:
        parts.append(f'<tr><td>{esc(name)}</td>'
                     f'<td class="mono">{esc(path)}<br/><span class="dim">{esc(block)}</span></td>'
                     f'<td>{esc(how)}</td></tr>')
    parts.append('</table>')

    parts.append('<div class="newpage"></div><h2 class="chapter">6. Every file, explained</h2>')
    parts.append('<p class="lead">One page or so per file. Yellow box: what it is. Blue box: why '
                 'it exists. Then every block in the order it appears in the file.</p>')
    parts.append("""<div class="box tip"><span class="tag">Reading tip</span>
      The blocks are in the same order as the file, so you can put the PDF next to the code and
      follow along. The grey name on each block is the class or method name you would search for.</div>""")

    number = 1
    for group, paths in BLD.GROUPS:
        parts.append(f'<div class="newpage"></div><div class="groupband">'
                     f'<div class="grouptitle">{esc(group)}</div>'
                     f'<div class="grouplead">{esc(GROUP_LEAD.get(group, ""))}</div></div>')
        for i, path in enumerate(paths):
            parts.append(file_page(path, number, newpage=(i > 0)))
            number += 1

    parts.append('<div class="newpage"></div><h2 class="chapter">7. Testing: what we actually ran</h2>')
    parts.append('<p class="lead">Being honest here is safer than being impressive. These are the '
                 'commands we ran and what they proved.</p>')
    parts.append('<table class="grid"><tr><th>Check</th><th>Result</th><th>What it means</th></tr>')
    for row in [
        ('<span class="mono">flutter analyze</span>', 'No issues found',
         'no unused imports, no type errors, no lint warnings'),
        ('<span class="mono">flutter test</span>', '15 tests, all passed',
         'models, CRUD against a real in-memory SQLite, history and streaks, photo validation'),
        ('<span class="mono">flutter build apk --release</span>', 'built',
         'the app compiles for Android'),
        ('<span class="mono">flutter build web --release</span>', 'built',
         'the same code runs in a browser, which is how the screenshots were taken'),
        ('Firebase Test Lab Robo test', 'passed on a real Android 16 phone',
         'the app installs, launches and does not crash while the robot taps around'),
        ('instrumented UI test', 'not proven',
         'the test exists in <span class="mono">integration_test/</span> but the Test Lab run '
         'reported zero tests found, so we do not claim it'),
    ]:
        parts.append(f'<tr><td>{row[0]}</td><td>{row[1]}</td><td>{row[2]}</td></tr>')
    parts.append('</table>')
    parts.append("""<div class="box warn"><span class="tag">If asked about the empty test run</span>
      Say it plainly: the instrumented test was written but the runner did not pick it up, so
      add / restart / persistence is covered by unit tests and by hand, not by automation yet.</div>""")

    parts.append('<h2 class="chapter newpage">8. Honest limits</h2>')
    parts.append('<p class="lead">Every project has them. Knowing yours is better than being '
                 'caught by one.</p>')
    parts.append('<table class="grid"><tr><th>Limit</th><th>Why, and what we would do next</th></tr>')
    for lim, why in [
        ('No iOS build', 'building for iOS needs a Mac with Xcode. The web build is how we '
                         'tested on an iPhone, through Safari.'),
        ('Step counter untested on a real phone', 'the emulator has no step sensor. The code '
                                                  'falls back to manual buttons when the sensor '
                                                  'is missing.'),
        ('No cloud sync', 'everything is on one device by design. A server would be the next '
                          'feature, not a bug fix.'),
        ('The quote needs internet', 'without a connection the card shows an error and a retry '
                                     'button instead of an empty box.'),
        ('One user per device', 'the account is local. Signing out deletes it, which is why the '
                                'button asks for confirmation.'),
    ]:
        parts.append(f'<tr><td>{esc(lim)}</td><td>{esc(why)}</td></tr>')
    parts.append('</table>')

    parts.append('<h2 class="chapter newpage">9. Questions a tutor asks</h2>')
    parts.append('<p class="lead">Short answers, and the file to open if they want to see it.</p>')
    parts.append('<table class="grid"><tr><th>Question</th><th>Answer</th></tr>')
    for q, a in BLD.QA:
        parts.append(f'<tr><td class="q">{esc(q)}</td><td>{esc(a)}</td></tr>')
    parts.append('</table>')

    parts.append('<h2 class="chapter newpage">10. Glossary</h2>')
    parts.append('<table class="grid"><tr><th>Word</th><th>What it means here</th></tr>')
    for term, meaning in BLD.GLOSSARY:
        parts.append(f'<tr><td class="q">{esc(term)}</td><td>{esc(meaning)}</td></tr>')
    parts.append('</table>')

    doc = (f'<!doctype html><html><head><meta charset="utf-8">'
           f'<title>Smart Habit Tracker - study guide</title><style>{css()}</style></head>'
           f'<body>{"".join(parts)}</body></html>')
    OUT_HTML.write_text(doc)
    subprocess.run([
        'wkhtmltopdf', '--enable-local-file-access', '--page-size', 'A4',
        '--margin-top', '14mm', '--margin-bottom', '14mm',
        '--margin-left', '13mm', '--margin-right', '13mm',
        '--footer-font-size', '7', '--footer-right', '[page]/[topage]',
        '--footer-left', 'Smart Habit Tracker - study guide',
        str(OUT_HTML), str(OUT_PDF),
    ], check=True)
    print('PDF:', OUT_PDF, OUT_PDF.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    build()
