# -*- coding: utf-8 -*-
"""Build the code documentation: HTML from the Dart sources, then PDF."""
import html
import pathlib
import re
import subprocess
import sys

import blocks as B
import content as C

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT_HTML = ROOT / 'docs' / 'Smart_Habit_Tracker_Code_Guide.html'
OUT_PDF = ROOT / 'docs' / 'Smart_Habit_Tracker_Code_Guide.pdf'

GROUPS = [
    ('Models and data', ['lib/models/habit.dart', 'lib/models/user_profile.dart',
                         'lib/models/quote.dart', 'lib/data/habit_database.dart']),
    ('State (providers)', ['lib/providers/habit_provider.dart',
                           'lib/providers/settings_provider.dart',
                           'lib/providers/quote_provider.dart']),
    ('Services', ['lib/services/settings_service.dart', 'lib/services/daily_log_service.dart',
                  'lib/services/quote_service.dart', 'lib/services/photo_service.dart',
                  'lib/services/sound.dart']),
    ('Screens', ['lib/main.dart', 'lib/screens/onboarding_screen.dart',
                 'lib/screens/home_screen.dart', 'lib/screens/habit_form_screen.dart',
                 'lib/screens/habit_details_screen.dart', 'lib/screens/category_screen.dart',
                 'lib/screens/settings_screen.dart']),
    ('Widgets', ['lib/widgets/glass_card.dart', 'lib/widgets/glass_app_bar.dart',
                 'lib/widgets/habit_tile.dart', 'lib/widgets/progress_card.dart',
                 'lib/widgets/stats_card.dart', 'lib/widgets/stats_row.dart',
                 'lib/widgets/quote_card.dart', 'lib/widgets/profile_avatar.dart']),
]

BRIEF = [
    ('Flutter app with widgets and layouts',
     'lib/main.dart', 'MyApp', 'MaterialApp, themes, TabBar, GridView, Table, Row/Column'),
    ('ListView with add / edit / delete',
     'lib/screens/home_screen.dart', 'TodayTab.build',
     'ListView.separated plus the form and the Dismissible row'),
    ('Done / Not Done on each habit',
     'lib/widgets/habit_tile.dart', 'HabitTile.build',
     'Checkbox calls HabitProvider.setDone'),
    ('Validated form',
     'lib/screens/habit_form_screen.dart', '_HabitFormScreenState._validateTitle',
     'Form + GlobalKey<FormState> + TextFormField validators (also the sign-up form)'),
    ('Navigation between screens',
     'lib/screens/home_screen.dart', '_HomeScreenState._addHabit',
     'Navigator.push with MaterialPageRoute, pop with a result'),
    ('State management',
     'lib/providers/habit_provider.dart', 'HabitProvider',
     'Provider + ChangeNotifier, watch / read / select'),
    ('SharedPreferences for settings',
     'lib/services/settings_service.dart', 'SettingsService',
     'Dark mode, name, quote switch, profile fields, daily counters'),
    ('SQLite for the habit data',
     'lib/data/habit_database.dart', 'HabitDatabase',
     'sqflite: create, insert, query, update, delete, plus the history table'),
    ('REST API + JSON to a Dart model',
     'lib/services/quote_service.dart', 'QuoteService.fetchRandomQuote',
     'GET dummyjson.com/quotes/random, jsonDecode, Quote.fromJson'),
]

QA = [
    ("Where is the ListView?", "lib/screens/home_screen.dart, TodayTab.build. It is a "
     "ListView.separated with a header row at index 0."),
    ("How does a habit get deleted?", "Two ways: swipe the row (Dismissible in "
     "_DismissibleHabit, with a confirmation dialog and Undo), or the delete icon on the "
     "details screen (HabitDetailsScreen._delete)."),
    ("How do you store the data?", "Two stores: SQLite for habits and their history "
     "(HabitDatabase), SharedPreferences for settings, the profile and the daily counters "
     "(SettingsService, DailyLogService)."),
    ("Where is the API call?", "QuoteService.fetchRandomQuote. It is called by "
     "QuoteProvider.fetch, which the quote card reads."),
    ("What happens on first launch?", "SettingsProvider.hasAccount is false, so main.dart shows "
     "OnboardingScreen. Finishing the form calls SettingsProvider.createAccount, which makes "
     "hasAccount true and the app shows HomeScreen."),
    ("How does the streak work?", "Every completion writes a row in habit_logs. "
     "HabitProvider.streakOf walks back from today while the days are present, and "
     "lastDays(7) feeds the chart."),
    ("How is the step counter real?", "category_screen.dart, _StepToolState: it requests "
     "ACTIVITY_RECOGNITION, subscribes to Pedometer.stepCountStream and subtracts the first "
     "reading of the day. Without a sensor it falls back to manual buttons."),
    ("Why is the photo safe?", "PhotoService.validate checks size, extension, magic bytes and "
     "that it decodes, then resizes and re-encodes to strip EXIF. It is never uploaded."),
    ("How do we test it?", "flutter test runs 15 unit tests: models, provider CRUD against a "
     "real in-memory SQLite database, streaks and weekly rules, and the photo validator."),
    ("What would you add next?", "Reminders with local notifications, cloud sync, and a proper "
     "instrumented UI test on a device."),
]

GLOSSARY = [
    ('ChangeNotifier', 'A Flutter class that holds state and tells listeners to rebuild.'),
    ('Provider', 'Package that makes a ChangeNotifier available to the widget tree.'),
    ('SQLite', 'A small database stored in one file on the device.'),
    ('SharedPreferences', 'Key-value storage for small settings.'),
    ('REST API', 'A web service called over HTTP that returns data, here JSON.'),
    ('JSON', 'Text format for data: objects in braces, lists in brackets.'),
    ('Model', 'A Dart class that represents one kind of data (Habit, Quote).'),
    ('Widget', 'A piece of UI in Flutter; everything on screen is one.'),
    ('StatefulWidget', 'A widget with mutable state that can rebuild itself.'),
    ('Future', 'A value that will arrive later, used for anything that waits.'),
]


def esc(text):
    return html.escape(text, quote=False)


def code_html(code):
    return f'<pre class="code">{esc(code)}</pre>'


def tree(root: pathlib.Path, prefix='', depth=0):
    """Plain text tree of the repository, skipping generated folders."""
    skip = {'build', '.dart_tool', '.git', '.idea', 'node_modules', '.gradle',
            '__pycache__', 'ephemeral', 'Pods', '.symlinks', 'GeneratedPluginRegistrant.*'}
    lines = []
    entries = sorted([p for p in root.iterdir() if p.name not in skip],
                     key=lambda p: (p.is_file(), p.name))
    for i, path in enumerate(entries):
        last = i == len(entries) - 1
        connector = '└── ' if last else '├── '
        lines.append(f'{prefix}{connector}{path.name}{"/" if path.is_dir() else ""}')
        if path.is_dir() and depth < 3:
            lines.extend(tree(path, prefix + ('    ' if last else '│   '), depth + 1))
    return lines


def build():
    parts = []
    missing = []

    parts.append(f"""
<div class="cover">
  <div class="cover-kicker">{esc(C.COURSE)}</div>
  <h1>{esc(C.TITLE)}</h1>
  <div class="cover-sub">{esc(C.SUBTITLE)}</div>
  <table class="team">
    <tr><th>ID</th><th>Name</th></tr>
    {''.join(f'<tr><td>{i}</td><td>{esc(n)}</td></tr>' for i, n in C.TEAM)}
  </table>
  <div class="cover-note">Flutter application, SQLite, SharedPreferences, REST API with a Dart
  model. Every code block in the app is shown and explained in this document.</div>
</div>
""")

    parts.append('<h2 class="newpage">Contents</h2><ol class="toc">')
    parts.append('<li>The brief, requirement by requirement</li>')
    parts.append('<li>The code tree</li>')
    for group, _ in GROUPS:
        parts.append(f'<li>{esc(group)}</li>')
    parts.append('<li>Testing</li><li>Known limits and next steps</li>'
                 '<li>Questions a tutor asks</li><li>Glossary</li></ol>')

    parts.append('<h2 class="newpage">Introduction</h2>' +
                 ''.join(f'<p>{esc(p)}</p>' for p in C.INTRO.strip().split('\n\n')))
    parts.append('<h3>How to use this document</h3>' +
                 ''.join(f'<p>{esc(p)}</p>' for p in C.HOW_TO_USE.strip().split('\n')))
    parts.append('<h2>Architecture</h2>' +
                 ''.join(f'<p>{esc(p)}</p>' for p in C.ARCHITECTURE.strip().split('\n\n')))
    parts.append('<h2>Running the app</h2>' +
                 ''.join(f'<p>{esc(p)}</p>' for p in C.RUNNING.strip().split('\n\n')))

    # --- chapter 1: the brief ---
    parts.append('<h2 class="newpage">1. The brief, requirement by requirement</h2>')
    parts.append('<p>Every required item, the file that implements it, the block inside that '
                 'file, and the one line answer if the tutor asks how it was done.</p>')
    parts.append('<table class="req"><tr><th>Requirement</th><th>Where</th>'
                 '<th>What to say</th></tr>')
    for name, path, block, how in BRIEF:
        parts.append(f'<tr><td>{esc(name)}</td>'
                     f'<td class="mono">{esc(path)}<br><span class="dim">{esc(block)}</span></td>'
                     f'<td>{esc(how)}</td></tr>')
    parts.append('</table>')

    # --- chapter 2: the tree ---
    parts.append('<h2 class="newpage">2. The code tree</h2>')
    parts.append('<p>The folders that matter are lib (the app), test (the unit tests), '
                 'docs (this document and the screenshots) and android/ios (platform '
                 'folders). build, .dart_tool and .git are generated and left out.</p>')
    parts.append(f'<pre class="tree">{esc(chr(10).join(tree(ROOT)))}</pre>')

    # --- code chapters ---
    number = 3
    for group, paths in GROUPS:
        parts.append(f'<h2 class="newpage">{number}. {esc(group)}</h2>')
        number += 1
        for path in paths:
            source = (ROOT / path).read_text()
            parsed = B.parse(path, source)
            purpose, notes = C.FILES.get(path, ('', {}))
            parts.append(f'<h3 class="file">{esc(path)}</h3>')
            if purpose:
                parts.append(f'<p class="purpose">{esc(purpose)}</p>')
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
                    # The class header (fields and constructor) uses the class note.
                    note = notes.get(blk.name.rsplit('.', 1)[0])
                if not note:
                    missing.append(f'{path}::{blk.name}')
                    note = blk.doc or 'See the code below.'
                parts.append(f'<div class="block"><div class="blockname">'
                             f'{esc(blk.name)}</div>'
                             f'<p class="note">{esc(note)}</p>'
                             f'{code_html(blk.code)}</div>')

    # --- testing ---
    parts.append('<h2 class="newpage">Testing</h2>')
    test_files = sorted((ROOT / 'test').glob('*.dart'))
    parts.append('<p>Fifteen unit tests run with <span class="mono">flutter test</span>. They '
                 'use the real SQLite engine through sqflite_common_ffi with an in-memory '
                 'database, so the CRUD code is genuinely exercised, not mocked.</p>')
    parts.append('<table class="req"><tr><th>Test file</th><th>What it proves</th></tr>')
    proves = {
        'habit_test.dart': 'the Habit model converts to and from a database row, and the '
                           'done rule works for daily habits',
        'user_profile_test.dart': 'the BMI maths and its label',
        'habit_provider_test.dart': 'add, edit, mark done, reload and delete against SQLite',
        'habit_history_test.dart': 'history rows, streaks (including a missed today and a gap), '
                                   'the weekly rule, the seven-day counts and cleanup on delete',
        'photo_service_test.dart': 'the photo validator rejects a wrong extension, a fake image '
                                   'and a file that is too large',
    }
    for f in test_files:
        parts.append(f'<tr><td class="mono">{esc("test/" + f.name)}</td>'
                     f'<td>{esc(proves.get(f.name, ""))}</td></tr>')
    parts.append('</table>')

    parts.append('<h2>Known limits and next steps</h2><ul>')
    for item in [
        'The app was checked with flutter analyze (clean), 15 unit tests and a release web '
        'build. It has also been installed and launched on a real Android phone through '
        'Firebase Test Lab.',
        'The step sensor needs a real phone; on the web the manual buttons are used.',
        'Everything is stored on one device. There is no account server and no cloud sync.',
        'The quotes API needs an internet connection; without it the card shows an error and a '
        'retry button.',
        'Next: local notifications for reminders, cloud backup, and an instrumented UI test.',
    ]:
        parts.append(f'<li>{esc(item)}</li>')
    parts.append('</ul>')

    parts.append('<h2 class="newpage">Questions a tutor asks</h2>')
    parts.append('<table class="req"><tr><th>Question</th><th>Answer</th></tr>')
    for q, a in QA:
        parts.append(f'<tr><td>{esc(q)}</td><td>{esc(a)}</td></tr>')
    parts.append('</table>')

    parts.append('<h2>Glossary</h2><table class="req"><tr><th>Term</th><th>Meaning</th></tr>')
    for term, meaning in GLOSSARY:
        parts.append(f'<tr><td>{esc(term)}</td><td>{esc(meaning)}</td></tr>')
    parts.append('</table>')

    css = """
    body { font-family: "DejaVu Serif", Georgia, serif; font-size: 10.5pt; color: #1b1b1b;
           line-height: 1.45; }
    h1 { font-size: 30pt; margin: 0 0 6pt 0; color: #0d4f45; }
    h2 { font-size: 16pt; color: #0d4f45; border-bottom: 2px solid #0d4f45;
         padding-bottom: 3pt; margin-top: 18pt; }
    h3 { font-size: 12.5pt; color: #1d6f61; margin: 16pt 0 4pt 0; }
    h3.file { font-family: "DejaVu Sans Mono", monospace; font-size: 11pt;
              background: #eef6f4; padding: 5pt 7pt; border-left: 4px solid #1d6f61; }
    .cover { text-align: center; padding-top: 90pt; }
    .cover-kicker { letter-spacing: 2pt; text-transform: uppercase; font-size: 9pt;
                    color: #4a7d73; }
    .cover-sub { font-size: 14pt; color: #333; margin-bottom: 40pt; }
    .cover-note { margin-top: 40pt; font-size: 9.5pt; color: #555; }
    table.team { margin: 0 auto; border-collapse: collapse; font-size: 10pt; }
    table.team th, table.team td { border: 1px solid #9bb8b2; padding: 4pt 10pt; }
    table.req { width: 100%; border-collapse: collapse; font-size: 9pt; margin-top: 6pt; }
    table.req th, table.req td { border: 1px solid #b8ccc8; padding: 4pt 6pt;
                                 vertical-align: top; text-align: left; }
    table.req th { background: #e6f1ee; }
    .mono { font-family: "DejaVu Sans Mono", monospace; font-size: 8.5pt; }
    .dim { color: #666; }
    pre.code { font-family: "DejaVu Sans Mono", monospace; font-size: 8.0pt; line-height: 1.34;
               background: #f6f8fa; border: 1px solid #dde3e6; border-left: 3px solid #1d6f61;
               padding: 6pt; white-space: pre-wrap; word-wrap: break-word; margin: 3pt 0 10pt 0; }
    pre.tree { font-family: "DejaVu Sans Mono", monospace; font-size: 8.8pt; line-height: 1.34;
               background: #f6f8fa; border: 1px solid #dde3e6; padding: 6pt;
               white-space: pre-wrap; }
    .block { page-break-inside: avoid; margin-bottom: 8pt; }
    .blockname { font-family: "DejaVu Sans Mono", monospace; font-size: 8.6pt;
                 font-weight: bold; color: #0d4f45; }
    .note { margin: 2pt 0 3pt 0; font-size: 9.6pt; }
    .purpose { font-style: italic; color: #333; margin: 2pt 0 8pt 0; }
    .newpage { page-break-before: always; }
    ol.toc { font-size: 11pt; line-height: 1.7; }
    """

    doc = (f'<!doctype html><html><head><meta charset="utf-8"><title>{esc(C.TITLE)}'
           f'</title><style>{css}</style></head><body>' + ''.join(parts) + '</body></html>')
    OUT_HTML.write_text(doc)

    if missing:
        print('MISSING NOTES:', len(missing))
        for m in missing:
            print('  ', m)
    else:
        print('every block has a note')

    subprocess.run([
        'wkhtmltopdf', '--enable-local-file-access', '--page-size', 'A4',
        '--margin-top', '16mm', '--margin-bottom', '16mm',
        '--margin-left', '15mm', '--margin-right', '15mm',
        '--footer-font-size', '8', '--footer-right', '[page]/[topage]',
        '--footer-left', 'Smart Habit Tracker - code documentation',
        str(OUT_HTML), str(OUT_PDF),
    ], check=True)
    print('PDF:', OUT_PDF, OUT_PDF.stat().st_size // 1024, 'KB')


if __name__ == '__main__':
    build()
